// US-01 / RF2 / UC-03: reset password comune ai tre ruoli (spec §6, S16-S20).
// Richiesta: 202 uniforme sempre (account attivo ammesso; sconosciuto, non
// attivo o in cooldown => stessa 202 senza scritture, mai 429); token
// monouso 1 h con solo hash SHA-256 in DB e link solo nel corpo outbox.
// Durante il cooldown il primo link resta valido. Conferma: 410 identico per
// sconosciuto/usato/sostituito/scaduto; policy KO non consuma il token;
// successo senza auto-login, con token_version + 1 (JWT precedenti invalidi).
import pool from "../db.js";
import { inviaErrore } from "./errori.js";
import { accodaResetPassword } from "./outbox.js";
import { hashPassword, validaPassword } from "./password.js";
import { generaToken, hashToken } from "./token.js";
import { normalizzaEmail, validaEmail } from "./validazione.js";

const MESSAGGIO_RESET =
  "Se l'indirizzo e' registrato, riceverai un'email per reimpostare la password.";

// US-01 §6: stessa finestra del reinvio verifica (CH-ACC-08), env con fallback 60s.
function leggiAttesaSecondi() {
  const raw = process.env.REINVIO_ATTESA_SECONDI;
  if (raw === undefined || String(raw).trim() === "") return 60;
  const n = Number(raw);
  if (!Number.isFinite(n) || n < 0) return 60;
  return Math.floor(n);
}

