// US-02 / T-03: app Express per Supertest, importata dopo il caricamento di
// .env.test e SENZA listen(): nessun test apre porte.
import { existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import dotenv from "dotenv";

const qui = dirname(fileURLToPath(import.meta.url));
const fileEnvTest = join(qui, "../../.env.test");
if (existsSync(fileEnvTest)) {
  dotenv.config({ path: fileEnvTest, quiet: true });
}
if (process.env.DB_NAME_TEST) {
  process.env.DB_NAME = process.env.DB_NAME_TEST;
}

const { default: app } = await import("../../src/app.js");

export default app;
