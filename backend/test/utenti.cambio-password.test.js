// US-01 / T-08: cambio password tre ruoli con nuova sessione (S13-S15, S21, S07c, legacy).
import { OAuth2Client } from "google-auth-library";
import jwt from "jsonwebtoken";
import request from "supertest";
import app from "./helpers/app.js";
import pool from "./helpers/db.js";
import { firmaTokenSessione } from "../src/lib/sessione.js";
import { firmaTokenGoogle, installaCertificatiDiTest } from "./helpers/google-token.js";
import { hashPassword } from "../src/lib/password.js";

let hash, ripristina;
beforeAll(async () => {
  process.env.JWT_SECRET = "test-secret-cambio-us01";
  hash = await hashPassword("Vecchia!Pass42");
  ripristina = installaCertificatiDiTest(OAuth2Client);
});
afterAll(() => { ripristina?.(); delete process.env.JWT_SECRET; });

async function cittadino({ stato = "attivo", pw = hash, googleSub = null } = {}) {
  const r = await pool.query(
    "INSERT INTO utente (nome, cognome, email, pw, google_sub, stato) VALUES ('Mario','Rossi','cambio@email.it',?,?,?)",
    [pw, googleSub, stato],
  );
  const id = Number(r.insertId);
  return { id, token: firmaTokenSessione({ id, ruolo: "cittadino", tokenVersion: 0 }) };
}

describe("T-08 cambio password cittadino [AC-US01-06]", () => {
  test("1. [S13/S21] cambio OK -> 200 nuovo JWT tv+1; vecchio token 401; nuova password accede, vecchia no", async () => {
    const { token } = await cittadino();
    const res = await request(app).post("/utenti/me/password")
      .set("authorization", `Bearer ${token}`)
      .send({ currentPassword: "Vecchia!Pass42", newPassword: "Nuova!Pass42" });
    expect(res.status).toBe(200);
    expect(res.body).toMatchObject({ ruolo: "cittadino", email: "cambio@email.it" });
    const claims = jwt.verify(res.body.token, process.env.JWT_SECRET);
    expect(claims.tv).toBe(1);
    // S21: il token usato per il cambio e' invalido subito dopo.
    const vecchio = await request(app).get("/utenti/me").set("authorization", `Bearer ${token}`);
    expect(vecchio.status).toBe(401);
    const respNuovo = await request(app).get("/utenti/me").set("authorization", `Bearer ${res.body.token}`);
    expect(respNuovo.status).toBe(200);
    const loginNuova = await request(app).post("/utenti/login")
      .send({ email: "cambio@email.it", password: "Nuova!Pass42" });
    expect(loginNuova.status).toBe(200);
    const loginVecchia = await request(app).post("/utenti/login")
      .send({ email: "cambio@email.it", password: "Vecchia!Pass42" });
    expect(loginVecchia.status).toBe(401);
  });

  test("2. [S14] attuale errata -> 401 generico; nuova fuori policy -> 400; password invariata", async () => {
    const { token } = await cittadino();
    let res = await request(app).post("/utenti/me/password")
      .set("authorization", `Bearer ${token}`)
      .send({ currentPassword: "sbagliata-123", newPassword: "Nuova!Pass42" });
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("CREDENZIALI_NON_VALIDE");
    res = await request(app).post("/utenti/me/password")
      .set("authorization", `Bearer ${token}`)
      .send({ currentPassword: "Vecchia!Pass42", newPassword: "corta" });
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("PASSWORD_NON_VALIDA");
    const login = await request(app).post("/utenti/login")
      .send({ email: "cambio@email.it", password: "Vecchia!Pass42" });
    expect(login.status).toBe(200);
  });

  test("3. [S15] senza token -> 401 NON_AUTENTICATO; campi mancanti -> 400 CAMPO_OBBLIGATORIO", async () => {
    const { token } = await cittadino();
    let res = await request(app).post("/utenti/me/password")
      .send({ currentPassword: "Vecchia!Pass42", newPassword: "Nuova!Pass42" });
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("NON_AUTENTICATO");
    res = await request(app).post("/utenti/me/password")
      .set("authorization", `Bearer ${token}`).send({ currentPassword: "Vecchia!Pass42" });
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("CAMPO_OBBLIGATORIO");
  });

  test("4. legacy pw IS NULL (solo Google) -> cambio negato 401 finche assente (§5.4)", async () => {
    const { token } = await cittadino({ pw: null, googleSub: "sub-legacy" });
    const res = await request(app).post("/utenti/me/password")
      .set("authorization", `Bearer ${token}`)
      .send({ currentPassword: "qualsiasi-cosa-1", newPassword: "Nuova!Pass42" });
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("CREDENZIALI_NON_VALIDE");
  });

  test("5. [S07c] account nato da registrazione Google (T-06): cambio locale applicabile", async () => {
    const reg = await request(app).post("/utenti/google")
      .send({ id_token: firmaTokenGoogle(), password: "Google!Pass42" });
    expect(reg.status).toBe(201);
    const login = await request(app).post("/utenti/login")
      .send({ email: "giulia.bianchi@gmail.com", password: "Google!Pass42" });
    expect(login.status).toBe(200);
    const res = await request(app).post("/utenti/me/password")
      .set("authorization", `Bearer ${login.body.token}`)
      .send({ currentPassword: "Google!Pass42", newPassword: "Cambiate!42Ok" });
    expect(res.status).toBe(200);
    expect(res.body.ruolo).toBe("cittadino");
  });

  test("6. account sospeso con attuale corretta -> 403 ACCOUNT_SOSPESO (codice distinto §2.2)", async () => {
    const { token } = await cittadino({ stato: "sospeso" });
    const res = await request(app).post("/utenti/me/password")
      .set("authorization", `Bearer ${token}`)
      .send({ currentPassword: "Vecchia!Pass42", newPassword: "Nuova!Pass42" });
    expect(res.status).toBe(403);
    expect(res.body.codice).toBe("ACCOUNT_SOSPESO");
  });
});

