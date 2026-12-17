// US-02 / T-06: token di verifica email (spec §6.3).
import {
  generaToken,
  hashToken,
  linkResetPassword,
  linkVerifica,
  scadenzaToken,
  scadenzaTokenReset,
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

  // US-01 / T-02 (spec §6): scadenza reset 1 h e link per ruolo.
  test("13. [AC-US01-07] scadenzaTokenReset(base) = base + 1h esatta", () => {
    const base = new Date("2026-12-17T10:00:00Z");
    expect(scadenzaTokenReset(base).toISOString()).toBe("2026-12-17T11:00:00.000Z");
  });

  // US-01 / T-14: il router Vue usa hash history (createWebHashHistory in
  // frontend/src/router/index.js), quindi i link web devono avere il "#/".
  test("14. [AC-US01-07] linkResetPassword: deep link cittadino, link web hash per negozio/operatore", () => {
    expect(linkResetPassword("tok", "cittadino")).toBe("qualit://reimposta-password?token=tok");
    expect(linkResetPassword("tok", "negoziante")).toBe("#/business/reset-password?token=tok");
    expect(linkResetPassword("tok", "negozio")).toBe("#/business/reset-password?token=tok");
    expect(linkResetPassword("tok", "operatore")).toBe("#/operatori/reset-password?token=tok");
    expect(linkResetPassword("a+b", "cittadino")).toBe("qualit://reimposta-password?token=a%2Bb");
    expect(linkResetPassword("a+b", "negoziante")).toBe("#/business/reset-password?token=a%2Bb");
    expect(linkResetPassword("a+b", "operatore")).toBe("#/operatori/reset-password?token=a%2Bb");
  });
});
