import { afterAll, afterEach, beforeAll, expect, jest, test } from "@jest/globals";
import request from "supertest";
import app from "../src/app.js";
import { verifyPassword } from "../src/auth/password.js";
import pool from "../src/db.js";

const originalGeocodingKey = process.env.GOOGLE_MAPS_API_KEY;

const registrazioneValida = {
  nome: "Negozio locale",
  email: "negozio@example.it",
  password: "negozio-pass-123",
  tipo: "permanente",
  posizioni: [{
    via: "Via Roma",
    civico: "10",
    comune: "Trento",
    cap: "38122",
    orari: [{ g_set: "lun", ora_aper: "08:00", ora_chius: "18:00" }],
  }],
};

beforeAll(() => {
  process.env.GOOGLE_MAPS_API_KEY = "test-key";
});

afterEach(() => {
  jest.restoreAllMocks();
});

afterAll(async () => {
  if (originalGeocodingKey === undefined) delete process.env.GOOGLE_MAPS_API_KEY;
  else process.env.GOOGLE_MAPS_API_KEY = originalGeocodingKey;
  // Niente pool.end(): il pool e' chiuso dall'harness (setupAfterEnv US-02).
});

function stubGeocodingOk() {
  jest.spyOn(globalThis, "fetch").mockResolvedValue({
    ok: true,
    json: async () => ({
      status: "OK",
      results: [{
        geometry: { location: { lat: 46.07, lng: 11.12 } },
        address_components: [{
          short_name: "TN",
          types: ["administrative_area_level_2"],
        }],
      }],
    }),
  });
}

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
  let commitCount = 0;

  const connection = {
    beginTransaction: async () => {},
    commit: async () => { commitCount += 1; },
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
    get commitCount() { return commitCount; },
  };
}

test("successful registration geocodes the address and stores coordinates and a hashed password", async () => {
  stubGeocodingOk();
  let hashedPassword;
  let posParams;

  const result = await postRegistrazione(async (sql, params) => {
    if (sql.includes("INSERT INTO negozio")) {
      hashedPassword = params[2];
      return { insertId: 7 };
    }
    if (sql.startsWith("INSERT INTO pos ")) {
      posParams = params;
      return { insertId: 3 };
    }
    if (sql.startsWith("INSERT INTO pos_neg")) return {};
    if (sql.includes("INSERT INTO orario_gior")) return {};
    if (sql.includes("JOIN pos p")) {
      return [{
        id_pos: 3,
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
    }
    if (sql.includes("FROM negozio")) {
      return [{
        id_negozio: 7,
        nome: "Negozio locale",
        email: "negozio@example.it",
        telefono: null,
        tipo: "permanente",
        stato_account: "attivo",
      }];
    }
    throw new Error(`Unexpected query: ${sql}`);
  });

  expect(result.response.status).toBe(201);
  expect(result.response.body.id_negozio).toBe(7);
  expect(result.response.body.posizioni[0].civico).toBe("10");
  expect(result.response.body.posizioni[0].comune).toBe("Trento");
  expect(result.response.body.posizioni[0].latitudine).toBe(46.07);
  expect(result.response.body.posizioni[0].longitudine).toBe(11.12);
  expect("pw" in result.response.body).toBe(false);
  expect(posParams).toEqual(["Via Roma", "10", "Trento", "38122", 46.07, 11.12]);
  expect(hashedPassword).not.toBe("negozio-pass-123");
  expect(await verifyPassword("negozio-pass-123", hashedPassword)).toBe(true);
  expect(result.commitCount).toBe(1);
  expect(result.rollbackCount).toBe(0);
  expect(result.releaseCount).toBe(1);
});

test("duplicate shop address returns an address-specific conflict", async () => {
  stubGeocodingOk();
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
  stubGeocodingOk();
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
  stubGeocodingOk();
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

test("invalid address data is rejected before geocoding or opening a database connection", async () => {
  let connectionRequested = false;
  let fetchRequested = false;
  jest.spyOn(globalThis, "fetch").mockImplementation(async () => {
    fetchRequested = true;
    throw new Error("Invalid input must not be geocoded");
  });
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
  expect(fetchRequested).toBe(false);
});

test("a position without civico is rejected with 400 before any external call", async () => {
  let connectionRequested = false;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionRequested = true;
    throw new Error("Database should not be used for invalid input");
  });
  const { civico: _civico, ...senzaCivico } = registrazioneValida.posizioni[0];

  const response = await request(app)
    .post("/negozi")
    .send({ ...registrazioneValida, posizioni: [senzaCivico] });

  expect(response.status).toBe(400);
  expect(response.body.error).toMatch(/civico/);
  expect(connectionRequested).toBe(false);
});

test("registration with only the legacy pw field is rejected", async () => {
  const { password: _password, ...senzaPassword } = registrazioneValida;

  const response = await request(app)
    .post("/negozi")
    .send({ ...senzaPassword, pw: "negozio-pass-123" });

  expect(response.status).toBe(400);
  expect(response.body.error).toMatch(/password/);
});

test("geocoding not found returns 422 and writes nothing", async () => {
  jest.spyOn(globalThis, "fetch").mockResolvedValue({
    ok: true,
    json: async () => ({ status: "ZERO_RESULTS", results: [] }),
  });
  let connectionRequested = false;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionRequested = true;
    throw new Error("Database should not be used when geocoding fails");
  });

  const response = await request(app)
    .post("/negozi")
    .send(registrazioneValida);

  expect(response.status).toBe(422);
  expect(response.body.error).toMatch(/Indirizzo non trovato/);
  expect(connectionRequested).toBe(false);
});

test("geocoding provider unavailable returns 503 and writes nothing", async () => {
  jest.spyOn(globalThis, "fetch").mockRejectedValue(new Error("network down"));
  let connectionRequested = false;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionRequested = true;
    throw new Error("Database should not be used when geocoding fails");
  });

  const response = await request(app)
    .post("/negozi")
    .send(registrazioneValida);

  expect(response.status).toBe(503);
  expect(connectionRequested).toBe(false);
});
