// US-01 / T-09: helper per inserire token di reset con date controllate.
// Nel DB finisce solo l'hash SHA-256 del token, come in produzione.
import { createHash } from "node:crypto";
import pool from "./db.js";

function formattaData(d) {
  return d.toISOString().slice(0, 19).replace("T", " ");
}

// { ruoloDb, fkCol, fkId, chiaro, dataCreazione?, dataScadenza?, dataUtilizzo? }
export async function creaTokenReset({
  ruoloDb,
  fkCol,
  fkId,
  chiaro = "token-reset-di-test",
  dataCreazione = new Date(),
  dataScadenza = new Date(Date.now() + 60 * 60 * 1000),
  dataUtilizzo = null,
}) {
  const hash = createHash("sha256").update(chiaro).digest("hex");
  // fkCol: colonna da lista chiusa interna dei test, mai da input utente.
  await pool.query(
    `INSERT INTO token_reset_password (ruolo, ${fkCol}, token_hash, data_creazione, data_scadenza, data_utilizzo) ` +
      "VALUES (?, ?, ?, ?, ?, ?)",
    [
      ruoloDb,
      fkId,
      hash,
      formattaData(dataCreazione),
      formattaData(dataScadenza),
      dataUtilizzo ? formattaData(dataUtilizzo) : null,
    ],
  );
  return chiaro;
}
