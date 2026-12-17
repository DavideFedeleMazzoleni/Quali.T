// US-02 / RF4 / UC-04: verifica degli id_token Google (Q6, spec §6.4).
// Errori tipizzati: { tipo: "invalido" | "non_disponibile", codice? }.
// La verifica firma/issuer/audience/scadenza e' della libreria; qui aggiungiamo
// i controlli espliciti su iss/aud/exp/iat/email_verified e sui dati anagrafici.
import { OAuth2Client } from "google-auth-library";

const ISSUER_AMMESSI = new Set([
  "accounts.google.com",
  "https://accounts.google.com",
]);

function erroreTipizzato(tipo, codice, messaggio) {
  const err = new Error(messaggio);
  err.tipo = tipo;
  if (codice) err.codice = codice;
  return err;
}

// GOOGLE_CLIENT_IDS: elenco separato da virgole, fail-fast se assente/vuoto.
export function clientIds(env = process.env) {
  const elenco = String(env.GOOGLE_CLIENT_IDS ?? "")
    .split(",")
    .map((s) => s.trim())
    .filter((s) => s !== "");
  if (elenco.length === 0) {
    throw erroreTipizzato(
      "non_disponibile",
      "SERVIZIO_GOOGLE_NON_DISPONIBILE",
      "GOOGLE_CLIENT_IDS non configurato",
    );
  }
  return elenco;
}

function eErroreDiRete(err) {
  const firma = `${err?.code ?? ""} ${err?.message ?? ""}`;
  return /ENOTFOUND|EAI_AGAIN|ECONNRESET|ECONNREFUSED|ETIMEDOUT|ERR_JWKS|getaddrinfo|network|fetch failed|certificate/i.test(
    firma,
  );
}

// Restituisce { sub, email, givenName, familyName } oppure lancia un errore tipizzato.
// `oauthClient` e' iniettabile solo per i test (JWKS locali, D7).
// US-01 (§4.3): al login Google l'anagrafica non serve (richiediAnagrafica=false).
export async function verificaIdToken(idToken, { clientIds: audience, oauthClient, richiediAnagrafica = true } = {}) {
  if (!Array.isArray(audience) || audience.length === 0) {
    throw erroreTipizzato(
      "non_disponibile",
      "SERVIZIO_GOOGLE_NON_DISPONIBILE",
      "GOOGLE_CLIENT_IDS non configurato",
    );
  }
  const client = oauthClient ?? new OAuth2Client();

  let payload;
  try {
    const ticket = await client.verifyIdToken({ idToken, audience });
    payload = ticket.getPayload();
  } catch (err) {
    if (eErroreDiRete(err)) {
      throw erroreTipizzato(
        "non_disponibile",
        "SERVIZIO_GOOGLE_NON_DISPONIBILE",
        "servizio Google non disponibile",
      );
    }
    throw erroreTipizzato(
      "invalido",
      "IDENTITA_GOOGLE_NON_VALIDA",
      "identita Google non valida",
    );
  }

  const invalido = (codice = "IDENTITA_GOOGLE_NON_VALIDA") =>
    erroreTipizzato("invalido", codice, "identita Google non valida");

  if (!payload || !ISSUER_AMMESSI.has(payload.iss)) throw invalido();

  const audDelToken = Array.isArray(payload.aud) ? payload.aud : [payload.aud];
  if (!audDelToken.some((a) => audience.includes(a))) throw invalido();

  const oraMs = Date.now();
  if (typeof payload.exp !== "number" || payload.exp * 1000 <= oraMs) throw invalido();
  if (typeof payload.iat === "number" && payload.iat * 1000 > oraMs + 5 * 60 * 1000) {
    throw invalido();
  }

  if (payload.email_verified !== true && payload.email_verified !== "true") {
    throw erroreTipizzato(
      "invalido",
      "EMAIL_GOOGLE_NON_VERIFICATA",
      "email Google non verificata",
    );
  }
  if (typeof payload.email !== "string" || payload.email.trim() === "") throw invalido();
  if (typeof payload.sub !== "string" || payload.sub === "") throw invalido();

  const givenName = typeof payload.given_name === "string" ? payload.given_name.trim() : "";
  const familyName =
    typeof payload.family_name === "string" ? payload.family_name.trim() : "";
  if (richiediAnagrafica && (givenName === "" || familyName === "")) {
    throw erroreTipizzato(
      "invalido",
      "DATI_GOOGLE_INSUFFICIENTI",
      "dati anagrafici Google insufficienti",
    );
  }

  return {
    sub: payload.sub,
    email: payload.email,
    givenName,
    familyName,
  };
}
