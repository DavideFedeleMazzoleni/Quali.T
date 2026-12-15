import { Router } from "express";
import pool from "../db.js";
import { inviaErrore } from "../lib/errori.js";
import { accodaVerificaEmail } from "../lib/outbox.js";
import { hashPassword } from "../lib/password.js";
import { generaToken, hashToken } from "../lib/token.js";
import { clientIds, verificaIdToken } from "../lib/google.js";
import {
  normalizzaEmail,
  validaAnagrafica,
  validaEmail,
  validaRegistrazione,
} from "../lib/validazione.js";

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

// US-02 / CH-ACC-08: finestra di cooldown reinvio da env, fallback 60s.
function leggiAttesaReinvioSecondi() {
  const raw = process.env.REINVIO_ATTESA_SECONDI;
  if (raw === undefined || String(raw).trim() === "") return 60;
  const n = Number(raw);
  if (!Number.isFinite(n) || n < 0) return 60;
  return Math.floor(n);
}

const MESSAGGIO_REINVIO =
  "Se l'indirizzo e' registrato e non ancora verificato, riceverai una nuova email.";

// US-02 / RF4 / UC-04: conferma email con token monouso (AC-US02-04, S09-S12).
router.post("/verifica-email", async (req, res) => {
  const token = req.body?.token;
  if (typeof token !== "string" || token === "") {
    return inviaErrore(res, "TOKEN_OBBLIGATORIO");
  }

  let conn;
  let inTransazione = false;
  try {
    conn = await pool.getConnection();
    await conn.beginTransaction();
    inTransazione = true;

    const righe = await conn.query(
      "SELECT t.id_token, t.data_utilizzo, t.data_scadenza, u.id_utente AS fk_utente, u.email " +
        "FROM token_verifica_email t JOIN utente u ON u.id_utente = t.fk_utente " +
        "WHERE t.token_hash = ? FOR UPDATE",
      [hashToken(token)],
    );
    const riga = Array.isArray(righe) ? righe[0] : null;
    const scaduto =
      !riga || new Date(riga.data_scadenza).getTime() <= Date.now();

    if (!riga || riga.data_utilizzo != null || scaduto) {
      await conn.rollback();
      inTransazione = false;
      // Stesso messaggio per ignoto, scaduto e gia' usato (spec §4.3).
      return inviaErrore(res, "LINK_NON_VALIDO");
    }

    await conn.query(
      "UPDATE token_verifica_email SET data_utilizzo = NOW() WHERE id_token = ?",
      [riga.id_token],
    );
    await conn.query(
      "UPDATE utente SET stato = 'attivo', data_verifica_email = NOW() WHERE id_utente = ?",
      [riga.fk_utente],
    );
    await conn.commit();
    inTransazione = false;

    return res.status(200).json({ email: riga.email, stato: "attivo" });
  } catch (err) {
    if (conn && inTransazione) {
      try {
        await conn.rollback();
      } catch {
        // Rilascio in finally.
      }
    }
    console.error("POST /utenti/verifica-email errore", err?.code ?? err?.errno ?? "sconosciuto");
    return inviaErrore(res, "ERRORE_INTERNO");
  } finally {
    if (conn) conn.release();
  }
});

