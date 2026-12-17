// US-02 / T-09: POST /utenti/google (AC-US02-05, AC-US02-03, S16-S20).
import { OAuth2Client } from "google-auth-library";
import request from "supertest";
import app from "./helpers/app.js";
import pool from "./helpers/db.js";
import {
  firmaTokenGoogle,
  installaCertificatiDiTest,
} from "./helpers/google-token.js";
import { verifyPassword } from "../src/lib/password.js";

let ripristina;
beforeAll(() => {
  ripristina = installaCertificatiDiTest(OAuth2Client);
});
afterAll(() => ripristina?.());

async function contaUtenti() {
  const [u] = await pool.query("SELECT COUNT(*) AS n FROM utente");
  return Number(u.n);
}

describe("T-09 POST /utenti/google", () => {
  // US-01/T-06 (CH-ACC-19): registrazione Google con password obbligatoria.
  test("1. [AC-US01-04] token valido + password, email nuova -> 201 attivo, pw hash D2, 0 outbox (S16 aggiornato)", async () => {
    const res = await request(app)
      .post("/utenti/google")
      .send({ id_token: firmaTokenGoogle(), password: "Segreta!Trento42" });
    expect(res.status).toBe(201);
    expect(res.body).toMatchObject({
      nome: "Giulia",
      cognome: "Bianchi",
      email: "giulia.bianchi@gmail.com",
      stato: "attivo",
    });
    const [u] = await pool.query("SELECT * FROM utente WHERE id_utente = ?", [
      res.body.id_utente,
    ]);
    expect(u.pw).not.toBeNull();
    await expect(verifyPassword("Segreta!Trento42", u.pw)).resolves.toBe(true);
    expect(u.google_sub).toBe("google-sub-di-test");
    expect(u.data_verifica_email).toBeTruthy();
    const [e] = await pool.query("SELECT COUNT(*) AS n FROM email_outbox");
    expect(Number(e.n)).toBe(0);
  });

  test("2. email gia' in utente (locale) -> 409, account invariato (S18)", async () => {
    await pool.query(
      "INSERT INTO utente (nome, cognome, email, pw, stato) VALUES (?, ?, ?, ?, 'in_attesa')",
      ["Giulia", "Bianchi", "giulia.bianchi@gmail.com", "hash-locale"],
    );
    const res = await request(app)
      .post("/utenti/google")
      .send({ id_token: firmaTokenGoogle(), password: "Segreta!Trento42" });
    expect(res.status).toBe(409);
    expect(res.body.codice).toBe("ACCOUNT_GIA_ESISTENTE");
    const [u] = await pool.query("SELECT * FROM utente WHERE email = 'giulia.bianchi@gmail.com'");
    expect(u.google_sub).toBeNull();
    expect(u.pw).toBe("hash-locale");
    expect(await contaUtenti()).toBe(1);
  });

  test("3. email gia' in utente (Google) -> 409, nessun secondo account", async () => {
    await pool.query(
      "INSERT INTO utente (nome, cognome, email, pw, google_sub, stato) VALUES (?, ?, ?, NULL, ?, 'attivo')",
      ["Giulia", "Bianchi", "giulia.bianchi@gmail.com", "google-sub-di-test"],
    );
    const res = await request(app)
      .post("/utenti/google")
      .send({ id_token: firmaTokenGoogle(), password: "Segreta!Trento42" });
    expect(res.status).toBe(409);
    expect(await contaUtenti()).toBe(1);
  });

  test("4. email solo in negozio -> 201, negozio invariato (S19, AC-US02-03)", async () => {
    await pool.query("INSERT INTO negozio (nome, email, pw) VALUES (?, ?, ?)", [
      "Negozio Giulia",
      "giulia.bianchi@gmail.com",
      "hash-negozio",
    ]);
    const res = await request(app)
      .post("/utenti/google")
      .send({ id_token: firmaTokenGoogle(), password: "Segreta!Trento42" });
    expect(res.status).toBe(201);
    const [n] = await pool.query("SELECT pw FROM negozio");
    expect(n.pw).toBe("hash-negozio");
  });

  test("5. [AC-US01-04] password assente viene prima (400 CAMPO_OBBLIGATORIO); poi id_token assente/non stringa (ID_TOKEN_OBBLIGATORIO)", async () => {
    let res = await request(app).post("/utenti/google").send({});
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("CAMPO_OBBLIGATORIO");
    res = await request(app).post("/utenti/google")
      .send({ id_token: firmaTokenGoogle() });
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("CAMPO_OBBLIGATORIO");
    res = await request(app).post("/utenti/google")
      .send({ id_token: 42, password: "Segreta!Trento42" });
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("ID_TOKEN_OBBLIGATORIO");
    expect(await contaUtenti()).toBe(0);
  });

  test("11. [AC-US01-04] password debole dopo verifica Google -> 400 PASSWORD_*, nessun account", async () => {
    const res = await request(app).post("/utenti/google")
      .send({ id_token: firmaTokenGoogle(), password: "corta" });
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("PASSWORD_NON_VALIDA");
    expect(await contaUtenti()).toBe(0);
  });

  test("6. token non valido -> 401 IDENTITA_GOOGLE_NON_VALIDA (S17)", async () => {
    const res = await request(app)
      .post("/utenti/google")
      .send({ id_token: "non-e-un-jwt", password: "Segreta!Trento42" });
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("IDENTITA_GOOGLE_NON_VALIDA");
    expect(await contaUtenti()).toBe(0);
  });

  test("7. email_verified falso -> 401 EMAIL_GOOGLE_NON_VERIFICATA, nessun account (S17)", async () => {
    const res = await request(app)
      .post("/utenti/google")
      .send({ id_token: firmaTokenGoogle({ email_verified: false }), password: "Segreta!Trento42" });
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("EMAIL_GOOGLE_NON_VERIFICATA");
    expect(await contaUtenti()).toBe(0);
  });

  test("8. senza given_name -> 401 DATI_GOOGLE_INSUFFICIENTI", async () => {
    const res = await request(app)
      .post("/utenti/google")
      .send({ id_token: firmaTokenGoogle({ given_name: undefined, family_name: undefined, name: "Giulia B" }), password: "Segreta!Trento42" });
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("DATI_GOOGLE_INSUFFICIENTI");
    expect(await contaUtenti()).toBe(0);
  });

  test("9. JWKS non disponibile -> 503 SERVIZIO_GOOGLE_NON_DISPONIBILE", async () => {
    const originale = OAuth2Client.prototype.getFederatedSignonCertsAsync;
    OAuth2Client.prototype.getFederatedSignonCertsAsync = async () => {
      const err = new Error("getaddrinfo ENOTFOUND www.googleapis.com");
      err.code = "ENOTFOUND";
      throw err;
    };
    try {
      const res = await request(app)
        .post("/utenti/google")
        .send({ id_token: firmaTokenGoogle(), password: "Segreta!Trento42" });
      expect(res.status).toBe(503);
      expect(res.body.codice).toBe("SERVIZIO_GOOGLE_NON_DISPONIBILE");
      expect(await contaUtenti()).toBe(0);
    } finally {
      OAuth2Client.prototype.getFederatedSignonCertsAsync = originale;
    }
  });

  test("10. [S20 aggiornato US-01] registrazione password dopo Google -> 409; pw resta quella di creazione Google (mai NULL)", async () => {
    await request(app)
      .post("/utenti/google")
      .send({ id_token: firmaTokenGoogle(), password: "Segreta!Trento42" });
    const res = await request(app).post("/utenti").send({
      nome: "Giulia",
      cognome: "Bianchi",
      email: "giulia.bianchi@gmail.com",
      password: "Segreta!Trento42",
    });
    expect(res.status).toBe(409);
    expect(res.body.codice).toBe("EMAIL_GIA_REGISTRATA");
    const [u] = await pool.query("SELECT pw FROM utente WHERE email = 'giulia.bianchi@gmail.com'");
    expect(u.pw).not.toBeNull();
    await expect(verifyPassword("Segreta!Trento42", u.pw)).resolves.toBe(true);
  });

  // US-01/T-06 (S07c): l'account Google creato ha una password locale usabile.
  test("12. [AC-US01-04, AC-US01-06 predisposizione] dopo registrazione Google: login locale e login Google entrambi 200", async () => {
    const salvato = process.env.JWT_SECRET;
    process.env.JWT_SECRET = "test-secret-s07c";
    try {
      const reg = await request(app).post("/utenti/google")
        .send({ id_token: firmaTokenGoogle(), password: "Segreta!Trento42" });
      expect(reg.status).toBe(201);
      const locale = await request(app).post("/utenti/login")
        .send({ email: "giulia.bianchi@gmail.com", password: "Segreta!Trento42" });
      expect(locale.status).toBe(200);
      expect(locale.body.ruolo).toBe("cittadino");
      const google = await request(app).post("/utenti/google/login")
        .send({ id_token: firmaTokenGoogle() });
      expect(google.status).toBe(200);
    } finally {
      if (salvato === undefined) delete process.env.JWT_SECRET;
      else process.env.JWT_SECRET = salvato;
    }
  });
});
