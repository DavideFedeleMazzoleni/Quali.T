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

// US-01 / spec §6: il token di reset dura 1 ora (a differenza della verifica).
export function scadenzaTokenReset(ora = new Date()) {
  return new Date(ora.getTime() + 60 * 60 * 1000);
}

// US-01 / spec §5.5/§8: link reset per ruolo. Il cittadino usa il deep link
// mobile (invariato); negozio/operatore un percorso web. Il router Vue usa
// hash history (createWebHashHistory), quindi i link web hanno il prefisso
// "#/" (US-01 / T-14, AC-US01-07). Il token viene poi sempre POSTato nel
// body e mai loggato.
export function linkResetPassword(token, ruolo) {
  const t = encodeURIComponent(token);
  if (ruolo === "cittadino") return `qualit://reimposta-password?token=${t}`;
  if (ruolo === "operatore") return `#/operatori/reset-password?token=${t}`;
  return `#/business/reset-password?token=${t}`; // negoziante / negozio
}
