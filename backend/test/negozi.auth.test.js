import assert from "node:assert/strict";
import jwt from "jsonwebtoken";
import request from "supertest";
import { afterAll, afterEach, beforeAll, jest, test } from "@jest/globals";
import app from "../src/app.js";
import { hashPassword, verifyPassword } from "../src/lib/password.js";
import pool from "../src/db.js";

let passwordHash;

beforeAll(async () => {
  process.env.JWT_SECRET = "test-secret-for-shop-auth";
  passwordHash = await hashPassword("negozio-pass-123");
});

afterAll(async () => {
  delete process.env.JWT_SECRET;
  // Niente pool.end(): il pool e' chiuso dall'harness (setupAfterEnv US-02).
});

afterEach(() => {
  jest.restoreAllMocks();
});

async function postLogin(rows, body) {
  jest.spyOn(pool, "getConnection").mockImplementation(async () => ({
    query: async (sql) => {
      assert.match(sql, /FROM negozio/i);
      return rows;
    },
    release() {},
  }));

  return request(app).post("/negozi/login").send(body);
}

test("shop login returns a one-hour JWT with the shop role", async () => {
  const response = await postLogin([{
    id_negozio: 17,
    email: "negozio@example.it",
    pw: passwordHash,
    stato_account: "attivo",
  }], {
    email: " NEGOZIO@example.it ",
    password: "negozio-pass-123",
  });
  const body = response.body;

  assert.equal(response.status, 200);
  const claims = jwt.verify(body.token, process.env.JWT_SECRET);
  assert.equal(claims.sub, "17");
  assert.equal(claims.role, "negoziante");
  // US-01/T-04: claim tv (default 0 su riga mock senza token_version) e ruolo.
  assert.equal(claims.tv, 0);
  assert.equal(body.ruolo, "negoziante");
  assert.ok(claims.exp - claims.iat <= 60 * 60);
  assert.equal(body.email, "negozio@example.it");
});

// US-01/T-04 (S06d): negozio sospeso con password corretta -> 403 distinto.
test("shop login with correct password but suspended account -> 403 ACCOUNT_SOSPESO [AC-US01-03]", async () => {
  const response = await postLogin([{
    id_negozio: 17,
    email: "negozio@example.it",
    pw: passwordHash,
    stato_account: "sospeso",
  }], { email: "negozio@example.it", password: "negozio-pass-123" });
  assert.equal(response.status, 403);
  assert.equal(response.body.codice, "ACCOUNT_SOSPESO");
  assert.equal(response.body.token, undefined);
});

test("shop login gives the same generic error for bad password and unverified email", async () => {
  const badPassword = await postLogin([{
    id_negozio: 17,
    email: "negozio@example.it",
    pw: passwordHash,
    stato_account: "attivo",
  }], { email: "negozio@example.it", password: "wrong-password" });
  const unverified = await postLogin([{
    id_negozio: 17,
    email: "negozio@example.it",
    pw: passwordHash,
    stato_account: "in_attesa",
  }], { email: "negozio@example.it", password: "negozio-pass-123" });

  assert.equal(badPassword.status, 401);
  assert.equal(unverified.status, 401);
  assert.deepEqual(badPassword.body, unverified.body);
});

test("shop can change its own password after authentication", async () => {
  const oldHash = await hashPassword("password-attuale-lunga");
  const token = jwt.sign({ role: "negoziante" }, process.env.JWT_SECRET, {
    subject: "17",
    expiresIn: "1h",
  });
  let updatedHash;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => ({
    beginTransaction: async () => {},
    commit: async () => {},
    rollback: async () => {},
    query: async (sql, params) => {
      // US-01/T-08: handler di cambio (SELECT pw + UPDATE pw/token_version).
      if (sql.includes("SELECT pw, email, nome, stato_account")) {
        return [{
          pw: oldHash,
          email: "negozio@example.it",
          nome: "Negozio locale",
          stato_account: "attivo",
          token_version: 0,
        }];
      }
      // US-01/T-03: lookup del middleware comune (token_version) prima dell'handler.
      if (sql.includes("token_version") && !sql.includes("UPDATE")) {
        return [{ id: 17, token_version: 0, stato_account: "attivo" }];
      }
      if (sql.includes("UPDATE negozio")) {
        updatedHash = params[0];
        return { affectedRows: 1 };
      }
      throw new Error(`Unexpected query: ${sql}`);
    },
    release() {},
  }));

  const response = await request(app)
    .post("/negozi/me/password")
    .set("authorization", `Bearer ${token}`)
    .send({
      currentPassword: "password-attuale-lunga",
      newPassword: "nuova-password-lunga",
    });

  // US-01/T-08 (breaking ratificato CH-ACC-15): 204 -> 200 con nuova sessione.
  assert.equal(response.status, 200);
  assert.equal(response.body.ruolo, "negoziante");
  assert.equal(response.body.email, "negozio@example.it");
  const claims = jwt.verify(response.body.token, process.env.JWT_SECRET);
  assert.equal(claims.tv, 1);
  assert.equal(await verifyPassword("nuova-password-lunga", updatedHash), true);
});

test("authenticated shop can read its own profile without password data", async () => {
  const token = jwt.sign({ role: "negoziante" }, process.env.JWT_SECRET, {
    subject: "17",
    expiresIn: "1h",
  });
  let connectionNumber = 0;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionNumber += 1;
    return {
      query: async (sql) => {
        if (connectionNumber === 1) {
          assert.match(sql, /stato_account/);
          return [{
            id_negozio: 17,
            nome: "Negozio locale",
            email: "negozio@example.it",
            stato_account: "attivo",
          }];
        }
        if (sql.includes("FROM negozio")) {
          return [{
            id_negozio: 17,
            nome: "Negozio locale",
            email: "negozio@example.it",
            stato_account: "attivo",
          }];
        }
        return [{
          id_pos: 5,
          via: "Via Roma",
          civico: "10",
          comune: "Trento",
          cap: "38122",
          latitudine: 46.07,
          longitudine: 11.12,
          g_set: "lun",
          ora_aper: "08:00:00",
          ora_chius: "18:00:00",
        }];
      },
      release() {},
    };
  });

  const response = await request(app)
    .get("/negozi/me")
    .set("authorization", `Bearer ${token}`);
  const body = response.body;

  assert.equal(response.status, 200);
  assert.equal(body.id_negozio, 17);
  assert.equal(body.posizioni[0].civico, "10");
  assert.equal(body.posizioni[0].latitudine, 46.07);
  assert.equal("pw" in body, false);
});
