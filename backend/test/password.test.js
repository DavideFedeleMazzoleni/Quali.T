import test from "node:test";
import assert from "node:assert/strict";
import { hashPassword, verifyPassword } from "../src/auth/password.js";

test("hashed passwords can be verified without storing the original", async () => {
  const hash = await hashPassword("negozio-password");

  assert.notEqual(hash, "negozio-password");
  assert.equal(await verifyPassword("negozio-password", hash), true);
  assert.equal(await verifyPassword("password-sbagliata", hash), false);
  assert.equal(await verifyPassword("password", "hash-non-valido"), false);
});
