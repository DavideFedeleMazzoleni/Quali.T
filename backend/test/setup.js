// US-02 / T-03: globalSetup Jest.
// Carica .env.test (se presente; in CI le variabili arrivano dall'ambiente),
// valida fail-fast, distrugge e ricrea il DB di test e vi applica schema.sql.
// Gli statement CREATE DATABASE/USE di schema.sql sono ignorati qui: il DB e'
// gia' selezionato e l'utente di test non ha privilegi fuori da esso.
import { existsSync, readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import dotenv from "dotenv";
import mariadb from "mariadb";
import { validaConfigTest } from "./helpers/config-test.js";

const qui = dirname(fileURLToPath(import.meta.url));
const radiceBackend = join(qui, "..");
const fileEnvTest = join(radiceBackend, ".env.test");
if (existsSync(fileEnvTest)) {
  dotenv.config({ path: fileEnvTest, quiet: true });
}

// Split ingenuo ma sufficiente per i nostri DDL: nessun ";" dentro letterali.
function applicaSchema(sql) {
  return sql
    .split(";")
    .map((s) =>
      s
        .split("\n")
        .filter((riga) => !riga.trim().startsWith("--"))
        .join("\n")
        .trim(),
    )
    .filter((s) => s.length > 0)
    .filter((s) => !/^CREATE DATABASE\b/i.test(s) && !/^USE\b/i.test(s));
}

export default async function globalSetup() {
  const cfg = validaConfigTest(process.env);
  // Allinea il pool dell'app al DB di test anche nei processi worker.
  process.env.DB_NAME = cfg.databaseTest;
  process.env.NODE_ENV = "test";

  const admin = await mariadb.createConnection({
    host: cfg.host,
    port: cfg.port,
    user: cfg.user,
    password: cfg.password,
  });
  try {
    await admin.query(`DROP DATABASE IF EXISTS \`${cfg.databaseTest}\``);
    await admin.query(
      `CREATE DATABASE \`${cfg.databaseTest}\` ` +
        "CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci",
    );
  } finally {
    await admin.end();
  }

  const conn = await mariadb.createConnection({
    host: cfg.host,
    port: cfg.port,
    user: cfg.user,
    password: cfg.password,
    database: cfg.databaseTest,
  });
  try {
    const schema = readFileSync(join(radiceBackend, "../database/schema.sql"), "utf8");
    for (const statement of applicaSchema(schema)) {
      await conn.query(statement);
    }
  } finally {
    await conn.end();
  }
}
