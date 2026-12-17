// US-01 / T-03: middleware comune per ruolo con verifica tv (spec §2.2/§2.4).
import jwt from "jsonwebtoken";
import request from "supertest";
import app from "./helpers/app.js";
import pool from "./helpers/db.js";
import { authenticateRuolo } from "../src/auth/authenticate.js";
import { firmaTokenSessione } from "../src/lib/sessione.js";

let idCittadino, idNegozio;

beforeAll(() => {
  process.env.JWT_SECRET = "test-secret-auth-us01";
});

// Il reset globale (setupAfterEnv) tronca le tabelle prima di ogni caso:
// i fixture vanno ricreati qui, dopo quel reset.
beforeEach(async () => {
  const ru = await pool.query(
    "INSERT INTO utente (nome, cognome, email, pw, stato) VALUES ('Mario','Rossi','auth.citt@email.it','hash','attivo')",
  );
  idCittadino = Number(ru.insertId);
  const rn = await pool.query(
    "INSERT INTO negozio (nome, email, pw, tipo) VALUES ('Neg','auth.neg@email.it','hash','permanente')",
  );
  idNegozio = Number(rn.insertId);
  await pool.query(
    "INSERT INTO operatore (id_operatore, email, pw) VALUES (1, 'operatore@qualit.local', 'hash-op')",
  );
});

afterAll(() => {
  delete process.env.JWT_SECRET;
});

// Invoca il middleware con req/res finti; risolve a {status?, nextChiamato, auth}.
async function invoca(mw, headers = {}) {
  const req = { get: (nome) => headers[nome.toLowerCase()], headers };
  let statusCode = null, body = null, nextErr = null, nextOk = false;
  const res = {
    status(c) { statusCode = c; return this; },
    json(b) { body = b; return this; },
  };
  await mw(req, res, (err) => { if (err) nextErr = err; else nextOk = true; });
  return { statusCode, body, nextErr, nextOk, auth: req.auth };
}

describe("T-03 authenticateRuolo [AC-US01-02, AC-US01-05]", () => {
  test("1. [S11] senza token -> 401 NON_AUTENTICATO", async () => {
    const r = await invoca(authenticateRuolo(["cittadino"]));
    expect(r.statusCode).toBe(401);
    expect(r.body.codice).toBe("NON_AUTENTICATO");
  });

  test("2. [S10] token cittadino su rotta negoziante -> 403 RUOLO_NON_AUTORIZZATO (precedenza su tv)", async () => {
    // tv volutamente stantio: il 403 di ruolo deve precedere il controllo tv.
    const token = firmaTokenSessione({ id: idCittadino, ruolo: "cittadino", tokenVersion: 99 });
    const r = await invoca(authenticateRuolo(["negoziante"]), { authorization: `Bearer ${token}` });
    expect(r.statusCode).toBe(403);
    expect(r.body.codice).toBe("RUOLO_NON_AUTORIZZATO");
  });

  test("3. token valido del ruolo ammesso -> next, req.auth popolato (idNegozio retrocompatibile)", async () => {
    const token = firmaTokenSessione({ id: idNegozio, ruolo: "negoziante", tokenVersion: 0 });
    const r = await invoca(authenticateRuolo(["negoziante"]), { authorization: `Bearer ${token}` });
    expect(r.nextOk).toBe(true);
    expect(r.auth.idNegozio).toBe(idNegozio);
    expect(r.auth.role).toBe("negoziante");
  });

  test("4. [S25] token legacy senza tv su token_version=0 -> accettato; dopo rotazione -> 401", async () => {
    const legacy = jwt.sign({ role: "negoziante" }, process.env.JWT_SECRET, {
      subject: String(idNegozio), expiresIn: "1h",
    });
    let r = await invoca(authenticateRuolo(["negoziante"]), { authorization: `Bearer ${legacy}` });
    expect(r.nextOk).toBe(true);
    await pool.query("UPDATE negozio SET token_version = 1 WHERE id_negozio = ?", [idNegozio]);
    r = await invoca(authenticateRuolo(["negoziante"]), { authorization: `Bearer ${legacy}` });
    expect(r.statusCode).toBe(401);
    expect(r.body.codice).toBe("NON_AUTENTICATO");
  });

  test("5. [S21 lato middleware] tv stantio -> 401; tv corrente -> next", async () => {
    const stantio = firmaTokenSessione({ id: idCittadino, ruolo: "cittadino", tokenVersion: 0 });
    await pool.query("UPDATE utente SET token_version = 2 WHERE id_utente = ?", [idCittadino]);
    let r = await invoca(authenticateRuolo(["cittadino"]), { authorization: `Bearer ${stantio}` });
    expect(r.statusCode).toBe(401);
    const corrente = firmaTokenSessione({ id: idCittadino, ruolo: "cittadino", tokenVersion: 2 });
    r = await invoca(authenticateRuolo(["cittadino"]), { authorization: `Bearer ${corrente}` });
    expect(r.nextOk).toBe(true);
    expect(r.auth.idUtente).toBe(idCittadino);
  });

  test("6. token scaduto/malformato -> 401 NON_AUTENTICATO", async () => {
    const scaduto = jwt.sign({ role: "cittadino", tv: 2 }, process.env.JWT_SECRET, {
      subject: String(idCittadino), expiresIn: "-1s",
    });
    let r = await invoca(authenticateRuolo(["cittadino"]), { authorization: `Bearer ${scaduto}` });
    expect(r.statusCode).toBe(401);
    r = await invoca(authenticateRuolo(["cittadino"]), { authorization: "Bearer non-un-jwt" });
    expect(r.statusCode).toBe(401);
    r = await invoca(authenticateRuolo(["cittadino"]), { authorization: "Token abc" });
    expect(r.statusCode).toBe(401);
  });

  test("7. account inesistente -> 401; JWT_SECRET assente -> prossima con errore (500)", async () => {
    const token = firmaTokenSessione({ id: 99999, ruolo: "operatore", tokenVersion: 0 });
    let r = await invoca(authenticateRuolo(["operatore"]), { authorization: `Bearer ${token}` });
    expect(r.statusCode).toBe(401);
    const salvato = process.env.JWT_SECRET;
    delete process.env.JWT_SECRET;
    try {
      const t2 = jwt.sign({ role: "operatore", tv: 0 }, "qualsiasi", { subject: "1" });
      r = await invoca(authenticateRuolo(["operatore"]), { authorization: `Bearer ${t2}` });
      expect(r.nextErr).toBeTruthy();
      expect(r.nextOk).toBe(false);
    } finally { process.env.JWT_SECRET = salvato; }
  });

  test("8. [SP04 lato middleware] token operatore su rotta cittadino -> 403", async () => {
    const token = firmaTokenSessione({ id: 1, ruolo: "operatore", tokenVersion: 0 });
    const r = await invoca(authenticateRuolo(["cittadino"]), { authorization: `Bearer ${token}` });
    expect(r.statusCode).toBe(403);
    expect(r.body.codice).toBe("RUOLO_NON_AUTORIZZATO");
  });

  test("9. integrazione: GET /negozi/me con token cittadino -> 403, senza token -> 401", async () => {
    const tokenC = firmaTokenSessione({ id: idCittadino, ruolo: "cittadino", tokenVersion: 2 });
    let res = await request(app).get("/negozi/me").set("authorization", `Bearer ${tokenC}`);
    expect(res.status).toBe(403);
    expect(res.body.codice).toBe("RUOLO_NON_AUTORIZZATO");
    res = await request(app).get("/negozi/me");
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("NON_AUTENTICATO");
  });
});
