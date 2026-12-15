import { expect, test } from "@jest/globals";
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
  expect(validateRegistrazione({
    nome: "Negozio locale",
    email: "negozio@example.it",
    pw: "password",
    tipo: "permanente",
    posizioni: [posizioneValida],
  })).toBeNull();
});

test("rejects duplicate weekdays and invalid opening intervals", () => {
  const invalid = {
    ...posizioneValida,
    orari: [
      { g_set: "lun", ora_aper: "18:00", ora_chius: "08:00" },
      { g_set: "lun", ora_aper: "09:00", ora_chius: "17:00" },
    ],
  };

  expect(validateRegistrazione({
    nome: "Negozio locale",
    email: "negozio@example.it",
    pw: "password",
    tipo: "permanente",
    posizioni: [invalid],
  })).toMatch(/Orario non valido/);
});

test("rejects equal times when time values use different formats", () => {
  expect(validateRegistrazione({
    nome: "Negozio locale",
    email: "negozio@example.it",
    pw: "password",
    tipo: "permanente",
    posizioni: [{
      ...posizioneValida,
      orari: [{ g_set: "lun", ora_aper: "08:00", ora_chius: "08:00:00" }],
    }],
  })).toMatch(/Orario non valido/);
});

test("profile updates do not allow credential fields", () => {
  expect(validateAggiornamento({
    nome: "Negozio locale",
    email: "altro@example.it",
    tipo: "permanente",
    posizioni: [posizioneValida],
  })).toMatch(/non sono modificabili/);
});
