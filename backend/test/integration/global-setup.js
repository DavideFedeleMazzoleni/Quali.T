import { readFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import { dirname, resolve } from "node:path";
import mariadb from "mariadb";
import dotenv from "dotenv";

const backendDirectory = resolve(dirname(fileURLToPath(import.meta.url)), "../..");
const testEnvPath = resolve(backendDirectory, ".env.test");

function assertTestDatabaseConfiguration(environment) {
  const required = ["DB_HOST", "DB_PORT", "DB_USER", "DB_PASSWORD", "DB_NAME_TEST"];
  const missing = required.filter((name) => environment[name] === undefined);
  if (missing.length) {
    throw new Error(`Configura ${missing.join(", ")} in backend/.env.test.`);
  }
  if (environment.DB_NAME_TEST !== "qualit_test") {
    throw new Error("I test di integrazione sono limitati al database qualit_test.");
  }
}

export default async function setupDatabaseTest() {
  const source = await readFile(testEnvPath, "utf8").catch(() => {
    throw new Error("Crea backend/.env.test usando backend/.env.test.example.");
  });
  const environment = dotenv.parse(source);
  assertTestDatabaseConfiguration(environment);

  const adminConnection = await mariadb.createConnection({
    host: environment.DB_HOST,
    port: Number(environment.DB_PORT),
    user: environment.DB_USER,
    password: environment.DB_PASSWORD,
  });
  try {
    await adminConnection.query(
      "CREATE DATABASE IF NOT EXISTS qualit_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci",
    );
  } finally {
    await adminConnection.end();
  }

  const connection = await mariadb.createConnection({
    host: environment.DB_HOST,
    port: Number(environment.DB_PORT),
    user: environment.DB_USER,
    password: environment.DB_PASSWORD,
    database: "qualit_test",
  });
  try {
    const schema = await readFile(resolve(backendDirectory, "../database/schema.sql"), "utf8");
    const statements = schema
      .split(/;\s*(?:\r?\n|$)/)
      .map((statement) =>
        statement
          .split(/\r?\n/)
          .filter((line) => !line.trim().startsWith("--"))
          .join("\n")
          .trim()
      )
      .filter(Boolean);
    for (const statement of statements) {
      await connection.query(statement);
    }

    const requiredColumns = [
      ["negozio", "descrizione"],
      ["email_outbox", "fk_negozio"],
      ["email_outbox", "fk_utente"],
    ];
    for (const [table, column] of requiredColumns) {
      const rows = await connection.query(
        `SHOW COLUMNS FROM \`${table}\` LIKE ?`,
        [column],
      );
      if (rows.length === 0) {
        throw new Error(
          `Lo schema qualit_test è precedente: applica database/migrations/2026-12-13-merchant-hardening.sql.`,
        );
      }
    }
  } finally {
    await connection.end();
  }
}
