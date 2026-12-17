// US-02 / T-03: pool condiviso dei test e reset del DB isolato.
// L'import del pool e' dinamico e successivo al caricamento di .env.test:
// il pool (src/db.js) legge le env al momento della creazione.
import { existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import dotenv from "dotenv";

const qui = dirname(fileURLToPath(import.meta.url));
const fileEnvTest = join(qui, "../../.env.test");
if (existsSync(fileEnvTest)) {
  dotenv.config({ path: fileEnvTest, quiet: true });
}
if (process.env.DB_NAME_TEST) {
  process.env.DB_NAME = process.env.DB_NAME_TEST;
}

const { default: pool } = await import("../../src/db.js");

// Tabelle note a US-02, in ordine di svuotamento (FK disattivate comunque).
const TABELLE_NOTE = [
  "prodotto",
  "token_reset_password",
  "email_outbox",
  "token_verifica_email",
  "orario_gior",
  "pos_neg",
  "pos",
  "utente",
  "operatore",
  "negozio",
];

// resetDatabase(): tronca solo le tabelle note effettivamente presenti.
// Idempotente e tollerante se una tabella non esiste ancora (T-03 precede T-04).
export async function resetDatabase() {
  let conn;
  try {
    conn = await pool.getConnection();
    const righe = await conn.query(
      "SELECT TABLE_NAME AS nome FROM information_schema.tables " +
        "WHERE TABLE_SCHEMA = DATABASE()",
    );
    const presenti = new Set(righe.map((r) => r.nome));
    const daTroncare = TABELLE_NOTE.filter((t) => presenti.has(t));
    if (daTroncare.length === 0) return;

    await conn.query("SET FOREIGN_KEY_CHECKS=0");
    try {
      for (const tabella of daTroncare) {
        // Nomi da lista chiusa interna, mai da input utente.
        await conn.query(`TRUNCATE TABLE \`${tabella}\``);
      }
    } finally {
      await conn.query("SET FOREIGN_KEY_CHECKS=1");
    }
  } finally {
    if (conn) conn.release();
  }
}

export { pool };
export default pool;
