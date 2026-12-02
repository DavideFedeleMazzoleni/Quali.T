import assert from "node:assert/strict";
import { once } from "node:events";
import { after, before, test } from "node:test";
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

let server;
let baseUrl;

before(async () => {
  server = app.listen(0, "127.0.0.1");
  await once(server, "listening");
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  server.close();
  await once(server, "close");
});

function duplicateEntry(indexName) {
  return Object.assign(new Error(`Duplicate entry for key '${indexName}'`), {
    code: "ER_DUP_ENTRY",
    errno: 1062,
    sqlMessage: `Duplicate entry for key '${indexName}'`,
  });
}

async function postRegistrazione(t, query) {
  let rollbackCount = 0;
  let releaseCount = 0;

  const connection = {
    beginTransaction: async () => {},
    commit: async () => {},
    rollback: async () => { rollbackCount += 1; },
    release: () => { releaseCount += 1; },
    query,
  };

  t.mock.method(pool, "getConnection", async () => connection);
  const response = await fetch(`${baseUrl}/negozi`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify(registrazioneValida),
  });

  return {
    response,
    get rollbackCount() { return rollbackCount; },
    get releaseCount() { return releaseCount; },
  };
}

test("duplicate shop address returns an address-specific conflict", async (t) => {
  const result = await postRegistrazione(t, async (sql) => {
    if (sql.includes("INSERT INTO negozio")) return { insertId: 1 };
    if (sql.startsWith("INSERT INTO pos ")) {
      throw duplicateEntry("uk_pos_indirizzo");
    }
    throw new Error(`Unexpected query: ${sql}`);
  });
  const body = await result.response.json();

  assert.equal(result.response.status, 409);
  assert.match(body.error, /indirizzo/i);
  assert.equal(result.rollbackCount, 1);
  assert.equal(result.releaseCount, 1);
});

test("duplicate shop email returns an email-specific conflict", async (t) => {
  const result = await postRegistrazione(t, async (sql) => {
    if (sql.includes("INSERT INTO negozio")) throw duplicateEntry("uk_negozio_email");
    throw new Error(`Unexpected query: ${sql}`);
  });
  const body = await result.response.json();

  assert.equal(result.response.status, 409);
  assert.match(body.error, /email/i);
  assert.doesNotMatch(body.error, /indirizzo/i);
  assert.equal(result.rollbackCount, 1);
  assert.equal(result.releaseCount, 1);
});

test("an unrelated duplicate-key error is not reported as an email conflict", async (t) => {
  t.mock.method(console, "error", () => {});

  const result = await postRegistrazione(t, async (sql) => {
    if (sql.includes("INSERT INTO negozio")) return { insertId: 1 };
    if (sql.startsWith("INSERT INTO pos ")) return { insertId: 2 };
    if (sql.startsWith("INSERT INTO pos_neg ")) {
      throw duplicateEntry("some_other_key");
    }
    throw new Error(`Unexpected query: ${sql}`);
  });
  const body = await result.response.json();

  assert.equal(result.response.status, 500);
  assert.doesNotMatch(body.error, /email/i);
  assert.equal(result.rollbackCount, 1);
  assert.equal(result.releaseCount, 1);
});

test("invalid address data is rejected before opening a database connection", async (t) => {
  let connectionRequested = false;
  t.mock.method(pool, "getConnection", async () => {
    connectionRequested = true;
    throw new Error("Database should not be used for invalid input");
  });

  const response = await fetch(`${baseUrl}/negozi`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({
      ...registrazioneValida,
      posizioni: [{ ...registrazioneValida.posizioni[0], cap: "3812" }],
    }),
  });
  const body = await response.json();

  assert.equal(response.status, 400);
  assert.match(body.error, /CAP valido/i);
  assert.equal(connectionRequested, false);
});
