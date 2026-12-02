import { randomBytes, scrypt as scryptCallback, timingSafeEqual } from "node:crypto";
import { promisify } from "node:util";

const scrypt = promisify(scryptCallback);

export async function hashPassword(password) {
  const salt = randomBytes(16);
  const derivedKey = await scrypt(password, salt, 64);

  // Store the algorithm with the salt and key so the format can be verified later.
  return `scrypt$${salt.toString("base64url")}$${derivedKey.toString("base64url")}`;
}

export async function verifyPassword(password, storedHash) {
  if (typeof password !== "string" || typeof storedHash !== "string") {
    return false;
  }

  const [algorithm, saltEncoded, keyEncoded] = storedHash.split("$");

  if (algorithm !== "scrypt" || !saltEncoded || !keyEncoded) {
    return false;
  }

  const salt = Buffer.from(saltEncoded, "base64url");
  const expectedKey = Buffer.from(keyEncoded, "base64url");
  if (salt.length !== 16 || expectedKey.length !== 64) {
    return false;
  }

  const actualKey = await scrypt(password, salt, expectedKey.length);

  return actualKey.length === expectedKey.length &&
    timingSafeEqual(actualKey, expectedKey);
}
