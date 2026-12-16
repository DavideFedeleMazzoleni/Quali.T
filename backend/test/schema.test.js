// US-02 / T-04 + US-06 (merge): schema.sql unificato
// (utente, token, outbox, negozio completo, pos/pos_neg/orario_gior, prodotto).
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import pool from "./helpers/db.js";

const qui = dirname(fileURLToPath(import.meta.url));
const fileSchema = join(qui, "../../database/schema.sql");

function statementSchema() {
  return readFileSync(fileSchema, "utf8")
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

async function applicaSchema() {
  for (const statement of statementSchema()) {
    await pool.query(statement);
  }
}

const utenteBase = {
  nome: "Mario",
  cognome: "Rossi",
  email: "mario.rossi@email.it",
  pw: "hash-di-prova",
};

async function inserisciUtente(extra = {}) {
  const u = { ...utenteBase, ...extra };
  const res = await pool.query(
    "INSERT INTO utente (nome, cognome, email, pw, google_sub, stato, punti) " +
      "VALUES (?, ?, ?, ?, ?, ?, ?)",
    [
      u.nome,
      u.cognome,
      u.email,
      u.pw ?? null,
      u.google_sub ?? null,
      u.stato ?? "in_attesa",
      u.punti ?? 0,
    ],
  );
  return Number(res.insertId);
}

describe("T-04 schema.sql", () => {
  test("1. applicando lo schema due volte di seguito non si ottengono errori", async () => {
    await applicaSchema();
    await applicaSchema();
  });

  test("2. esistono esattamente le 8 tabelle attese (unione US-02 + US-06, incl. prodotto)", async () => {
    const righe = await pool.query(
      "SELECT TABLE_NAME AS nome FROM information_schema.tables " +
        "WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'BASE TABLE'",
    );
    const nomi = righe.map((r) => r.nome).sort();
    expect(nomi).toEqual(
      [
        "email_outbox",
        "negozio",
        "orario_gior",
        "pos",
        "pos_neg",
        "prodotto",
        "token_verifica_email",
        "utente",
      ].sort(),
    );
  });

  test("3. utente.email duplicata -> ER_DUP_ENTRY su uk_utente_email", async () => {
    await inserisciUtente();
    await expect(inserisciUtente()).rejects.toMatchObject({ code: "ER_DUP_ENTRY" });
  });

  test("4. google_sub duplicato -> ER_DUP_ENTRY su uk_utente_google_sub", async () => {
    await inserisciUtente({ email: "a@email.it", pw: null, google_sub: "sub-1" });
    await expect(
      inserisciUtente({ email: "b@email.it", pw: null, google_sub: "sub-1" }),
    ).rejects.toMatchObject({ code: "ER_DUP_ENTRY" });
  });

  test("5. utente senza pw e senza google_sub -> violazione chk_utente_credenziali", async () => {
    await expect(
      inserisciUtente({ pw: null, google_sub: null }),
    ).rejects.toThrow(/chk_utente_credenziali/);
  });

  test("6. punti = -1 -> violazione chk_utente_punti", async () => {
    await expect(inserisciUtente({ punti: -1 })).rejects.toThrow(/chk_utente_punti/);
  });

  test("7. stessa email in negozio e utente -> consentito (precondizione AC-US02-03)", async () => {
    await pool.query(
      "INSERT INTO negozio (nome, email, pw, tipo) VALUES (?, ?, ?, 'permanente')",
      ["Negozio di Mario", utenteBase.email, "hash-negozio"],
    );
    const id = await inserisciUtente();
    expect(id).toBeGreaterThan(0);
  });

  test("8. eliminando un utente i suoi token vengono eliminati (cascade)", async () => {
    const id = await inserisciUtente();
    await pool.query(
      "INSERT INTO token_verifica_email (fk_utente, token_hash, data_scadenza) " +
        "VALUES (?, ?, NOW() + INTERVAL 24 HOUR)",
      [id, "a".repeat(64)],
    );
    await pool.query("DELETE FROM utente WHERE id_utente = ?", [id]);
    const token = await pool.query(
      "SELECT COUNT(*) AS n FROM token_verifica_email WHERE fk_utente = ?",
      [id],
    );
    expect(Number(token[0].n)).toBe(0);
  });

  test("9. token_hash duplicato -> ER_DUP_ENTRY", async () => {
    const id = await inserisciUtente();
    const hash = "b".repeat(64);
    for (let i = 0; i < 2; i++) {
      const azione = pool.query(
        "INSERT INTO token_verifica_email (fk_utente, token_hash, data_scadenza) " +
          "VALUES (?, ?, NOW() + INTERVAL 24 HOUR)",
        [id, hash],
      );
      if (i === 0) await azione;
      else await expect(azione).rejects.toMatchObject({ code: "ER_DUP_ENTRY" });
    }
  });

  // US-06 / CH-ACC-14 (aggiunto al merge): univocita' indirizzo negozio.
  test("10. indirizzo pos duplicato -> ER_DUP_ENTRY su uk_pos_indirizzo", async () => {
    const inserisciPos = () => pool.query(
      "INSERT INTO pos (via, civico, comune, cap, latitudine, longitudine) " +
        "VALUES ('Via Roma', '10', 'Trento', '38122', 46.07, 11.12)",
    );
    await inserisciPos();
    await expect(inserisciPos()).rejects.toMatchObject({ code: "ER_DUP_ENTRY" });
  });
});
