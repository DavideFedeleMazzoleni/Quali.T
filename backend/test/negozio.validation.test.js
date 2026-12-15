import { expect, test } from "@jest/globals";
import {
  validateAggiornamento,
  validateRegistrazione,
} from "../src/negozi/negozio.validation.js";

const posizioneValida = {
  via: "Via Roma",
  civico: "10",
  comune: "Trento",
  cap: "38122",
  orari: [
    { g_set: "lun", ora_aper: "08:00", ora_chius: "18:00" },
  ],
};

const registrazioneValida = {
  nome: "Negozio locale",
  email: "negozio@example.it",
  password: "negozio-pass-123",
  tipo: "permanente",
  posizioni: [posizioneValida],
};

test("validates a shop registration matching the schema", () => {
  expect(validateRegistrazione(registrazioneValida)).toBeNull();
});

test("rejects a position without a separate civico or comune", () => {
  const { civico: _civico, ...senzaCivico } = posizioneValida;
  expect(validateRegistrazione({
    ...registrazioneValida,
    posizioni: [senzaCivico],
  })).toMatch(/civico/);

  const { comune: _comune, ...senzaComune } = posizioneValida;
  expect(validateRegistrazione({
    ...registrazioneValida,
    posizioni: [senzaComune],
  })).toMatch(/comune/);
});

test("registration uses the password API field, not the pw column", () => {
  const { password: _password, ...senzaPassword } = registrazioneValida;
  expect(validateRegistrazione({
    ...senzaPassword,
    pw: "negozio-pass-123",
  })).toMatch(/password/);

  expect(validateRegistrazione({
    ...registrazioneValida,
    password: "corta",
  })).toMatch(/password/);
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
    ...registrazioneValida,
    posizioni: [invalid],
  })).toMatch(/Orario non valido/);
});

test("rejects equal times when time values use different formats", () => {
  expect(validateRegistrazione({
    ...registrazioneValida,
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

  expect(validateAggiornamento({
    nome: "Negozio locale",
    password: "nuova-password-lunga",
    tipo: "permanente",
    posizioni: [posizioneValida],
  })).toMatch(/non sono modificabili/);
});
