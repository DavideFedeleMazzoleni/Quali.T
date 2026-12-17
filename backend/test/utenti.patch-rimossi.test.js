// US-02 / T-10: i PATCH pubblici che scrivevano pw in chiaro sono rimossi (CH-ACC-12).
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import request from "supertest";
import app from "./helpers/app.js";
import pool from "./helpers/db.js";

const qui = dirname(fileURLToPath(import.meta.url));

describe("T-10 PATCH /utenti rimossi", () => {
  test("1. PATCH /utenti -> 404 NON_TROVATO, nessuna riga modificata", async () => {
    const res = await request(app)
      .patch("/utenti")
      .send({ id_utente: 1, pw: "in-chiaro" });
    expect(res.status).toBe(404);
    expect(res.body.codice).toBe("NON_TROVATO");
    const [u] = await pool.query("SELECT COUNT(*) AS n FROM utente");
    expect(Number(u.n)).toBe(0);
  });

  test("2. PATCH /utenti/1 -> 404 NON_TROVATO", async () => {
    const res = await request(app).patch("/utenti/1").send({ pw: "in-chiaro" });
    expect(res.status).toBe(404);
    expect(res.body.codice).toBe("NON_TROVATO");
  });

  test("3. dopo i tentativi la pw in DB resta l'hash originale", async () => {
    await pool.query(
      "INSERT INTO utente (nome, cognome, email, pw, stato) VALUES (?, ?, ?, ?, 'attivo')",
      ["Mario", "Rossi", "mario.rossi@email.it", "hash-originale"],
    );
    await request(app).patch("/utenti").send({ email: "mario.rossi@email.it", pw: "in-chiaro" });
    await request(app).patch("/utenti/1").send({ pw: "in-chiaro" });
    const [u] = await pool.query("SELECT pw FROM utente WHERE email = 'mario.rossi@email.it'");
    expect(u.pw).toBe("hash-originale");
  });

  test("4. il router non contiene PATCH pubblici (US-01: solo PATCH /me autenticato)", () => {
    const sorgente = readFileSync(join(qui, "../src/routes/utenti.js"), "utf8");
    // US-01/T-07 reintroduce il PATCH solo come /me protetto da Bearer cittadino.
    const rottePatch = [...sorgente.matchAll(/\.patch\("([^"]+)"/g)].map((m) => m[1]);
    expect(rottePatch).toEqual(["/me"]);
    expect(sorgente).not.toMatch(/UPDATE utente SET pw/);
    expect(sorgente).not.toContain("aggiornaUtente");
  });
});
