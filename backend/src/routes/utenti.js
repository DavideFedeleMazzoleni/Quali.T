import { Router } from "express";
import pool from "../db.js";
import { inviaErrore } from "../lib/errori.js";
import { accodaVerificaEmail } from "../lib/outbox.js";
import { hashPassword } from "../lib/password.js";
import { generaToken } from "../lib/token.js";
import { validaRegistrazione } from "../lib/validazione.js";

const router = Router();

// US-02 / RF4 / UC-04: registrazione cittadino con password (AC-US02-01..04).
// Body JSON: { "nome", "cognome", "email", "password" } (la colonna DB resta `pw`).
// L'account nasce `in_attesa` con token di verifica e voce outbox, in un'unica
// transazione: nessun JWT, nessun segreto nella risposta (spec §4.2, S21).
router.post("/", async (req, res) => {
  const esito = validaRegistrazione(req.body);
  if (esito.errore) {
    return inviaErrore(res, esito.errore.codice, { error: esito.errore.messaggio });
  }
  const { nome, cognome, email, password } = esito.valori;

  let conn;
  let inTransazione = false;
  try {
    // Hash fuori dalla transazione: CPU-bound, non tenere la connessione.
    const hash = await hashPassword(password);

    conn = await pool.getConnection();
    await conn.beginTransaction();
    inTransazione = true;

    const risultato = await conn.query(
      "INSERT INTO utente (nome, cognome, email, pw, stato) VALUES (?, ?, ?, ?, 'in_attesa')",
      [nome, cognome, email, hash],
    );
    const idUtente = Number(risultato.insertId);

    // Un solo token attivo per utente: invalida gli eventuali precedenti.
    await conn.query(
      "UPDATE token_verifica_email SET data_utilizzo = NOW() " +
        "WHERE fk_utente = ? AND data_utilizzo IS NULL",
      [idUtente],
    );
    const token = generaToken();
    await conn.query(
      "INSERT INTO token_verifica_email (fk_utente, token_hash, data_creazione, data_scadenza) " +
        "VALUES (?, ?, NOW(), DATE_ADD(NOW(), INTERVAL 24 HOUR))",
      [idUtente, token.hash],
    );

    try {
      await accodaVerificaEmail(conn, {
        utente: { id_utente: idUtente, email },
        token,
      });
    } catch (errOutbox) {
      errOutbox.tipo = "outbox";
      throw errOutbox;
    }

    await conn.commit();
    inTransazione = false;

    return res.status(201).json({
      id_utente: idUtente,
      nome,
      cognome,
      email,
      stato: "in_attesa",
    });
  } catch (err) {
    if (conn && inTransazione) {
      try {
        await conn.rollback();
      } catch {
        // La connessione verra' rilasciata/comunque scartata dal pool.
      }
    }
    const duplicata =
      err &&
      (err.code === "ER_DUP_ENTRY" ||
        err.errno === 1062 ||
        /uk_utente_(email|google_sub)/.test(err.sqlMessage ?? ""));
    if (duplicata) {
      return inviaErrore(res, "EMAIL_GIA_REGISTRATA");
    }
    if (err?.tipo === "outbox") {
      // Solo codice/errno: i parametri SQL possono contenere il token (outbox).
      console.error("POST /utenti errore outbox", err.code ?? err.errno ?? "sconosciuto");
      return inviaErrore(res, "SERVIZIO_EMAIL_NON_DISPONIBILE");
    }
    console.error("POST /utenti errore", err?.code ?? err?.errno ?? "sconosciuto");
    return inviaErrore(res, "ERRORE_INTERNO");
  } finally {
    if (conn) conn.release();
  }
});

// RF4 (US-02 / UC-04): modifica parziale delle informazioni utente (tabella `utente`).
// PATCH /utenti con body { "id_utente": number, "email"?: string, "pw"?: string, "punti"?: number }
// oppure PATCH /utenti/:id_utente con body parziale { "email"?: string, "pw"?: string, "punti"?: number }.
// Aggiorna solo i campi presenti nel body; gli altri restano invariati.
async function aggiornaUtente(req, res) {
  const idRaw = req.params?.id_utente ?? req.body?.id_utente ?? req.body?.id;
  const idUtente = Number(idRaw);

  if (!Number.isInteger(idUtente) || idUtente <= 0) {
    return res.status(400).json({ error: "id_utente valido obbligatorio" });
  }

  const { email, pw, punti } = req.body ?? {};
  const campi = [];
  const valori = [];

  if (email !== undefined) {
    if (typeof email !== "string" || !email.includes("@") || email.trim() === "") {
      return res.status(400).json({ error: "email valida obbligatoria" });
    }
    campi.push("email = ?");
    valori.push(email.trim().toLowerCase());
  }
  if (pw !== undefined) {
    if (typeof pw !== "string" || pw.trim() === "") {
      return res.status(400).json({ error: "pw obbligatoria" });
    }
    campi.push("pw = ?");
    valori.push(pw);
  }
  if (punti !== undefined) {
    if (!Number.isInteger(punti) || punti < 0) {
      return res.status(400).json({ error: "punti deve essere un intero >= 0" });
    }
    campi.push("punti = ?");
    valori.push(punti);
  }

  if (campi.length === 0) {
    return res.status(400).json({ error: "nessun campo da aggiornare" });
  }

  let conn;

  try {
    conn = await pool.getConnection();

    const esistente = await conn.query(
      "SELECT id_utente FROM utente WHERE id_utente = ?",
      [idUtente],
    );
    if (!Array.isArray(esistente) || esistente.length === 0) {
      return res.status(404).json({ error: "utente non trovato" });
    }

    await conn.query(`UPDATE utente SET ${campi.join(", ")} WHERE id_utente = ?`, [
      ...valori,
      idUtente,
    ]);

    const righe = await conn.query(
      "SELECT id_utente, email, punti FROM utente WHERE id_utente = ?",
      [idUtente],
    );
    const utenteAggiornato = Array.isArray(righe) ? righe[0] : null;

    return res.status(200).json({
      id_utente: Number(utenteAggiornato.id_utente),
      email: utenteAggiornato.email,
      punti: Number(utenteAggiornato.punti),
    });
  } catch (err) {
    if (err && (err.code === "ER_DUP_ENTRY" || err.errno === 1062)) {
      return res.status(409).json({ error: "email gia registrata" });
    }
    console.error(err);
    return res.status(500).json({ error: "Errore interno del server" });
  } finally {
    if (conn) conn.release();
  }
}

router.patch("/", aggiornaUtente);
router.patch("/:id_utente", aggiornaUtente);

export default router;
