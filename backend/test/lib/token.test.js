// US-02 / T-06: token di verifica email (spec §6.3).
import {
  generaToken,
  hashToken,
  linkVerifica,
  scadenzaToken,
} from "../../src/lib/token.js";

describe("T-06 token", () => {
  test("9. generaToken produce 43 caratteri base64url e due chiamate differiscono", () => {
    const a = generaToken();
    const b = generaToken();
    expect(a.chiaro).toMatch(/^[A-Za-z0-9_-]{43}$/);
    expect(a.chiaro).not.toBe(b.chiaro);
    expect(a.hash).toBe(hashToken(a.chiaro));
  });

  test("10. hashToken e' 64 caratteri esadecimali minuscoli e stabile", () => {
    const h1 = hashToken("un-token");
    const h2 = hashToken("un-token");
    expect(h1).toMatch(/^[0-9a-f]{64}$/);
    expect(h1).toBe(h2);
    expect(hashToken("altro")).not.toBe(h1);
  });

  test("11. scadenzaToken(base) = base + 24h esatte", () => {
    const base = new Date("2026-12-15T10:00:00Z");
    expect(scadenzaToken(base).toISOString()).toBe("2026-12-16T10:00:00.000Z");
  });

  test("12. linkVerifica percent-encode il token nel deep link", () => {
    expect(linkVerifica("a+b/c")).toBe("qualit://verifica-email?token=a%2Bb%2Fc");
  });
});