export function gestoriResetPassword(cfg) {
  const { ruoloJwt, ruoloDb, tabella, idColonna, statoColonna, fkColonna } = cfg;

  async function richiesta(req, res) {
    const emailRaw = req.body?.email;
    if (typeof emailRaw !== "string") {
      return inviaErrore(res, "EMAIL_NON_VALIDA");
    }
    const email = normalizzaEmail(emailRaw);
    if (!validaEmail(email)) {
      return inviaErrore(res, "EMAIL_NON_VALIDA");
    }
    const rispostaUniforme = () => res.status(202).json({ message: MESSAGGIO_RESET });

    let conn;
    let inTransazione = false;
    try {
      conn = await pool.getConnection();
      await conn.beginTransaction();
      inTransazione = true;

      const righe = await conn.query(
        `SELECT ${idColonna} AS id, ${statoColonna} AS stato_account FROM ${tabella} WHERE email = ? FOR UPDATE`,
        [email],
      );
      const account = Array.isArray(righe) ? righe[0] : null;

      // Solo gli account attivi sono ammessi: gli altri casi sono 202 muti.
      if (!account || account.stato_account !== "attivo") {
        await conn.rollback();
        inTransazione = false;
        return rispostaUniforme();
      }

      const attesa = leggiAttesaSecondi();
      if (attesa > 0) {
        const ultimi = await conn.query(
          `SELECT MAX(data_creazione) AS ultima FROM token_reset_password WHERE ruolo = ? AND ${fkColonna} = ?`,
          [ruoloDb, account.id],
        );
        const ultima = Array.isArray(ultimi) ? ultimi[0]?.ultima : null;
        if (ultima && Date.now() - new Date(ultima).getTime() < attesa * 1000) {
          // In cooldown: nessuna emissione e il primo link resta valido.
          await conn.rollback();
          inTransazione = false;
          return rispostaUniforme();
        }
      }

      // Una sola riga attiva: i token precedenti non usati sono invalidati.
      await conn.query(
        `UPDATE token_reset_password SET data_utilizzo = NOW() WHERE ruolo = ? AND ${fkColonna} = ? AND data_utilizzo IS NULL`,
        [ruoloDb, account.id],
      );
      const token = generaToken();
      await conn.query(
        `INSERT INTO token_reset_password (ruolo, ${fkColonna}, token_hash, data_scadenza) ` +
          "VALUES (?, ?, ?, DATE_ADD(NOW(), INTERVAL 1 HOUR))",
        [ruoloDb, account.id, token.hash],
      );

      try {
        await accodaResetPassword(conn, { ruolo: ruoloJwt, id: account.id, email, token });
      } catch (errOutbox) {
        errOutbox.tipo = "outbox";
        throw errOutbox;
      }

      await conn.commit();
      inTransazione = false;
      return rispostaUniforme();
    } catch (err) {
      if (conn && inTransazione) {
        try { await conn.rollback(); } catch { /* rilascio in finally */ }
      }
      if (err?.tipo === "outbox") {
        console.error("reset password: errore outbox", err.code ?? err.errno ?? "sconosciuto");
        return inviaErrore(res, "SERVIZIO_EMAIL_NON_DISPONIBILE");
      }
      console.error("reset password: errore richiesta", err?.code ?? err?.errno ?? "sconosciuto");
      return inviaErrore(res, "ERRORE_INTERNO");
    } finally {
      if (conn) conn.release();
    }
  }

  async function conferma(req, res) {
    const token = req.body?.token;
    if (typeof token !== "string" || token === "") {
      return inviaErrore(res, "TOKEN_OBBLIGATORIO");
    }
    const newPassword = req.body?.newPassword;
    if (typeof newPassword !== "string" || newPassword === "") {
      return inviaErrore(res, "CAMPO_OBBLIGATORIO", { error: "nuova password obbligatoria" });
    }

    let conn;
    let inTransazione = false;
    try {
      conn = await pool.getConnection();
      await conn.beginTransaction();
      inTransazione = true;

      const righe = await conn.query(
        `SELECT id_token_reset, ${fkColonna} AS fk, data_utilizzo, data_scadenza ` +
          `FROM token_reset_password WHERE token_hash = ? AND ruolo = ? FOR UPDATE`,
        [hashToken(token), ruoloDb],
      );
      const riga = Array.isArray(righe) ? righe[0] : null;
      const scaduto = !riga || new Date(riga.data_scadenza).getTime() <= Date.now();
      if (!riga || riga.data_utilizzo != null || scaduto) {
        await conn.rollback();
        inTransazione = false;
        return inviaErrore(res, "LINK_NON_VALIDO");
      }

      const colonneNome = cfg.conNome === false ? "" : ", nome";
      const colonneCognome = cfg.conCognome ? ", cognome" : "";
      const conti = await conn.query(
        `SELECT email${colonneNome}${colonneCognome} FROM ${tabella} WHERE ${idColonna} = ? FOR UPDATE`,
        [riga.fk],
      );
      const account = Array.isArray(conti) ? conti[0] : null;
      if (!account) {
        await conn.rollback();
        inTransazione = false;
        return inviaErrore(res, "LINK_NON_VALIDO");
      }

      const errorePassword = validaPassword(newPassword, {
        email: account.email,
        nome: account.nome,
        cognome: account.cognome,
      });
      if (errorePassword) {
        // Policy KO: il token non e' consumato, si puo riprovare entro 1 h.
        await conn.rollback();
        inTransazione = false;
        return inviaErrore(res, errorePassword.codice, { error: errorePassword.messaggio });
      }

      const hashed = await hashPassword(newPassword);
      await conn.query(
        `UPDATE ${tabella} SET pw = ?, token_version = token_version + 1 WHERE ${idColonna} = ?`,
        [hashed, riga.fk],
      );
      await conn.query(
        "UPDATE token_reset_password SET data_utilizzo = NOW() WHERE id_token_reset = ?",
        [riga.id_token_reset],
      );
      await conn.query(
        `UPDATE token_reset_password SET data_utilizzo = NOW() WHERE ruolo = ? AND ${fkColonna} = ? AND data_utilizzo IS NULL`,
        [ruoloDb, riga.fk],
      );
      await conn.commit();
      inTransazione = false;
      // Nessun auto-login: nessun JWT nella risposta (S18/S22).
      return res.status(200).json({ message: "Password aggiornata, accedi con la nuova password." });
    } catch (err) {
      if (conn && inTransazione) {
        try { await conn.rollback(); } catch { /* rilascio in finally */ }
      }
      console.error("reset password: errore conferma", err?.code ?? err?.errno ?? "sconosciuto");
      return inviaErrore(res, "ERRORE_INTERNO");
    } finally {
      if (conn) conn.release();
    }
  }

  return { richiesta, conferma };
}
