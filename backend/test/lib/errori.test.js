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

  // US-01 / T-02 (spec §4.5): gli 8 codici nuovi stabili.
  test("5. [AC-US01-03] codici US-01 presenti con status attesi", () => {
    expect(CODICI.CREDENZIALI_NON_VALIDE.status).toBe(401);
    expect(CODICI.EMAIL_NON_CONFERMATA.status).toBe(403);
    expect(CODICI.ACCOUNT_SOSPESO.status).toBe(403);
    expect(CODICI.REGISTRAZIONE_NECESSARIA.status).toBe(403);
    expect(CODICI.NON_AUTENTICATO.status).toBe(401);
    expect(CODICI.RUOLO_NON_AUTORIZZATO.status).toBe(403);
    expect(CODICI.EMAIL_NON_MODIFICABILE.status).toBe(400);
    expect(CODICI.CAMPO_NON_VALIDO.status).toBe(400);
    // Nessun 429 introdotto dai codici US-01.
    for (const c of ["CREDENZIALI_NON_VALIDE", "EMAIL_NON_CONFERMATA", "ACCOUNT_SOSPESO",
      "REGISTRAZIONE_NECESSARIA", "NON_AUTENTICATO", "RUOLO_NON_AUTORIZZATO",
      "EMAIL_NON_MODIFICABILE", "CAMPO_NON_VALIDO"]) {
      expect(CODICI[c].status).not.toBe(429);
    }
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
