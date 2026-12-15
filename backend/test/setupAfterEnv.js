// US-02 / T-03: reset del DB di test prima di ogni caso (setupFilesAfterEnv).
import { pool, resetDatabase } from "./helpers/db.js";

beforeEach(async () => {
  await resetDatabase();
});

// Il pool resta aperto tra i file di test: senza chiusura Jest non termina.
afterAll(async () => {
  await pool.end();
});
