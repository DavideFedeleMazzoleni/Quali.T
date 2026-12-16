// US-02 / RF4 / UC-04: accodamento email di verifica nell'outbox di sviluppo.
// Il token in chiaro esiste solo qui (corpo email): mai loggato ne' restituito via API.
import { linkVerifica } from "./token.js";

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