// US-02 / RF4 / UC-04: reinvio link di verifica con cooldown (AC-US02-04, S13-S14).
router.post("/verifica-email/reinvio", async (req, res) => {
  const emailRaw = req.body?.email;
  if (typeof emailRaw !== "string") {
    return inviaErrore(res, "CAMPO_OBBLIGATORIO", { error: "email obbligatoria" });
  }
  const email = normalizzaEmail(emailRaw);
  if (!validaEmail(email)) {
    return inviaErrore(res, "EMAIL_NON_VALIDA");
  }

  const rispostaGenerica = () => res.status(202).json({ message: MESSAGGIO_REINVIO });

  let conn;
  let inTransazione = false;
  try {
    conn = await pool.getConnection();
    await conn.beginTransaction();
    inTransazione = true;

    const righe = await conn.query(
      "SELECT id_utente, stato, pw, google_sub FROM utente WHERE email = ? FOR UPDATE",
      [email],
    );
    const utente = Array.isArray(righe) ? righe[0] : null;

    // Email sconosciuta, account attivo o solo Google: 202 generico, nessuna scrittura.
    if (!utente || utente.stato !== "in_attesa" || (utente.google_sub && !utente.pw)) {
      await conn.rollback();
      inTransazione = false;
      return rispostaGenerica();
    }

    const attesa = leggiAttesaReinvioSecondi();
    if (attesa > 0) {
      const ultimi = await conn.query(
        "SELECT data_creazione FROM token_verifica_email WHERE fk_utente = ? " +
          "ORDER BY id_token DESC LIMIT 1",
        [utente.id_utente],
      );
      const ultimo = Array.isArray(ultimi) ? ultimi[0] : null;
      if (ultimo && Date.now() - new Date(ultimo.data_creazione).getTime() < attesa * 1000) {
        await conn.rollback();
        inTransazione = false;
        return inviaErrore(res, "TROPPE_RICHIESTE");
      }
    }

    await conn.query(
      "UPDATE token_verifica_email SET data_utilizzo = NOW() " +
        "WHERE fk_utente = ? AND data_utilizzo IS NULL",
      [utente.id_utente],
    );
    const token = generaToken();
    await conn.query(
      "INSERT INTO token_verifica_email (fk_utente, token_hash, data_creazione, data_scadenza) " +
        "VALUES (?, ?, NOW(), DATE_ADD(NOW(), INTERVAL 24 HOUR))",
      [utente.id_utente, token.hash],
    );

    try {
      await accodaVerificaEmail(conn, {
        utente: { id_utente: utente.id_utente, email },
        token,
      });
    } catch (errOutbox) {
      errOutbox.tipo = "outbox";
      throw errOutbox;
    }

    await conn.commit();
    inTransazione = false;
    return rispostaGenerica();
  } catch (err) {
    if (conn && inTransazione) {
      try {
        await conn.rollback();
      } catch {
        // Rilascio in finally.
      }
    }
    if (err?.tipo === "outbox") {
      console.error("POST /utenti/verifica-email/reinvio errore outbox", err.code ?? err.errno ?? "sconosciuto");
      return inviaErrore(res, "SERVIZIO_EMAIL_NON_DISPONIBILE");
    }
    console.error("POST /utenti/verifica-email/reinvio errore", err?.code ?? err?.errno ?? "sconosciuto");
    return inviaErrore(res, "ERRORE_INTERNO");
  } finally {
    if (conn) conn.release();
  }
});

// US-02 / RF4 / UC-04: registrazione con identita' Google (AC-US02-05, S16-S19).
// L'id_token e' verificato PRIMA di qualsiasi query; nessun collegamento
// automatico a una email gia' presente (409) e nessuna email di verifica.
router.post("/google", async (req, res) => {
  const idToken = req.body?.id_token;
  if (typeof idToken !== "string" || idToken === "") {
    return inviaErrore(res, "ID_TOKEN_OBBLIGATORIO");
  }

  let info;
  try {
    info = await verificaIdToken(idToken, { clientIds: clientIds() });
  } catch (err) {
    if (err?.tipo === "non_disponibile") {
      console.error("POST /utenti/google servizio non disponibile", err.code ?? "sconosciuto");
      return inviaErrore(res, "SERVIZIO_GOOGLE_NON_DISPONIBILE");
    }
    return inviaErrore(res, err?.codice ?? "IDENTITA_GOOGLE_NON_VALIDA");
  }

  const email = normalizzaEmail(info.email);
  const nome = info.givenName;
  const cognome = info.familyName;
  if (!validaAnagrafica(nome) || !validaAnagrafica(cognome)) {
    return inviaErrore(res, "DATI_GOOGLE_INSUFFICIENTI");
  }

  let conn;
  try {
    conn = await pool.getConnection();
    const risultato = await conn.query(
      "INSERT INTO utente (nome, cognome, email, pw, google_sub, stato, data_verifica_email) " +
        "VALUES (?, ?, ?, NULL, ?, 'attivo', NOW())",
      [nome, cognome, email, info.sub],
    );
    return res.status(201).json({
      id_utente: Number(risultato.insertId),
      nome,
      cognome,
      email,
      stato: "attivo",
    });
  } catch (err) {
    const duplicata =
      err &&
      (err.code === "ER_DUP_ENTRY" ||
        err.errno === 1062 ||
        /uk_utente_(email|google_sub)/.test(err.sqlMessage ?? ""));
    if (duplicata) {
      return inviaErrore(res, "ACCOUNT_GIA_ESISTENTE");
    }
    console.error("POST /utenti/google errore", err?.code ?? err?.errno ?? "sconosciuto");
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
