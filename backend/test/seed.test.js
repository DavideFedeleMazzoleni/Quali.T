// US-02 / T-05: seed.sql con hash scrypt e stati coerenti.
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { verifyPassword } from "../src/lib/password.js";
import pool from "./helpers/db.js";

const qui = dirname(fileURLToPath(import.meta.url));

async function applicaSeed() {
  const sql = readFileSync(join(qui, "../../database/seed.sql"), "utf8");
  const statements = sql
    .split(";")
    .map((s) =>
      s
        .split("\n")
        .filter((riga) => !riga.trim().startsWith("--"))
        .join("\n")
        .trim(),
    )
    .filter((s) => s.length > 0 && !/^USE\b/i.test(s));
  for (const statement of statements) {
    await pool.query(statement);
  }
}

describe("T-05 seed.sql", () => {
  test("1. dopo il seed: esattamente 3 utenti e 1 negozio", async () => {
    await applicaSeed();
    const u = await pool.query("SELECT COUNT(*) AS n FROM utente");
    const n = await pool.query("SELECT COUNT(*) AS n FROM negozio");
    expect(Number(u[0].n)).toBe(3);
    expect(Number(n[0].n)).toBe(1);
  });

  test("2. nessuna pw contiene la password in chiaro", async () => {
    await applicaSeed();
    const utenti = await pool.query("SELECT pw FROM utente WHERE pw IS NOT NULL");
    const negozi = await pool.query("SELECT pw FROM negozio");
    for (const riga of [...utenti, ...negozi]) {
      expect(riga.pw).not.toContain("Password123!");
      expect(riga.pw).not.toContain("Password456!");
      expect(riga.pw).toMatch(/^scrypt\$16384\$8\$1\$/);
    }
  });

  test("3. l'hash dell'utente attivo verifica Password123!", async () => {
    await applicaSeed();
    const [mario] = await pool.query(
      "SELECT pw, stato FROM utente WHERE email = 'mario.rossi@email.it'",
    );
    expect(mario.stato).toBe("attivo");
    await expect(verifyPassword("Password123!", mario.pw)).resolves.toBe(true);
  });

  test("4. utente Google: pw IS NULL e google_sub valorizzato", async () => {
    await applicaSeed();
    const [luca] = await pool.query(
      "SELECT pw, google_sub, stato FROM utente WHERE email = 'luca.verdi@gmail.com'",
    );
    expect(luca.pw).toBeNull();
    expect(luca.google_sub).toBe("seed-google-luca");
    expect(luca.stato).toBe("attivo");
  });

  test("5. email condivisa in entrambe le tabelle con hash diversi (AC-US02-03)", async () => {
    await applicaSeed();
    const [u] = await pool.query(
      "SELECT pw FROM utente WHERE email = 'mario.rossi@email.it'",
    );
    const [n] = await pool.query(
      "SELECT pw FROM negozio WHERE email = 'mario.rossi@email.it'",
    );
    expect(u.pw).not.toBe(n.pw);
    await expect(verifyPassword("Password456!", n.pw)).resolves.toBe(true);
  });
});
