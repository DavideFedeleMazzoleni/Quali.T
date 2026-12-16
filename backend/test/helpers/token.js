// US-02 / T-03: helper per i test di verifica email (T-08/T-11).
// Inserisce righe token con date controllate; il token in chiaro e' noto al test
// e nel DB finisce solo il suo hash SHA-256, come in produzione (spec §6.3).
import { createHash } from "node:crypto";
import pool from "./db.js";

export function hashTokenDiTest(chiaro) {
  return createHash("sha256").update(chiaro).digest("hex");
}

function formattaData(d) {
  return d.toISOString().slice(0, 19).replace("T", " ");
}

// Opzioni: { fkUtente, chiaro?, dataCreazione?, dataScadenza?, dataUtilizzo? }
// Restituisce il token in chiaro inserito.
export async function creaTokenVerifica({
  fkUtente,
  chiaro = `token-di-test-${fkUtente}`,
  dataCreazione = new Date(),
  dataScadenza = new Date(Date.now() + 24 * 60 * 60 * 1000),
  dataUtilizzo = null,
}) {
  let conn;
  try {
    conn = await pool.getConnection();
    await conn.query(
      "INSERT INTO token_verifica_email " +
        "(fk_utente, token_hash, data_creazione, data_scadenza, data_utilizzo) " +
        "VALUES (?, ?, ?, ?, ?)",
      [
        fkUtente,
        hashTokenDiTest(chiaro),
        formattaData(dataCreazione),
        formattaData(dataScadenza),
        dataUtilizzo ? formattaData(dataUtilizzo) : null,
      ],
    );
  } finally {
    if (conn) conn.release();
  }
  return chiaro;
}
