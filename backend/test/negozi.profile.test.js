import { afterAll, afterEach, beforeAll, expect, jest, test } from "@jest/globals";
import jwt from "jsonwebtoken";
import request from "supertest";
import app from "../src/app.js";
import pool from "../src/db.js";

const originalGeocodingKey = process.env.GOOGLE_MAPS_API_KEY;
const secret = "test-secret-for-shop-profile";
let token;

const aggiornamentoValido = {
  nome: "Negozio aggiornato",
  telefono: "0461000000",
  tipo: "permanente",
  posizioni: [{
    via: "Via Nuova",
    civico: "5",
    comune: "Trento",
    cap: "38121",
    orari: [{ g_set: "mar", ora_aper: "09:00", ora_chius: "19:00" }],
  }],
};

beforeAll(() => {
  process.env.JWT_SECRET = secret;
  process.env.GOOGLE_MAPS_API_KEY = "test-key";
  token = jwt.sign({ role: "negoziante" }, secret, {
    subject: "17",
    expiresIn: "1h",
  });
});

afterEach(() => {
  jest.restoreAllMocks();
});

afterAll(async () => {
  if (originalGeocodingKey === undefined) delete process.env.GOOGLE_MAPS_API_KEY;
  else process.env.GOOGLE_MAPS_API_KEY = originalGeocodingKey;
  delete process.env.JWT_SECRET;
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

function contextConnection() {
  return {
    query: async (sql, params) => {
      expect(sql).toMatch(/FROM negozio/i);
      expect(params).toEqual([17]);
      return [{
        id_negozio: 17,
        nome: "Negozio locale",
        email: "negozio@example.it",
        telefono: null,
        tipo: "permanente",
        stato_account: "attivo",
      }];
    },
    release() {},
  };
}

// US-01/T-13: prima connessione = lookup auth (tv), seconda = middleware
// di contesto; terza = handler PUT (transactionRequested = handler avviato).
function mockPutConnections(onInsertPos) {
  let connectionNumber = 0;
  let transactionRequested = false;
  let committed = false;
  let rolledBack = false;
  let posParams;
  const executed = [];

  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionNumber += 1;
    if (connectionNumber <= 2) return contextConnection();
    transactionRequested = true;
    return {
      beginTransaction: async () => {},
      commit: async () => { committed = true; },
      rollback: async () => { rolledBack = true; },
      release() {},
      query: async (sql, params) => {
        executed.push(sql);
        if (sql.startsWith("INSERT INTO pos ")) {
          posParams = params;
          if (onInsertPos) return onInsertPos();
          return { insertId: 11 };
        }
        if (sql.includes("UPDATE negozio")) return { affectedRows: 1 };
        if (sql.includes("SELECT fk_pos FROM pos_neg")) return [{ fk_pos: 5 }];
        if (sql.includes("DELETE FROM pos_neg")) return {};
        if (sql.includes("DELETE FROM pos")) return {};
        if (sql.includes("INSERT INTO pos_neg")) return {};
        if (sql.includes("INSERT INTO orario_gior")) return {};
        if (sql.includes("JOIN pos p")) {
          return [{
            id_pos: 11,
            via: "Via Nuova",
            civico: "5",
            comune: "Trento",
            cap: "38121",
            latitudine: 46.07,
            longitudine: 11.12,
            g_set: "mar",
            ora_aper: "09:00:00",
            ora_chius: "19:00:00",
          }];
        }
        if (sql.includes("FROM negozio")) {
          return [{
            id_negozio: 17,
            nome: "Negozio aggiornato",
            email: "negozio@example.it",
            telefono: "0461000000",
            tipo: "permanente",
            stato_account: "attivo",
          }];
        }
        throw new Error(`Unexpected query: ${sql}`);
      },
    };
  });

  return {
    get transactionRequested() { return transactionRequested; },
    get committed() { return committed; },
    get rolledBack() { return rolledBack; },
    get posParams() { return posParams; },
    executed,
  };
}

test("authenticated shop updates its profile and the new address is re-geocoded", async () => {
  stubGeocodingOk();
  const state = mockPutConnections();

  const response = await request(app)
    .put("/negozi/me")
    .set("authorization", `Bearer ${token}`)
    .send(aggiornamentoValido);

  expect(response.status).toBe(200);
  expect(response.body.nome).toBe("Negozio aggiornato");
  expect(response.body.posizioni[0].civico).toBe("5");
  expect(response.body.posizioni[0].latitudine).toBe(46.07);
  expect(state.posParams).toEqual(["Via Nuova", "5", "Trento", "38121", 46.07, 11.12]);
  expect(state.committed).toBe(true);
  expect(state.rolledBack).toBe(false);
});

test("profile update to a duplicate address returns 409 and rolls back", async () => {
  stubGeocodingOk();
  const state = mockPutConnections(() => {
    throw duplicateEntry("uk_pos_indirizzo");
  });

  const response = await request(app)
    .put("/negozi/me")
    .set("authorization", `Bearer ${token}`)
    .send(aggiornamentoValido);

  expect(response.status).toBe(409);
  expect(response.body.error).toMatch(/indirizzo/i);
  expect(state.rolledBack).toBe(true);
  expect(state.committed).toBe(false);
});

test("profile update with credential fields is rejected before writing", async () => {
  const state = mockPutConnections();

  const response = await request(app)
    .put("/negozi/me")
    .set("authorization", `Bearer ${token}`)
    .send({ ...aggiornamentoValido, password: "nuova-password-lunga" });

  expect(response.status).toBe(400);
  expect(response.body.error).toMatch(/non sono modificabili/);
  expect(state.transactionRequested).toBe(false);
});

test("profile update with failed geocoding returns 422 and writes nothing", async () => {
  jest.spyOn(globalThis, "fetch").mockResolvedValue({
    ok: true,
    json: async () => ({ status: "ZERO_RESULTS", results: [] }),
  });
  const state = mockPutConnections();

  const response = await request(app)
    .put("/negozi/me")
    .set("authorization", `Bearer ${token}`)
    .send(aggiornamentoValido);

  expect(response.status).toBe(422);
  expect(state.transactionRequested).toBe(false);
});
