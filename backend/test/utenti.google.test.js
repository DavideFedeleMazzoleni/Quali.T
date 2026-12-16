// US-02 / T-09: POST /utenti/google (AC-US02-05, AC-US02-03, S16-S20).
import { OAuth2Client } from "google-auth-library";
import request from "supertest";
import app from "./helpers/app.js";
import pool from "./helpers/db.js";
import {
  firmaTokenGoogle,
  installaCertificatiDiTest,
} from "./helpers/google-token.js";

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
  test("1. token valido, email nuova -> 201 attivo, pw NULL, 0 outbox (S16)", async () => {
    const res = await request(app)
      .post("/utenti/google")
      .send({ id_token: firmaTokenGoogle() });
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
    expect(u.pw).toBeNull();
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
      .send({ id_token: firmaTokenGoogle() });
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
      .send({ id_token: firmaTokenGoogle() });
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
      .send({ id_token: firmaTokenGoogle() });
    expect(res.status).toBe(201);
    const [n] = await pool.query("SELECT pw FROM negozio");
    expect(n.pw).toBe("hash-negozio");
  });

  test("5. id_token assente / non stringa -> 400 ID_TOKEN_OBBLIGATORIO", async () => {
    let res = await request(app).post("/utenti/google").send({});
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("ID_TOKEN_OBBLIGATORIO");
    res = await request(app).post("/utenti/google").send({ id_token: 42 });
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("ID_TOKEN_OBBLIGATORIO");
    expect(await contaUtenti()).toBe(0);
  });

  test("6. token non valido -> 401 IDENTITA_GOOGLE_NON_VALIDA (S17)", async () => {
    const res = await request(app)
      .post("/utenti/google")
      .send({ id_token: "non-e-un-jwt" });
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("IDENTITA_GOOGLE_NON_VALIDA");
    expect(await contaUtenti()).toBe(0);
  });

  test("7. email_verified falso -> 401 EMAIL_GOOGLE_NON_VERIFICATA, nessun account (S17)", async () => {
    const res = await request(app)
      .post("/utenti/google")
      .send({ id_token: firmaTokenGoogle({ email_verified: false }) });
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("EMAIL_GOOGLE_NON_VERIFICATA");
    expect(await contaUtenti()).toBe(0);
  });

  test("8. senza given_name -> 401 DATI_GOOGLE_INSUFFICIENTI", async () => {
    const res = await request(app)
      .post("/utenti/google")
      .send({ id_token: firmaTokenGoogle({ given_name: undefined, family_name: undefined, name: "Giulia B" }) });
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
        .send({ id_token: firmaTokenGoogle() });
      expect(res.status).toBe(503);
      expect(res.body.codice).toBe("SERVIZIO_GOOGLE_NON_DISPONIBILE");
      expect(await contaUtenti()).toBe(0);
    } finally {
      OAuth2Client.prototype.getFederatedSignonCertsAsync = originale;
    }
  });

  test("10. registrazione password dopo Google -> 409, nessun pw aggiunto (S20)", async () => {
    await request(app)
      .post("/utenti/google")
      .send({ id_token: firmaTokenGoogle() });
    const res = await request(app).post("/utenti").send({
      nome: "Giulia",
      cognome: "Bianchi",
      email: "giulia.bianchi@gmail.com",
      password: "Segreta!Trento42",
    });
    expect(res.status).toBe(409);
    expect(res.body.codice).toBe("EMAIL_GIA_REGISTRATA");
    const [u] = await pool.query("SELECT pw FROM utente WHERE email = 'giulia.bianchi@gmail.com'");
    expect(u.pw).toBeNull();
  });
});
