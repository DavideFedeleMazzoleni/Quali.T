// US-02 / T-07: POST /utenti registrazione con password (AC-US02-01..04, S01-S08, S21, S22).
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { jest } from "@jest/globals";
import request from "supertest";
import { verifyPassword } from "../src/lib/password.js";
import app from "./helpers/app.js";
import pool from "./helpers/db.js";

const qui = dirname(fileURLToPath(import.meta.url));

const valido = {
  nome: "Mario",
  cognome: "Rossi",
  email: "Mario.Rossi@Email.IT",
  password: "Segreta!Trento42",
};

async function conteggi() {
  const u = await pool.query("SELECT COUNT(*) AS n FROM utente");
  const t = await pool.query("SELECT COUNT(*) AS n FROM token_verifica_email");
  const e = await pool.query("SELECT COUNT(*) AS n FROM email_outbox");
  return { utenti: Number(u[0].n), token: Number(t[0].n), outbox: Number(e[0].n) };
}

async function ripristinaSchema() {
  const sql = readFileSync(join(qui, "../../database/schema.sql"), "utf8");
  const statements = sql
    .split(";")
    .map((s) =>
      s
        .split("\n")
        .filter((riga) => !riga.trim().startsWith("--"))
        .join("\n")
        .trim(),
    )
    .filter((s) => s.length > 0 && !/^CREATE DATABASE\b/i.test(s) && !/^USE\b/i.test(s));
  for (const statement of statements) await pool.query(statement);
}

