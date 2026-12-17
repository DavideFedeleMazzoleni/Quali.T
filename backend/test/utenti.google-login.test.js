// US-01 / T-05: POST /utenti/google/login (S07, S07b, S08, S09, S09b, §4.3).
import { OAuth2Client } from "google-auth-library";
import jwt from "jsonwebtoken";
import request from "supertest";
import app from "./helpers/app.js";
import pool from "./helpers/db.js";
import { firmaTokenGoogle, installaCertificatiDiTest } from "./helpers/google-token.js";
import { hashPassword } from "../src/lib/password.js";

let ripristina, hash;
beforeAll(async () => {
  process.env.JWT_SECRET = "test-secret-google-login";
  ripristina = installaCertificatiDiTest(OAuth2Client);
  hash = await hashPassword("Password123!");
});
afterAll(() => { ripristina?.(); delete process.env.JWT_SECRET; });

async function inserisci({ email = "giulia.bianchi@gmail.com", pw = hash, googleSub = null, stato = "attivo", tv = 0 }) {
  const r = await pool.query(
    "INSERT INTO utente (nome, cognome, email, pw, google_sub, stato, token_version) VALUES ('Giulia','Bianchi',?,?,?,?,?)",
    [email, pw, googleSub, stato, tv],
  );
  return Number(r.insertId);
}
const login = (id_token) => request(app).post("/utenti/google/login").send({ id_token });

describe("T-05 POST /utenti/google/login [AC-US01-04]", () => {
  test("1. [S07] google_sub gia collegato -> 200, nessuna verifica password locale", async () => {
    await inserisci({ googleSub: "google-sub-di-test", pw: hash, tv: 1 });
    const res = await login(firmaTokenGoogle());
    expect(res.status).toBe(200);
    expect(res.body.ruolo).toBe("cittadino");
    const claims = jwt.verify(res.body.token, process.env.JWT_SECRET);
    expect(claims).toMatchObject({ role: "cittadino", tv: 1 });
    expect(JSON.stringify(res.body)).not.toContain("google-sub-di-test");
  });

  test("2. [S07] login Google senza given/family_name -> 200 (anagrafica non necessaria, spec §4.3)", async () => {
    await inserisci({ googleSub: "google-sub-di-test" });
    const res = await login(firmaTokenGoogle({ given_name: undefined, family_name: undefined }));
    expect(res.status).toBe(200);
  });

  test("3. [S07b] email verificata = cittadino solo-password attivo -> collegamento e 200", async () => {
    const id = await inserisci({ googleSub: null });
    const res = await login(firmaTokenGoogle());
    expect(res.status).toBe(200);
    const [u] = await pool.query("SELECT google_sub FROM utente WHERE id_utente = ?", [id]);
    expect(u.google_sub).toBe("google-sub-di-test");
    // Seconda login: percorso google_sub gia collegato.
    const res2 = await login(firmaTokenGoogle());
    expect(res2.status).toBe(200);
  });

  test("4. [§4.3 p.3] email coincidente in_attesa -> 403 EMAIL_NON_CONFERMATA, nessun collegamento", async () => {
    const id = await inserisci({ stato: "in_attesa" });
    const res = await login(firmaTokenGoogle());
    expect(res.status).toBe(403);
    expect(res.body.codice).toBe("EMAIL_NON_CONFERMATA");
    const [u] = await pool.query("SELECT google_sub FROM utente WHERE id_utente = ?", [id]);
    expect(u.google_sub).toBeNull();
  });

  test("5. [§4.3 p.3] email coincidente sospeso -> 403 ACCOUNT_SOSPESO, nessun collegamento", async () => {
    const id = await inserisci({ stato: "sospeso" });
    const res = await login(firmaTokenGoogle());
    expect(res.status).toBe(403);
    expect(res.body.codice).toBe("ACCOUNT_SOSPESO");
    const [u] = await pool.query("SELECT google_sub FROM utente WHERE id_utente = ?", [id]);
    expect(u.google_sub).toBeNull();
  });

  test("6. [§4.3 p.1] google_sub collegato ma sospeso -> 403 ACCOUNT_SOSPESO", async () => {
    await inserisci({ googleSub: "google-sub-di-test", stato: "sospeso" });
    const res = await login(firmaTokenGoogle());
    expect(res.status).toBe(403);
    expect(res.body.codice).toBe("ACCOUNT_SOSPESO");
  });

  test("7. [§4.3 p.4] email coincidente con google_sub diverso -> 401, nessuna sovrascrittura", async () => {
    const id = await inserisci({ googleSub: "altro-sub" });
    const res = await login(firmaTokenGoogle());
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("CREDENZIALI_NON_VALIDE");
    const [u] = await pool.query("SELECT google_sub FROM utente WHERE id_utente = ?", [id]);
    expect(u.google_sub).toBe("altro-sub");
  });

  test("8. [S09b] nessun account con quell'email -> 403 REGISTRAZIONE_NECESSARIA, nessuna riga creata", async () => {
    const res = await login(firmaTokenGoogle());
    expect(res.status).toBe(403);
    expect(res.body.codice).toBe("REGISTRAZIONE_NECESSARIA");
    const [n] = await pool.query("SELECT COUNT(*) AS n FROM utente");
    expect(Number(n.n)).toBe(0);
  });

  test("9. [S08] token invalido / email non verificata -> 401 codici US-02; id_token assente -> 400", async () => {
    let res = await login("non-e-un-jwt");
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("IDENTITA_GOOGLE_NON_VALIDA");
    res = await login(firmaTokenGoogle({ email_verified: false }));
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("EMAIL_GOOGLE_NON_VERIFICATA");
    res = await request(app).post("/utenti/google/login").send({});
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("ID_TOKEN_OBBLIGATORIO");
  });

  test("10. [S09] nessun endpoint Google su /negozi o /operatori -> 404", async () => {
    let res = await request(app).post("/negozi/google/login").send({ id_token: firmaTokenGoogle() });
    expect(res.status).toBe(404);
    res = await request(app).post("/operatori/google/login").send({ id_token: firmaTokenGoogle() });
    expect(res.status).toBe(404);
  });
});
