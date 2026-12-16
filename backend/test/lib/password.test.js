// US-02 / T-06: hashing scrypt e policy password ASVS 5.0 L2 (CH-ACC-07).
import { hashPassword, validaPassword, verifyPassword } from "../../src/lib/password.js";

describe("T-06 password: hash", () => {
  test("1. hash di Password123! -> formato scrypt$16384$8$1$salt$hash (D2)", async () => {
    const hash = await hashPassword("Password123!");
    expect(hash).toMatch(/^scrypt\$16384\$8\$1\$[A-Za-z0-9+/=]+\$[A-Za-z0-9+/=]+$/);
  });

  test("2. due hash della stessa password differiscono (salt) e verificano entrambi", async () => {
    const a = await hashPassword("Segreta!Trento42");
    const b = await hashPassword("Segreta!Trento42");
    expect(a).not.toBe(b);
    await expect(verifyPassword("Segreta!Trento42", a)).resolves.toBe(true);
    await expect(verifyPassword("Segreta!Trento42", b)).resolves.toBe(true);
  });

  test("3. verifyPassword con password errata -> false", async () => {
    const hash = await hashPassword("Segreta!Trento42");
    await expect(verifyPassword("sbagliata", hash)).resolves.toBe(false);
  });

  test("4. verifyPassword con hash malformati -> false, nessuna eccezione", async () => {
    await expect(verifyPassword("x", "")).resolves.toBe(false);
    await expect(verifyPassword("x", "bcrypt$10$abcdef")).resolves.toBe(false);
    const hash = await hashPassword("Segreta!Trento42");
    await expect(verifyPassword("Segreta!Trento42", hash.slice(0, -8))).resolves.toBe(false);
    await expect(verifyPassword("x", null)).resolves.toBe(false);
    await expect(verifyPassword("x", undefined)).resolves.toBe(false);
  });

  // D14 (riscrittura secca): il formato legacy senza parametri codificati
  // (vecchio src/auth/password.js, fixture calcolata con il suo algoritmo)
  // non verifica piu: nessun fallback di compatibilita.
  test("4b. hash legacy scrypt$salt$key (pre-D14) -> false", async () => {
    const legacy = "scrypt$MDEyMzQ1Njc4OWFiY2RlZg$a5AeUPbTuoQYYiklOsyEjdeZkFLrbIIRNdbOhSRsr2eS6Rrs05fUpcDxQBvqX-_t2bCI_BAOV-tXxCR08JxM_g";
    await expect(verifyPassword("Segreta!Trento42", legacy)).resolves.toBe(false);
  });
});

describe("T-06 password: policy", () => {
  const contesto = { email: "mario.rossi@email.it", nome: "Mario", cognome: "Rossi" };

  test("5. 7 caratteri -> PASSWORD_NON_VALIDA; 129 -> idem; 8 qualsiasi -> valida; spazi non trimmate", () => {
    expect(validaPassword("corta12", contesto)?.codice).toBe("PASSWORD_NON_VALIDA");
    expect(validaPassword("a".repeat(129), contesto)?.codice).toBe("PASSWORD_NON_VALIDA");
    expect(validaPassword("abcdefgh", contesto)).toBeNull();
    expect(validaPassword(" password ", contesto)).toBeNull();
  });

  test("6. password123 (comune, case-insensitive) -> PASSWORD_COMUNE", () => {
    expect(validaPassword("Password123", contesto)?.codice).toBe("PASSWORD_COMUNE");
    expect(validaPassword("password123", contesto)?.codice).toBe("PASSWORD_COMUNE");
  });

  test("7. password uguale a email o nome+cognome -> PASSWORD_NON_VALIDA", () => {
    expect(validaPassword("mario.rossi@email.it", contesto)?.codice).toBe("PASSWORD_NON_VALIDA");
    expect(validaPassword("MarioRossi", contesto)?.codice).toBe("PASSWORD_NON_VALIDA");
    expect(validaPassword("mario rossi", contesto)?.codice).toBe("PASSWORD_NON_VALIDA");
  });

  test("8. password di 64 e 128 caratteri Unicode -> valida", () => {
    expect(validaPassword("à".repeat(64), contesto)).toBeNull();
    expect(validaPassword("é".repeat(128), contesto)).toBeNull();
  });
});
