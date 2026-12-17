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

  test("2. esistono esattamente le 10 tabelle attese (unione US-02 + US-06 + US-01, incl. prodotto)", async () => {
    const righe = await pool.query(
      "SELECT TABLE_NAME AS nome FROM information_schema.tables " +
        "WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'BASE TABLE'",
    );
    const nomi = righe.map((r) => r.nome).sort();
    expect(nomi).toEqual(
      [
        "email_outbox",
        "negozio",
        "operatore",
        "orario_gior",
        "pos",
        "pos_neg",
        "prodotto",
        "token_reset_password",
        "token_verifica_email",
        "utente",
      ].sort(),
    );
  });

  // US-01 / T-01 (spec §5.1/§5.2/§5.3/§5.5): colonne profilo, token_version,
  // operatore singleton, token reset condiviso, fk_operatore su outbox.
  test("11. [AC-US01-01..11 prereq] utente ha token_version=0 e colonne profilo MU-Fig.4 con default notifiche", async () => {
    const id = await inserisciUtente({ stato: "attivo" });
    const [u] = await pool.query("SELECT * FROM utente WHERE id_utente = ?", [id]);
    expect(Number(u.token_version)).toBe(0);
    expect(u.telefono).toBeNull();
    expect(u.indirizzo).toBeNull();
    expect(u.foto).toBeNull();
    expect(Number(u.notifiche_offerte)).toBe(1);
    expect(Number(u.notifiche_email)).toBe(1);
    expect(Number(u.notifiche_sms)).toBe(0);
  });

  test("12. [AC-US01-01] negozio ha token_version default 0", async () => {
    await pool.query(
      "INSERT INTO negozio (nome, email, pw, tipo) VALUES (?, ?, ?, 'permanente')",
      ["N", "tv@email.it", "hash"],
    );
    const [n] = await pool.query("SELECT token_version FROM negozio WHERE email = 'tv@email.it'");
    expect(Number(n.token_version)).toBe(0);
  });

  test("13. [AC-US01-01] operatore singleton: PK=1 con CHECK rifiuta seconda riga", async () => {
    await pool.query(
      "INSERT INTO operatore (id_operatore, email, pw) VALUES (1, 'operatore@qualit.local', 'hash-op')",
    );
    await expect(
      pool.query(
        "INSERT INTO operatore (id_operatore, email, pw) VALUES (2, 'altro@qualit.local', 'hash-op')",
      ),
    ).rejects.toThrow(/chk_operatore_singleton|CHECK/);
    await expect(
      pool.query(
        "INSERT INTO operatore (id_operatore, email, pw) VALUES (1, 'altro2@qualit.local', 'hash-op')",
      ),
    ).rejects.toMatchObject({ code: "ER_DUP_ENTRY" });
    const [o] = await pool.query("SELECT stato_account, token_version FROM operatore WHERE id_operatore = 1");
    expect(o.stato_account).toBe("attivo");
    expect(Number(o.token_version)).toBe(0);
  });

  test("14. [AC-US01-07] token_reset_password: FK cascade, hash unico, una colonna proprietario valorizzata", async () => {
    const id = await inserisciUtente({ stato: "attivo" });
    await pool.query(
      "INSERT INTO token_reset_password (ruolo, fk_utente, token_hash, data_scadenza) VALUES ('cittadino', ?, ?, NOW() + INTERVAL 1 HOUR)",
      [id, "c".repeat(64)],
    );
    await expect(
      pool.query(
        "INSERT INTO token_reset_password (ruolo, fk_utente, token_hash, data_scadenza) VALUES ('cittadino', ?, ?, NOW() + INTERVAL 1 HOUR)",
        [id, "c".repeat(64)],
      ),
    ).rejects.toMatchObject({ code: "ER_DUP_ENTRY" });
    await pool.query("DELETE FROM utente WHERE id_utente = ?", [id]);
    const [t] = await pool.query("SELECT COUNT(*) AS n FROM token_reset_password");
    expect(Number(t.n)).toBe(0);
  });

  test("15. [AC-US01-07] email_outbox.fk_operatore referenzia operatore", async () => {
    await pool.query(
      "INSERT INTO operatore (id_operatore, email, pw) VALUES (1, 'operatore@qualit.local', 'hash-op')",
    );
    await pool.query(
      "INSERT INTO email_outbox (tipo, fk_operatore, destinatario, oggetto, corpo) VALUES ('reimpostazione_password', 1, 'operatore@qualit.local', 'Reset', 'corpo')",
    );
    const [r] = await pool.query("SELECT fk_operatore FROM email_outbox");
    expect(Number(r.fk_operatore)).toBe(1);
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
