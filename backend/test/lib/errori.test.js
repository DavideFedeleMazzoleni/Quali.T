// US-02 / T-02: formato errori { error, codice } (CH-ACC-11).
import { CODICI, errore, inviaErrore } from "../../src/lib/errori.js";

function resFinta() {
  return {
    statusCode: null,
    body: null,
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(body) {
      this.body = body;
      return this;
    },
  };
}

describe("T-02 modulo errori", () => {
  test("1. inviaErrore con codice noto -> status e corpo { error, codice }", () => {
    const res = resFinta();
    inviaErrore(res, "EMAIL_GIA_REGISTRATA");
    expect(res.statusCode).toBe(409);
    expect(res.body.codice).toBe("EMAIL_GIA_REGISTRATA");
    expect(res.body.error).toBe("email gia registrata");
  });

  test("2. codice sconosciuto -> 500 ERRORE_INTERNO, nessun dettaglio interno", () => {
    const res = resFinta();
    inviaErrore(res, "CODICE_INESISTENTE");
    expect(res.statusCode).toBe(500);
    expect(res.body.codice).toBe("ERRORE_INTERNO");
    expect(JSON.stringify(res.body)).not.toMatch(/CODICE_INESISTENTE|stack|SqlError/);
  });

  test("3. extra non sovrascrive codice (ma puo' personalizzare error)", () => {
    const corpo = errore("CAMPO_OBBLIGATORIO", {
      codice: "HACK",
      error: "nome obbligatorio",
    });
    expect(corpo.codice).toBe("CAMPO_OBBLIGATORIO");
    expect(corpo.error).toBe("nome obbligatorio");
  });

  test("4. ogni codice ha messaggio non vuoto e senza segreti", () => {
    for (const [codice, info] of Object.entries(CODICI)) {
      expect(info.status).toBeGreaterThanOrEqual(400);
      expect(typeof info.messaggio).toBe("string");
      expect(info.messaggio.trim().length).toBeGreaterThan(0);
      expect(info.messaggio).not.toMatch(/scrypt\$|eyJ[A-Za-z0-9]|password123/i);
      expect(codice).toMatch(/^[A-Z0-9_]+$/);
    }
  });
});
