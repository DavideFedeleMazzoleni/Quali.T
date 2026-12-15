// US-02 / T-03: verifica dell'harness (setup, reset, validatore, app senza listen).
import request from "supertest";
import app from "./helpers/app.js";
import { pool, resetDatabase } from "./helpers/db.js";
import { validaConfigTest } from "./helpers/config-test.js";

describe("T-03 harness di test", () => {
  test("1. il DB qualit_test esiste dopo il setup ed e' raggiungibile", async () => {
    const righe = await pool.query("SELECT DATABASE() AS db, VERSION() AS versione");
    expect(righe[0].db).toBe("qualit_test");
    expect(String(righe[0].versione)).toMatch(/MariaDB|\d+\.\d+/);
  });

  test("2. resetDatabase() e' idempotente e tollera tabelle assenti", async () => {
    await resetDatabase();
    await resetDatabase();
    // Con lo schema corrente (pre T-04) esiste almeno `utente`; se presente e' vuota.
    const tabelle = await pool.query(
      "SELECT TABLE_NAME AS nome FROM information_schema.tables " +
        "WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'utente'",
    );
    if (tabelle.length > 0) {
      const conteggio = await pool.query("SELECT COUNT(*) AS n FROM utente");
      expect(Number(Array.isArray(conteggio) ? conteggio[0].n : conteggio.n)).toBe(0);
    }
  });

  test("3. senza DB_NAME_TEST il validatore esce con messaggio esplicito", () => {
    expect(() => validaConfigTest({ DB_HOST: "127.0.0.1", DB_USER: "qualit_test" })).toThrow(
      /DB_NAME_TEST/,
    );
    const cfg = validaConfigTest({
      DB_HOST: "127.0.0.1",
      DB_PORT: "3306",
      DB_USER: "qualit_test",
      DB_PASSWORD: "x",
      DB_NAME_TEST: "qualit_test",
    });
    expect(cfg.databaseTest).toBe("qualit_test");
    expect(cfg.port).toBe(3306);
  });

  test("4. supertest(app).get('/') risponde 200 senza aprire porte", async () => {
    const res = await request(app).get("/");
    expect(res.status).toBe(200);
    expect(res.body).toEqual({ status: "ok" });
  });
});
