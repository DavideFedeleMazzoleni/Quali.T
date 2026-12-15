import { afterAll, afterEach, expect, jest, test } from "@jest/globals";
import request from "supertest";
import app from "../src/app.js";
import pool from "../src/db.js";

const registrazioneValida = {
  nome: "Negozio locale",
  email: "negozio@example.it",
  pw: "password",
  tipo: "permanente",
  posizioni: [{
    via: "Via Roma 10",
    cap: "38122",
    orari: [{ g_set: "lun", ora_aper: "08:00", ora_chius: "18:00" }],
  }],
};

afterEach(() => {
  jest.restoreAllMocks();
});

afterAll(async () => {
  await pool.end();
});

function duplicateEntry(indexName) {
  return Object.assign(new Error(`Duplicate entry for key '${indexName}'`), {
    code: "ER_DUP_ENTRY",
    errno: 1062,
    sqlMessage: `Duplicate entry for key '${indexName}'`,
  });
}

async function postRegistrazione(query) {
  let rollbackCount = 0;
  let releaseCount = 0;

  const connection = {
    beginTransaction: async () => {},
    commit: async () => {},
    rollback: async () => { rollbackCount += 1; },
    release: () => { releaseCount += 1; },
    query,
  };

  jest.spyOn(pool, "getConnection").mockResolvedValue(connection);
  const response = await request(app)
    .post("/negozi")
    .send(registrazioneValida);

  return {
    response,
    get rollbackCount() { return rollbackCount; },
    get releaseCount() { return releaseCount; },
  };
}

test("duplicate shop address returns an address-specific conflict", async () => {
  const result = await postRegistrazione(async (sql) => {
    if (sql.includes("INSERT INTO negozio")) return { insertId: 1 };
    if (sql.startsWith("INSERT INTO pos ")) {
      throw duplicateEntry("uk_pos_indirizzo");
    }
    throw new Error(`Unexpected query: ${sql}`);
  });
  expect(result.response.status).toBe(409);
  expect(result.response.body.error).toMatch(/indirizzo/i);
  expect(result.rollbackCount).toBe(1);
  expect(result.releaseCount).toBe(1);
});

test("duplicate shop email returns an email-specific conflict", async () => {
  const result = await postRegistrazione(async (sql) => {
    if (sql.includes("INSERT INTO negozio")) throw duplicateEntry("uk_negozio_email");
    throw new Error(`Unexpected query: ${sql}`);
  });
  expect(result.response.status).toBe(409);
  expect(result.response.body.error).toMatch(/email/i);
  expect(result.response.body.error).not.toMatch(/indirizzo/i);
  expect(result.rollbackCount).toBe(1);
  expect(result.releaseCount).toBe(1);
});

test("an unrelated duplicate-key error is not reported as an email conflict", async () => {
  jest.spyOn(console, "error").mockImplementation(() => {});

  const result = await postRegistrazione(async (sql) => {
    if (sql.includes("INSERT INTO negozio")) return { insertId: 1 };
    if (sql.startsWith("INSERT INTO pos ")) return { insertId: 2 };
    if (sql.startsWith("INSERT INTO pos_neg ")) {
      throw duplicateEntry("some_other_key");
    }
    throw new Error(`Unexpected query: ${sql}`);
  });
  expect(result.response.status).toBe(500);
  expect(result.response.body.error).not.toMatch(/email/i);
  expect(result.rollbackCount).toBe(1);
  expect(result.releaseCount).toBe(1);
});

test("invalid address data is rejected before opening a database connection", async () => {
  let connectionRequested = false;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionRequested = true;
    throw new Error("Database should not be used for invalid input");
  });

  const response = await request(app)
    .post("/negozi")
    .send({
      ...registrazioneValida,
      posizioni: [{ ...registrazioneValida.posizioni[0], cap: "3812" }],
    });

  expect(response.status).toBe(400);
  expect(response.body.error).toMatch(/CAP valido/i);
  expect(connectionRequested).toBe(false);
});
