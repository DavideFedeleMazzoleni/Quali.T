import { expect, test } from "@jest/globals";
import { hashPassword, verifyPassword } from "../src/auth/password.js";

test("hashed passwords can be verified without storing the original", async () => {
  const hash = await hashPassword("negozio-password");

  expect(hash).not.toBe("negozio-password");
  await expect(verifyPassword("negozio-password", hash)).resolves.toBe(true);
  await expect(verifyPassword("password-sbagliata", hash)).resolves.toBe(false);
  await expect(verifyPassword("password", "hash-non-valido")).resolves.toBe(false);
});
