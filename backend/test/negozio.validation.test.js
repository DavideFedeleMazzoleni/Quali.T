import test from "node:test";
import assert from "node:assert/strict";
import {
  validateAggiornamento,
  validateRegistrazione,
} from "../src/negozi/negozio.validation.js";

const posizioneValida = {
  via: "Via Roma",
  cap: "38122",
  orari: [
    { g_set: "lun", ora_aper: "08:00", ora_chius: "18:00" },
  ],
};

test("validates a shop registration matching the schema", () => {
  assert.equal(
    validateRegistrazione({
      nome: "Negozio locale",
      email: "negozio@example.it",
      pw: "password",
      tipo: "permanente",
      posizioni: [posizioneValida],
    }),
    null,
  );
});

test("rejects duplicate weekdays and invalid opening intervals", () => {
  const invalid = {
    ...posizioneValida,
    orari: [
      { g_set: "lun", ora_aper: "18:00", ora_chius: "08:00" },
      { g_set: "lun", ora_aper: "09:00", ora_chius: "17:00" },
    ],
  };

  assert.match(validateRegistrazione({
    nome: "Negozio locale",
    email: "negozio@example.it",
    pw: "password",
    tipo: "permanente",
    posizioni: [invalid],
  }), /Orario non valido/);
});

test("rejects equal times when time values use different formats", () => {
  assert.match(validateRegistrazione({
    nome: "Negozio locale",
    email: "negozio@example.it",
    pw: "password",
    tipo: "permanente",
    posizioni: [{
      ...posizioneValida,
      orari: [{ g_set: "lun", ora_aper: "08:00", ora_chius: "08:00:00" }],
    }],
  }), /Orario non valido/);
});

test("profile updates do not allow credential fields", () => {
  assert.match(validateAggiornamento({
    nome: "Negozio locale",
    email: "altro@example.it",
    tipo: "permanente",
    posizioni: [posizioneValida],
  }), /non sono modificabili/);
});