describe("T-07 POST /utenti", () => {
  test("1. payload valido -> 201 in_attesa con email normalizzata (S01)", async () => {
    const res = await request(app).post("/utenti").send(valido);
    expect(res.status).toBe(201);
    expect(res.body).toMatchObject({
      nome: "Mario",
      cognome: "Rossi",
      email: "mario.rossi@email.it",
      stato: "in_attesa",
    });
    expect(res.body.id_utente).toBeGreaterThan(0);
  });

  test("2. dopo il 201: riga utente, 1 token, 1 outbox coerenti (S01)", async () => {
    const res = await request(app).post("/utenti").send(valido);
    expect(res.status).toBe(201);
    const [utente] = await pool.query(
      "SELECT * FROM utente WHERE id_utente = ?",
      [res.body.id_utente],
    );
    expect(utente.stato).toBe("in_attesa");

    const [token] = await pool.query(
      "SELECT *, TIMESTAMPDIFF(SECOND, data_creazione, data_scadenza) AS durata FROM token_verifica_email WHERE fk_utente = ?",
      [utente.id_utente],
    );
    expect(token).toBeTruthy();
    expect(token.durata).toBeGreaterThanOrEqual(24 * 3600 - 5);
    expect(token.durata).toBeLessThanOrEqual(24 * 3600 + 5);
    expect(token.data_utilizzo).toBeNull();

    const [outbox] = await pool.query(
      "SELECT * FROM email_outbox WHERE destinatario = ?",
      [utente.email],
    );
    expect(outbox).toBeTruthy();
    // Il token in chiaro sta solo nel corpo email; il suo hash e' in tabella token.
    const m = outbox.corpo.match(/token=([A-Za-z0-9_-]{43})/);
    expect(m).toBeTruthy();
    const { hashToken } = await import("../src/lib/token.js");
    expect(hashToken(m[1])).toBe(token.token_hash);
  });

  test("3. utente.pw e' hash scrypt e verifica la password inviata (S01/S21)", async () => {
    const res = await request(app).post("/utenti").send(valido);
    const [utente] = await pool.query("SELECT pw FROM utente WHERE id_utente = ?", [
      res.body.id_utente,
    ]);
    expect(utente.pw).toMatch(/^scrypt\$16384\$8\$1\$/);
    expect(utente.pw).not.toContain("Segreta!Trento42");
    await expect(verifyPassword(valido.password, utente.pw)).resolves.toBe(true);
  });

  test("4. risposta senza pw/password/token/authorization (S21)", async () => {
    const res = await request(app).post("/utenti").send(valido);
    const ser = JSON.stringify(res.body).toLowerCase();
    expect(ser).not.toContain("pw");
    expect(ser).not.toContain("password");
    expect(ser).not.toContain("token");
    expect(ser).not.toContain("authorization");
    expect(ser).not.toContain("scrypt$");
  });

  test("5. campo mancante (4 varianti) -> 400 con codice del campo (S02)", async () => {
    for (const campo of ["nome", "cognome", "email", "password"]) {
      const payload = { ...valido };
      delete payload[campo];
      const res = await request(app).post("/utenti").send(payload);
      expect(res.status).toBe(400);
      expect(res.body.codice).toBe("CAMPO_OBBLIGATORIO");
      expect(res.body.error).toContain(campo);
    }
    expect(await conteggi()).toEqual({ utenti: 0, token: 0, outbox: 0 });
  });

  test("6. email malformata (5 varianti) -> 400 EMAIL_NON_VALIDA (S03)", async () => {
    for (const email of ["mario", "mario@", "@email.it", "mario@@email.it", `${"a".repeat(247)}@email.it`]) {
      const res = await request(app).post("/utenti").send({ ...valido, email });
      expect(res.status).toBe(400);
      expect(res.body.codice).toBe("EMAIL_NON_VALIDA");
    }
    expect((await conteggi()).utenti).toBe(0);
  });

  test("7. password 7/129/comune -> 400 con codice specifico (S04)", async () => {
    let res = await request(app).post("/utenti").send({ ...valido, password: "corta12" });
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("PASSWORD_NON_VALIDA");
    res = await request(app).post("/utenti").send({ ...valido, password: "a".repeat(129) });
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("PASSWORD_NON_VALIDA");
    res = await request(app).post("/utenti").send({ ...valido, password: "Password123" });
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("PASSWORD_COMUNE");
    expect((await conteggi()).utenti).toBe(0);
  });

  test("8. email gia' in utente (case diverso) -> 409, conteggi invariati (S05/S07)", async () => {
    await request(app).post("/utenti").send(valido);
    const prima = await conteggi();
    const res = await request(app)
      .post("/utenti")
      .send({ ...valido, email: "  MARIO.ROSSI@EMAIL.IT  " });
    expect(res.status).toBe(409);
    expect(res.body.codice).toBe("EMAIL_GIA_REGISTRATA");
    expect(await conteggi()).toEqual(prima);
  });

  test("9. email solo in negozio -> 201, negozio invariato (S06, AC-US02-03)", async () => {
    await pool.query("INSERT INTO negozio (nome, email, pw) VALUES (?, ?, ?)", [
      "Negozio di Mario",
      "mario.rossi@email.it",
      "hash-negozio",
    ]);
    const res = await request(app).post("/utenti").send(valido);
    expect(res.status).toBe(201);
    const [negozio] = await pool.query("SELECT * FROM negozio");
    expect(negozio.pw).toBe("hash-negozio");
    expect((await conteggi()).utenti).toBe(1);
  });

  test("10. email di negozio con maiuscole -> salvata minuscola (S07)", async () => {
    await pool.query("INSERT INTO negozio (nome, email, pw) VALUES (?, ?, ?)", [
      "Negozio di Mario",
      "mario.rossi@email.it",
      "hash-negozio",
    ]);
    const res = await request(app).post("/utenti").send(valido);
    expect(res.status).toBe(201);
    expect(res.body.email).toBe("mario.rossi@email.it");
  });

  test("11. due POST concorrenti stessa email -> un 201 e un 409, una riga (S08)", async () => {
    const payload = { ...valido, email: "mario.rossi@email.it" };
    const esiti = await Promise.allSettled([
      request(app).post("/utenti").send(payload),
      request(app).post("/utenti").send(payload),
    ]);
    const stati = esiti.map((e) => e.value.status).sort();
    expect(stati).toEqual([201, 409]);
    expect(await conteggi()).toEqual({ utenti: 1, token: 1, outbox: 1 });
  });

  test("12. outbox non scrivibile -> 503 e rollback completo (S22)", async () => {
    await pool.query("DROP TABLE email_outbox");
    try {
      const res = await request(app).post("/utenti").send(valido);
      expect(res.status).toBe(503);
      expect(res.body.codice).toBe("SERVIZIO_EMAIL_NON_DISPONIBILE");
      const u = await pool.query("SELECT COUNT(*) AS n FROM utente");
      const t = await pool.query("SELECT COUNT(*) AS n FROM token_verifica_email");
      expect(Number(u[0].n)).toBe(0);
      expect(Number(t[0].n)).toBe(0);
    } finally {
      await ripristinaSchema();
    }
  });

  test("13. pool.getConnection che lancia -> 500 ERRORE_INTERNO senza dettagli", async () => {
    const spy = jest.spyOn(pool, "getConnection").mockRejectedValue(new Error("boom interno"));
    try {
      const res = await request(app).post("/utenti").send(valido);
      expect(res.status).toBe(500);
      expect(res.body.codice).toBe("ERRORE_INTERNO");
      expect(JSON.stringify(res.body)).not.toContain("boom interno");
    } finally {
      spy.mockRestore();
    }
  });
});
