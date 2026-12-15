import { fileURLToPath } from "node:url";
import { dirname, resolve } from "node:path";
import dotenv from "dotenv";

const backendDirectory = resolve(dirname(fileURLToPath(import.meta.url)), "../..");
dotenv.config({ path: resolve(backendDirectory, ".env.test") });
if (process.env.DB_NAME_TEST !== "qualit_test") {
  throw new Error("DB_NAME_TEST deve essere qualit_test per i test di integrazione.");
}
process.env.DB_NAME = process.env.DB_NAME_TEST;
process.env.JWT_SECRET ??= "qualit-test-secret-only-for-local-integration-tests";
