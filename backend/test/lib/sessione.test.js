// US-01 / T-02: helper di sessione JWT con claim tv (spec §2.3).
import jwt from "jsonwebtoken";
import { creaSessione, firmaTokenSessione } from "../../src/lib/sessione.js";

beforeAll(() => {
  process.env.JWT_SECRET = "test-secret-sessione-us01";
});
afterAll(() => {
  delete process.env.JWT_SECRET;
});

describe("T-02 lib/sessione", () => {
  test("1. [AC-US01-01] firmaTokenSessione: claim sub/role/tv e scadenza 1h", () => {
    const token = firmaTokenSessione({ id: 7, ruolo: "cittadino", tokenVersion: 3 });
    const claims = jwt.verify(token, process.env.JWT_SECRET, { algorithms: ["HS256"] });
    expect(claims.sub).toBe("7");
    expect(claims.role).toBe("cittadino");
    expect(claims.tv).toBe(3);
    expect(claims.exp - claims.iat).toBe(3600);
  });

  test("2. [AC-US01-01] creaSessione: shape {token, ruolo, email} senza segreti oltre il JWT", () => {
    const s = creaSessione({ id: 1, ruolo: "operatore", email: "operatore@qualit.local", tokenVersion: 0 });
    expect(s.ruolo).toBe("operatore");
    expect(s.email).toBe("operatore@qualit.local");
    expect(typeof s.token).toBe("string");
    expect(Object.keys(s).sort()).toEqual(["email", "ruolo", "token"]);
    const claims = jwt.verify(s.token, process.env.JWT_SECRET);
    expect(claims.role).toBe("operatore");
  });

  test("3. [AC-US01-02] JWT_SECRET assente -> eccezione (mai bypass, spec §2.2 p.6)", () => {
    const salvato = process.env.JWT_SECRET;
    delete process.env.JWT_SECRET;
    try {
      expect(() => firmaTokenSessione({ id: 1, ruolo: "cittadino", tokenVersion: 0 })).toThrow();
    } finally {
      process.env.JWT_SECRET = salvato;
    }
  });
});
