import assert from "node:assert/strict";
import request from "supertest";
import { afterAll, afterEach, jest, test } from "@jest/globals";
import app from "../src/app.js";
import pool from "../src/db.js";

afterEach(() => {
  jest.restoreAllMocks();
});

afterAll(async () => {
  await pool.end();
});

test("liveness endpoint does not depend on database availability", async () => {
  jest.spyOn(pool, "getConnection").mockRejectedValue(
    new Error("The database must not be queried for liveness."),
  );

  const response = await request(app).get("/health/live");

  assert.equal(response.status, 200);
  assert.deepEqual(response.body, { status: "ok" });
});

test("readiness endpoint returns a stable 503 when the database is unavailable", async () => {
  jest.spyOn(pool, "getConnection").mockRejectedValue(new Error("Database offline"));
  jest.spyOn(console, "error").mockImplementation(() => {});

  const response = await request(app).get("/health/ready");

  assert.equal(response.status, 503);
  assert.deepEqual(response.body, {
    error: "Database non disponibile.",
    codice: "SERVIZIO_NON_DISPONIBILE",
  });
});

test("unknown routes return structured JSON errors", async () => {
  const response = await request(app).get("/percorso-inesistente");

  assert.equal(response.status, 404);
  assert.deepEqual(response.body, {
    error: "Risorsa non trovata.",
    codice: "RISORSA_NON_TROVATA",
  });
});
