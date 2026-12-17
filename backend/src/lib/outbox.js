// US-02 / RF4 / UC-04: accodamento email di verifica nell'outbox di sviluppo.
// Il token in chiaro esiste solo qui (corpo email): mai loggato ne' restituito via API.
import { linkResetPassword, linkVerifica } from "./token.js";

// utente: { id_utente, email }; token: { chiaro, hash } oppure stringa in chiaro.
export async function accodaVerificaEmail(conn, { utente, token }) {
  const chiaro = typeof token === "string" ? token : token.chiaro;
  const corpo =
    "Ciao e benvenuto/a in Quali.T!\n\n" +
    "Per confermare il tuo indirizzo email apri questo link:\n" +
    `${linkVerifica(chiaro)}\n\n` +
    "Il link e' valido per 24 ore.\n";

  await conn.query(
    "INSERT INTO email_outbox (tipo, destinatario, oggetto, corpo) VALUES (?, ?, ?, ?)",
    [
      "verifica_email",
      utente.email,
      "Quali.T: conferma la tua email",
      corpo,
    ],
  );
}

// US-01 / spec §5.3/§5.5: accodamento email di reset per qualsiasi ruolo.
// ruoloJwt: cittadino|negoziante|operatore; proprietario esclusivo via FK
// (fk_utente/fk_negozio/fk_operatore), token in chiaro solo nel corpo.
export async function accodaResetPassword(conn, { ruolo, id, email, token }) {
  const chiaro = typeof token === "string" ? token : token.chiaro;
  const colonna =
    ruolo === "operatore" ? "fk_operatore" : ruolo === "cittadino" ? "fk_utente" : "fk_negozio";
  const corpo =
    "Ciao!\n\n" +
    "Per reimpostare la tua password apri questo link:\n" +
    `${linkResetPassword(chiaro, ruolo)}\n\n` +
    "Il link e' valido per 1 ora.\n";
  await conn.query(
    `INSERT INTO email_outbox (tipo, ${colonna}, destinatario, oggetto, corpo) VALUES ('reimpostazione_password', ?, ?, ?, ?)`,
    [id, email, "Quali.T: reimpostazione password", corpo],
  );
}
