// US-01 / RF2 / UC-03: cambio password autenticato comune (spec §6, S13-S15).
// Verifica della password attuale (errata o pw NULL legacy -> 401 generico),
// stato non attivo -> codici distinti §3, nuova password in policy CH-ACC-07.
// A successo, in un'unica transazione: pw aggiornata e token_version + 1;
// la risposta 200 porta la nuova SessioneResponse (JWT al nuovo tv), tutti
// i JWT precedenti sono invalidati (S21). Restituisce [middleware, handler].
import pool from "../db.js";
import { authenticateRuolo } from "../auth/authenticate.js";
import { inviaErrore } from "./errori.js";
import { hashPassword, validaPassword, verifyPassword } from "./password.js";
import { creaSessione } from "./sessione.js";

export function gestoreCambioPassword({ ruolo, tabella, idColonna, statoColonna, conCognome = false, conNome = true }) {
  const selezione = `SELECT pw, email${conNome ? ", nome" : ""}${conCognome ? ", cognome" : ""}, ${statoColonna} AS stato_account, token_version FROM ${tabella} WHERE ${idColonna} = ? FOR UPDATE`;

  const handler = async (req, res, next) => {
    const currentPassword = req.body?.currentPassword;
    const newPassword = req.body?.newPassword;
    if (typeof currentPassword !== "string" || currentPassword === "") {
      return inviaErrore(res, "CAMPO_OBBLIGATORIO", { error: "password attuale obbligatoria" });
    }
    if (typeof newPassword !== "string" || newPassword === "") {
      return inviaErrore(res, "CAMPO_OBBLIGATORIO", { error: "nuova password obbligatoria" });
    }

    let conn;
    let inTransazione = false;
    try {
      conn = await pool.getConnection();
      await conn.beginTransaction();
      inTransazione = true;

      const righe = await conn.query(selezione, [req.auth.id]);
      const account = Array.isArray(righe) ? righe[0] : null;

      // Attuale errata o assente (legacy solo-Google, §5.4): 401 generico.
      const attualeOk = Boolean(account) && account.pw != null
        && (await verifyPassword(currentPassword, account.pw));
      if (!attualeOk) {
        await conn.rollback();
        inTransazione = false;
        return inviaErrore(res, "CREDENZIALI_NON_VALIDE");
      }

      if (account.stato_account === "in_attesa") {
        await conn.rollback();
        inTransazione = false;
        return inviaErrore(res, "EMAIL_NON_CONFERMATA");
      }
      if (account.stato_account === "sospeso") {
        await conn.rollback();
        inTransazione = false;
        return inviaErrore(res, "ACCOUNT_SOSPESO");
      }
      if (account.stato_account !== "attivo") {
        await conn.rollback();
        inTransazione = false;
        return inviaErrore(res, "CREDENZIALI_NON_VALIDE");
      }

      const errorePassword = validaPassword(newPassword, {
        email: account.email,
        nome: account.nome,
        cognome: account.cognome,
      });
      if (errorePassword) {
        await conn.rollback();
        inTransazione = false;
        return inviaErrore(res, errorePassword.codice, { error: errorePassword.messaggio });
      }

      const hashed = await hashPassword(newPassword);
      const nuovoTv = Number(account.token_version ?? 0) + 1;
      await conn.query(
        `UPDATE ${tabella} SET pw = ?, token_version = token_version + 1 WHERE ${idColonna} = ?`,
        [hashed, req.auth.id],
      );
      const sessione = creaSessione({
        id: req.auth.id, ruolo, email: account.email, tokenVersion: nuovoTv,
      });
      await conn.commit();
      inTransazione = false;
      return res.status(200).json(sessione);
    } catch (error) {
      if (conn && inTransazione) {
        try { await conn.rollback(); } catch { /* rilascio in finally */ }
      }
      return next(error);
    } finally {
      if (conn) conn.release();
    }
  };

  return [authenticateRuolo([ruolo]), handler];
}
