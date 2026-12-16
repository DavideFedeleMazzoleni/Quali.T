import assert from "node:assert/strict";
import { test } from "@jest/globals";
import {
  geocodificaIndirizzo,
  verificaCoordinateProvincia,
} from "../src/negozi/geocoding.js";

test("uses Google Geocoding and returns a single coordinate match", async () => {
  const originalKey = process.env.GOOGLE_MAPS_API_KEY;
  process.env.GOOGLE_MAPS_API_KEY = "test-key";
  let requestedUrl;

  try {
    const result = await geocodificaIndirizzo({
      via: "Via Roma",
      civico: "10",
      comune: "Trento",
      cap: "38122",
    }, async (url) => {
      requestedUrl = new URL(url);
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
    });

    assert.equal(requestedUrl.hostname, "maps.googleapis.com");
    assert.equal(requestedUrl.searchParams.get("key"), "test-key");
    assert.deepEqual(result, { latitudine: 46.07, longitudine: 11.12 });
  } finally {
    if (originalKey === undefined) delete process.env.GOOGLE_MAPS_API_KEY;
    else process.env.GOOGLE_MAPS_API_KEY = originalKey;
  }
});

test("distinguishes no-match and unavailable-provider errors", async () => {
  process.env.GOOGLE_MAPS_API_KEY = "test-key";
  try {
    await assert.rejects(
      geocodificaIndirizzo({
        via: "Via Inesistente",
        civico: "1",
        comune: "Trento",
        cap: "38122",
      }, async () => ({
        ok: true,
        json: async () => ({ status: "ZERO_RESULTS", results: [] }),
      })),
      { code: "ADDRESS_NOT_FOUND" },
    );

    await assert.rejects(
      geocodificaIndirizzo({
        via: "Via Roma",
        civico: "10",
        comune: "Trento",
        cap: "38122",
      }, async () => { throw new Error("network down"); }),
      { code: "GEOCODING_UNAVAILABLE" },
    );
  } finally {
    delete process.env.GOOGLE_MAPS_API_KEY;
  }
});

test("requires the Google Maps key without exposing a fallback coordinate", async () => {
  const originalKey = process.env.GOOGLE_MAPS_API_KEY;
  delete process.env.GOOGLE_MAPS_API_KEY;
  try {
    await assert.rejects(
      geocodificaIndirizzo({
        via: "Via Roma",
        civico: "10",
        comune: "Trento",
        cap: "38122",
      }),
      { code: "GEOCODING_UNAVAILABLE" },
    );
  } finally {
    if (originalKey !== undefined) process.env.GOOGLE_MAPS_API_KEY = originalKey;
  }
});

test("rejects partial matches and coordinates outside the province", async () => {
  process.env.GOOGLE_MAPS_API_KEY = "test-key";
  await assert.rejects(
    geocodificaIndirizzo({
      via: "Via Roma",
      civico: "10",
      comune: "Trento",
      cap: "38122",
    }, async () => ({
      ok: true,
      json: async () => ({
        status: "OK",
        results: [{
          partial_match: true,
          geometry: { location: { lat: 46.07, lng: 11.12 } },
        }],
      }),
    })),
    { code: "ADDRESS_AMBIGUOUS" },
  );
  await assert.rejects(
    verificaCoordinateProvincia(45.46, 9.19, async () => ({
      ok: true,
      json: async () => ({
        status: "OK",
        results: [{
          address_components: [{
            short_name: "MI",
            types: ["administrative_area_level_2"],
          }],
        }],
      }),
    })),
    { code: "ADDRESS_OUTSIDE_PROVINCE" },
  );
});
