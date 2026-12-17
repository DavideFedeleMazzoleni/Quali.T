// US-01 / T-04: POST /utenti/login (S01, S04 lato cittadino, S05, S06, S06b, S06c, S24).
import jwt from "jsonwebtoken";
import request from "supertest";
import app from "./helpers/app.js";
import pool from "./helpers/db.js";
import { hashPassword } from "../src/lib/password.js";

let hashMario;
beforeAll(async () => {
  process.env.JWT_SECRET = "test-secret-login-us01";
  hashMario = await hashPassword("Password123!");
});
afterAll(() => { delete process.env.JWT_SECRET; });

async function inserisciCittadino({ email, pw = hashMario, stato = "attivo", tokenVersion = 0 }) {
  const r = await pool.query(
    "INSERT INTO utente (nome, cognome, email, pw, stato, token_version) VALUES ('Mario','Rossi',?,?,?,?)",
    [email, pw, stato, tokenVersion],
  );
  return Number(r.insertId);
}

describe("T-04 POST /utenti/login [AC-US01-01, AC-US01-03]", () => {
  test("1. [S01] cittadino attivo credenziali corrette -> 200 SessioneResponse role=cittadino tv exp 1h", async () => {
    await inserisciCittadino({ email: "login.ok@email.it", tokenVersion: 2 });
    const res = await request(app).post("/utenti/login")
      .send({ email: " LOGIN.OK@email.it ", password: "Password123!" });
    expect(res.status).toBe(200);
    expect(res.body.ruolo).toBe("cittadino");
    expect(res.body.email).toBe("login.ok@email.it");
    const claims = jwt.verify(res.body.token, process.env.JWT_SECRET);
    expect(claims.role).toBe("cittadino");
    expect(claims.tv).toBe(2);
    expect(claims.exp - claims.iat).toBe(3600);
    // S24: nessun segreto oltre il JWT stesso.
    expect(JSON.stringify(res.body)).not.toMatch(/scrypt\$|Password123/);
  });

  test("2. [S05] password errata -> 401 CREDENZIALI_NON_VALIDE generico", async () => {
    await inserisciCittadino({ email: "login.err@email.it" });
    const res = await request(app).post("/utenti/login")
      .send({ email: "login.err@email.it", password: "sbagliata-123" });
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("CREDENZIALI_NON_VALIDE");
    expect(res.body.token).toBeUndefined();
  });

  test("3. [S06] email sconosciuta / campi assenti -> identico 401 generico", async () => {
    const ignota = await request(app).post("/utenti/login")
      .send({ email: "mai-vista@email.it", password: "Password123!" });
    const assenti = await request(app).post("/utenti/login").send({});
    expect(ignota.status).toBe(401);
    expect(assenti.status).toBe(401);
    expect(ignota.body).toEqual(assenti.body);
    expect(ignota.body.codice).toBe("CREDENZIALI_NON_VALIDE");
  });

  test("4. [S06] password errata su account in_attesa -> 401 generico (stato non rivelato)", async () => {
    await inserisciCittadino({ email: "login.attesa@email.it", stato: "in_attesa" });
    const res = await request(app).post("/utenti/login")
      .send({ email: "login.attesa@email.it", password: "sbagliata-123" });
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("CREDENZIALI_NON_VALIDE");
  });

  test("5. [S06b] in_attesa con password corretta -> 403 EMAIL_NON_CONFERMATA, nessun JWT", async () => {
    await inserisciCittadino({ email: "login.attesa2@email.it", stato: "in_attesa" });
    const res = await request(app).post("/utenti/login")
      .send({ email: "login.attesa2@email.it", password: "Password123!" });
    expect(res.status).toBe(403);
    expect(res.body.codice).toBe("EMAIL_NON_CONFERMATA");
    expect(res.body.token).toBeUndefined();
  });

  test("6. [S06c] sospeso con password corretta -> 403 ACCOUNT_SOSPESO, nessun JWT", async () => {
    await inserisciCittadino({ email: "login.sospeso@email.it", stato: "sospeso" });
    const res = await request(app).post("/utenti/login")
      .send({ email: "login.sospeso@email.it", password: "Password123!" });
    expect(res.status).toBe(403);
    expect(res.body.codice).toBe("ACCOUNT_SOSPESO");
    expect(res.body.token).toBeUndefined();
  });

  test("7. [S04] stessa email cittadino e negozio: login cittadino autentica solo il cittadino", async () => {
    await inserisciCittadino({ email: "doppio@email.it" });
    const hashNeg = await hashPassword("Negozio123!");
    await pool.query(
      "INSERT INTO negozio (nome, email, pw, tipo) VALUES ('N','doppio@email.it',?,'permanente')", [hashNeg],
    );
    // La password del negozio NON deve aprire la sessione cittadino.
    const err = await request(app).post("/utenti/login")
      .send({ email: "doppio@email.it", password: "Negozio123!" });
    expect(err.status).toBe(401);
    const ok = await request(app).post("/negozi/login")
      .send({ email: "doppio@email.it", password: "Negozio123!" });
    expect(ok.status).toBe(200);
    expect(ok.body.ruolo).toBe("negoziante");
    const claims = jwt.verify(ok.body.token, process.env.JWT_SECRET);
    expect(claims.role).toBe("negoziante");
  });
});