describe("T-08 cambio password negozio/operatore", () => {
  test("7. [S13] negozio: cambio -> 200 con nuovo token (era 204), token legacy poi invalidato (S25)", async () => {
    const rn = await pool.query(
      "INSERT INTO negozio (nome, email, pw, tipo) VALUES ('Neg','cambio.neg@email.it',?,'permanente')", [hash],
    );
    const legacy = jwt.sign({ role: "negoziante" }, process.env.JWT_SECRET, {
      subject: String(Number(rn.insertId)), expiresIn: "1h",
    });
    const res = await request(app).post("/negozi/me/password")
      .set("authorization", `Bearer ${legacy}`)
      .send({ currentPassword: "Vecchia!Pass42", newPassword: "Nuova!Pass42" });
    expect(res.status).toBe(200);
    expect(res.body).toMatchObject({ ruolo: "negoziante", email: "cambio.neg@email.it" });
    const claims = jwt.verify(res.body.token, process.env.JWT_SECRET);
    expect(claims.tv).toBe(1);
    const dopo = await request(app).get("/negozi/me").set("authorization", `Bearer ${legacy}`);
    expect(dopo.status).toBe(401);
    const login = await request(app).post("/negozi/login")
      .send({ email: "cambio.neg@email.it", password: "Nuova!Pass42" });
    expect(login.status).toBe(200);
  });

  test("8. [S13/S21] operatore: cambio -> 200 nuovo token; JWT precedente 401 sul cambio successivo", async () => {
    await pool.query(
      "INSERT INTO operatore (id_operatore, email, pw) VALUES (1,'operatore@qualit.local',?)", [hash],
    );
    const token0 = firmaTokenSessione({ id: 1, ruolo: "operatore", tokenVersion: 0 });
    const res = await request(app).post("/operatori/me/password")
      .set("authorization", `Bearer ${token0}`)
      .send({ currentPassword: "Vecchia!Pass42", newPassword: "Nuova!Pass42" });
    expect(res.status).toBe(200);
    expect(res.body.ruolo).toBe("operatore");
    const claims = jwt.verify(res.body.token, process.env.JWT_SECRET);
    expect(claims).toMatchObject({ role: "operatore", tv: 1 });
    const riuso = await request(app).post("/operatori/me/password")
      .set("authorization", `Bearer ${token0}`)
      .send({ currentPassword: "Nuova!Pass42", newPassword: "Altra!Pass42" });
    expect(riuso.status).toBe(401);
    const login = await request(app).post("/operatori/login")
      .send({ email: "operatore@qualit.local", password: "Nuova!Pass42" });
    expect(login.status).toBe(200);
  });

  test("9. token di altro ruolo sul cambio -> 403 RUOLO_NON_AUTORIZZATO", async () => {
    const { token } = await cittadino();
    const res = await request(app).post("/operatori/me/password")
      .set("authorization", `Bearer ${token}`)
      .send({ currentPassword: "Vecchia!Pass42", newPassword: "Nuova!Pass42" });
    expect(res.status).toBe(403);
    expect(res.body.codice).toBe("RUOLO_NON_AUTORIZZATO");
  });
});
