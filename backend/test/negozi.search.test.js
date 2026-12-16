import assert from "node:assert/strict";
import request from "supertest";
import { afterAll, afterEach, beforeAll, jest, test } from "@jest/globals";
import app from "../src/app.js";
import pool from "../src/db.js";

const originalGeocodingKey = process.env.GOOGLE_MAPS_API_KEY;

beforeAll(() => {
  process.env.GOOGLE_MAPS_API_KEY = "test-key";
});

afterAll(async () => {
  if (originalGeocodingKey === undefined) delete process.env.GOOGLE_MAPS_API_KEY;
  else process.env.GOOGLE_MAPS_API_KEY = originalGeocodingKey;
  // Niente pool.end(): il pool e' chiuso dall'harness (setupAfterEnv US-02).
});

afterEach(() => {
  jest.restoreAllMocks();
});

test("shop search uses GPS, distance radius and returns the nearest location with hours", async () => {
  let connectionRequested = false;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionRequested = true;
    return {
      query: async (sql, params) => {
        assert.match(sql, /HAVING distanza_km <= \?/);
        assert.match(sql, /ORDER BY distanza_km, n\.id_negozio/);
        assert.match(sql, /p2\.latitudine IS NOT NULL/);
        assert.deepEqual(params, [46.07, 46.07, 11.12, 46.07, 46.07, 11.12, 5, 10, 0]);
        return [
          {
            id_negozio: 17,
            nome: "Negozio test",
            telefono: "0461000000",
            tipo: "permanente",
            id_pos: 5,
            via: "Via Roma",
            civico: "10",
            comune: "Trento",
            cap: "38122",
            latitudine: "46.07",
            longitudine: "11.12",
            g_set: "lun",
            ora_aper: "08:00:00",
            ora_chius: "18:00:00",
            distanza_km: "0",
          },
          {
            id_negozio: 17,
            nome: "Negozio test",
            telefono: "0461000000",
            tipo: "permanente",
            id_pos: 5,
            via: "Via Roma",
            civico: "10",
            comune: "Trento",
            cap: "38122",
            latitudine: "46.07",
            longitudine: "11.12",
            g_set: "mar",
            ora_aper: "08:00:00",
            ora_chius: "18:00:00",
            distanza_km: "0",
          },
        ];
      },
      release() {},
    };
  });

  const response = await request(app)
    .get("/negozi/ricerca")
    .query({
      latitudine: 46.07,
      longitudine: 11.12,
      raggio_km: 5,
      limit: 10,
    });

  assert.equal(response.status, 200);
  assert.equal(connectionRequested, true);
  assert.equal(response.body.length, 1);
  assert.equal(response.body[0].distanza_km, 0);
  assert.equal(response.body[0].posizione.orari.length, 2);
});

test("shop search geocodes a typed address without saving the user's location", async () => {
  const originalFetch = globalThis.fetch;
  jest.spyOn(globalThis, "fetch").mockImplementation(async (input, options) => {
    if (new URL(input).hostname === "maps.googleapis.com") {
      assert.equal(
        new URL(input).searchParams.get("address"),
        "Via Roma, Trento",
      );
      return {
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
      };
    }
    return originalFetch(input, options);
  });
  let savedQueries = 0;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => ({
    query: async (sql, params) => {
      savedQueries += 1;
      assert.match(sql, /HAVING distanza_km <= \?/);
      assert.deepEqual(params.slice(-3), [10, 50, 0]);
      return [];
    },
    release() {},
  }));

  const response = await request(app)
    .get("/negozi/ricerca")
    .query({ indirizzo: "Via Roma, Trento" });

  assert.equal(response.status, 200);
  assert.deepEqual(response.body, []);
  assert.equal(savedQueries, 1);
});

test("shop search rejects incomplete or invalid location inputs before database access", async () => {
  let connectionRequested = false;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionRequested = true;
    throw new Error("Invalid search input must not reach the database");
  });

  const missingCoordinate = await request(app)
    .get("/negozi/ricerca")
    .query({ latitudine: 46.07 });
  const invalidRadius = await request(app)
    .get("/negozi/ricerca")
    .query({ latitudine: 46.07, longitudine: 11.12, raggio_km: 101 });
  const blankCoordinate = await request(app)
    .get("/negozi/ricerca")
    .query({ latitudine: "", longitudine: 11.12 });

  assert.equal(missingCoordinate.status, 400);
  assert.equal(invalidRadius.status, 400);
  assert.equal(blankCoordinate.status, 400);
  assert.equal(connectionRequested, false);
});
