// US-01 / T-04: POST /operatori/login e assenza di creazione (S03, S05, S06d).
import jwt from "jsonwebtoken";
import request from "supertest";
import app from "./helpers/app.js";
import pool from "./helpers/db.js";
import { hashPassword } from "../src/lib/password.js";

let hashOp;
beforeAll(async () => {
  process.env.JWT_SECRET = "test-secret-operatore-us01";
  hashOp = await hashPassword("Operatore123!");
});
afterAll(() => { delete process.env.JWT_SECRET; });

async function inserisciOperatore({ pw = hashOp, stato = "attivo", tv = 0 } = {}) {
  await pool.query(
    "INSERT INTO operatore (id_operatore, email, pw, stato_account, token_version) VALUES (1,'operatore@qualit.local',?,?,?)",
    [pw, stato, tv],
  );
}

describe("T-04 POST /operatori/login [AC-US01-01, AC-US01-03]", () => {
  test("1. [S03] operatore seed credenziali corrette -> 200 role=operatore tv corrente", async () => {
    await inserisciOperatore({ tv: 1 });
    const res = await request(app).post("/operatori/login")
      .send({ email: "operatore@qualit.local", password: "Operatore123!" });
    expect(res.status).toBe(200);
    expect(res.body).toMatchObject({ ruolo: "operatore", email: "operatore@qualit.local" });
    const claims = jwt.verify(res.body.token, process.env.JWT_SECRET);
    expect(claims).toMatchObject({ sub: "1", role: "operatore", tv: 1 });
  });

  test("2. [S03] nessun endpoint di creazione operatore: POST /operatori -> 404 JSON", async () => {
    const res = await request(app).post("/operatori")
      .send({ email: "nuovo@qualit.local", password: "Operatore123!" });
    expect(res.status).toBe(404);
    const [n] = await pool.query("SELECT COUNT(*) AS n FROM operatore");
    expect(Number(n.n)).toBe(0);
  });

  test("3. [S05] password errata / email ignota -> 401 CREDENZIALI_NON_VALIDE identico", async () => {
    await inserisciOperatore();
    const err = await request(app).post("/operatori/login")
      .send({ email: "operatore@qualit.local", password: "sbagliata-123" });
    const ignota = await request(app).post("/operatori/login")
      .send({ email: "ignoto@qualit.local", password: "Operatore123!" });
    expect(err.status).toBe(401);
    expect(ignota.body).toEqual(err.body);
    expect(err.body.codice).toBe("CREDENZIALI_NON_VALIDE");
  });

  test("4. [S06d] operatore sospeso con password corretta -> 403 ACCOUNT_SOSPESO", async () => {
    await inserisciOperatore({ stato: "sospeso" });
    const res = await request(app).post("/operatori/login")
      .send({ email: "operatore@qualit.local", password: "Operatore123!" });
    expect(res.status).toBe(403);
    expect(res.body.codice).toBe("ACCOUNT_SOSPESO");
    expect(res.body.token).toBeUndefined();
  });
});
