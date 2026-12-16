// US-02 / T-02: error handler JSON dell'app (JSON malformato, 404).
// US-06 (merge): endpoint health /health/live e /health/ready.
import { jest } from "@jest/globals";
import request from "supertest";
import app from "./helpers/app.js";
import pool from "../src/db.js";

describe("T-02 error handler app", () => {
  test("5. POST /utenti con body JSON rotto -> 400 RICHIESTA_NON_VALIDA in JSON", async () => {
    const res = await request(app)
      .post("/utenti")
      .set("Content-Type", "application/json")
      .send("{");
    expect(res.status).toBe(400);
    expect(res.headers["content-type"]).toMatch(/application\/json/);
    expect(res.body.codice).toBe("RICHIESTA_NON_VALIDA");
    expect(typeof res.body.error).toBe("string");
  });

  test("6. rotta inesistente -> 404 JSON NON_TROVATO", async () => {
    const res = await request(app).get("/rotta-inesistente");
    expect(res.status).toBe(404);
    expect(res.body.codice).toBe("NON_TROVATO");
  });
});

describe("US-06 health endpoints", () => {
  afterEach(() => {
    jest.restoreAllMocks();
  });

  test("liveness endpoint does not depend on database availability", async () => {
    jest.spyOn(pool, "getConnection").mockRejectedValue(
      new Error("The database must not be queried for liveness."),
    );

    const res = await request(app).get("/health/live");
    expect(res.status).toBe(200);
    expect(res.body).toEqual({ status: "ok" });
  });

  test("readiness endpoint returns a stable 503 when the database is unavailable", async () => {
    jest.spyOn(pool, "getConnection").mockRejectedValue(new Error("Database offline"));

    const res = await request(app).get("/health/ready");
    expect(res.status).toBe(503);
    expect(res.body).toEqual({
      error: "Database non disponibile.",
      codice: "SERVIZIO_NON_DISPONIBILE",
    });
  });
});
