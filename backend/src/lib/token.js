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

// US-01 / spec §5.5/§8 + review F-02: link reset per ruolo. Il cittadino usa
// il deep link mobile (invariato); negozio/operatore un URL web assoluto
// cliccabile nelle email, costruito dalla base frontend FRONTEND_BASE_URL
// (default di sviluppo http://localhost:5173, porta di default di Vite:
// frontend/vite.config.js non configura server.port; vedi backend/.env.example).
// Il router Vue usa hash history (createWebHashHistory), quindi il percorso
// web va dopo "#/" (US-01 / T-14, AC-US01-07). Il token viene poi sempre
// POSTato nel body e mai loggato. `env` e' iniettabile nei test (come
// clientIds in lib/google.js); in produzione vale process.env.
// Unico punto di risoluzione della base: slash finali rimossi e solo basi
// http(s) assolute accettate, altrimenti il default di sviluppo.
export const BASE_FRONTEND_DEFAULT = "http://localhost:5173";

export function baseFrontendUrl(env = process.env) {
  const base = String(env?.FRONTEND_BASE_URL ?? "").trim().replace(/\/+$/, "");
  return /^https?:\/\//i.test(base) ? base : BASE_FRONTEND_DEFAULT;
}

export function linkResetPassword(token, ruolo, env = process.env) {
  const t = encodeURIComponent(token);
  if (ruolo === "cittadino") return `qualit://reimposta-password?token=${t}`;
  const base = baseFrontendUrl(env);
  if (ruolo === "operatore") return `${base}/#/operatori/reset-password?token=${t}`;
  return `${base}/#/business/reset-password?token=${t}`; // negoziante / negozio
}
