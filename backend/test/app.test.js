// US-02 / T-02: error handler JSON dell'app (JSON malformato, 404).
import request from "supertest";
import app from "./helpers/app.js";

describe("T-02 error handler app", () => {
  test("5. POST /utenti con body JSON rotto -> 400 RICHIESTA_NON_VALIDA in JSON", async () => {
    const res = await request(app)
      .post("/utenti")
      .set("Content-Type", "application/json")
      .send("{");
    expect(res.status).toBe(400);
    expect(res.headers["content-type"]).toMatch(/application\/json/);
    expect(res.body.codice).toBe("RICHIESTA_NON_VALIDA");
    expect(typeof res.body.error).toBe("string");
  });

  test("6. rotta inesistente -> 404 JSON NON_TROVATO", async () => {
    const res = await request(app).get("/rotta-inesistente");
    expect(res.status).toBe(404);
    expect(res.body.codice).toBe("NON_TROVATO");
  });
});
