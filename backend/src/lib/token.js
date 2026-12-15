// US-02 / RF4 / UC-04: token di verifica email (spec §6.3).
// In chiaro esiste solo nel corpo email (outbox di sviluppo); nel DB solo hash SHA-256.
import { createHash, randomBytes } from "node:crypto";

export function hashToken(chiaro) {
  return createHash("sha256").update(chiaro).digest("hex");
}

export function generaToken() {
  const chiaro = randomBytes(32).toString("base64url");
  return { chiaro, hash: hashToken(chiaro) };
}

export function scadenzaToken(ora = new Date()) {
  return new Date(ora.getTime() + 24 * 60 * 60 * 1000);
}

// Deep link per l'app mobile (CH-ACC-10): il token non va mai nei log.
export function linkVerifica(token) {
  return `qualit://verifica-email?token=${encodeURIComponent(token)}`;
}
