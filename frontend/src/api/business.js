// Base URL API: in sviluppo il default e relativo, cosi le chiamate
// passano dal proxy Vite (server.proxy in vite.config.js) verso
// localhost:3000 senza problemi CORS. Per ambienti in cui il backend non
// e dietro lo stesso origin impostare VITE_API_BASE_URL assoluta.
const API_BASE_URL = (import.meta.env.VITE_API_BASE_URL ?? "")
  .replace(/\/+$/, "");

export class BusinessApiError extends Error {
  constructor(message, { codice, status, errori } = {}) {
    super(message);
    this.name = "BusinessApiError";
    this.codice = codice;
    this.status = status;
    this.errori = errori;
  }
}

export async function businessRequest(path, { body, ...options } = {}) {
  const headers = new Headers(options.headers ?? {});
  const token = localStorage.getItem("qualit-token");
  if (token) headers.set("Authorization", `Bearer ${token}`);

  let requestBody = body;
  if (body !== undefined && !(body instanceof FormData)) {
    headers.set("Content-Type", "application/json");
    requestBody = JSON.stringify(body);
  }

  const response = await fetch(`${API_BASE_URL}${path}`, {
    ...options,
    headers,
    body: requestBody,
  });
  if (response.status === 204) return null;

  const result = await response.json().catch(() => ({}));
  if (!response.ok) {
    throw new BusinessApiError(result.error ?? "Richiesta non riuscita.", {
      codice: result.codice,
      status: response.status,
      errori: result.errori,
    });
  }
  return result;
}

export async function accediNegoziante(email, password) {
  return businessRequest("/negozi/login", {
    method: "POST",
    body: { email, password },
  });
}

// US-01 / T-12: login operatore da superficie separata (POST /operatori/login).
// Nessun accesso dimostrativo locale: stesso pattern D15 del negoziante.
export async function accediOperatore(email, password) {
  return businessRequest("/operatori/login", {
    method: "POST",
    body: { email, password },
  });
}

// US-01 / T-12: salva la SessioneResponse corrente (token/ruolo/email).
export function salvaSessione(esito) {
  if (esito?.token) localStorage.setItem("qualit-token", esito.token);
  if (esito?.ruolo) localStorage.setItem("qualit-role", esito.ruolo);
  if (esito?.email) localStorage.setItem("qualit-email", esito.email);
}

// US-01 / T-12: cambio password autenticato con nuova sessione (200, non 204).
// Il token salvato e' sostituito immediatamente con quello restituito (S13).
export async function cambiaPassword(passwordAttuale, nuovaPassword, { operatore = false } = {}) {
  const esito = await businessRequest(
    operatore ? "/operatori/me/password" : "/negozi/me/password",
    {
      method: "POST",
      body: { currentPassword: passwordAttuale, newPassword: nuovaPassword },
    },
  );
  salvaSessione(esito);
  return esito;
}

// US-01 / T-12: reset password web. Richiesta: 202 uniforme per ogni ruolo.
// Conferma: il token del link viaggia solo nel body, mai loggato (S24).
export async function richiediResetPassword(email, { operatore = false } = {}) {
  return businessRequest(operatore ? "/operatori/password-reset" : "/negozi/password-reset", {
    method: "POST",
    body: { email },
  });
}

export async function confermaResetPassword(token, nuovaPassword, { operatore = false } = {}) {
  return businessRequest(
    operatore ? "/operatori/password-reset/conferma" : "/negozi/password-reset/conferma",
    {
      method: "POST",
      body: { token, newPassword: nuovaPassword },
    },
  );
}

export async function registraNegozio(dati) {
  return businessRequest("/negozi", {
    method: "POST",
    body: dati,
  });
}

export async function leggiProdotti() {
  return businessRequest("/prodotti");
}

export async function creaProdotto(prodotto) {
  return businessRequest("/prodotti", {
    method: "POST",
    body: prodotto,
  });
}

export async function aggiornaProdotto(id, modifiche) {
  return businessRequest(`/prodotti/${encodeURIComponent(id)}`, {
    method: "PATCH",
    body: modifiche,
  });
}

export async function eliminaProdotto(id) {
  return businessRequest(`/prodotti/${encodeURIComponent(id)}`, {
    method: "DELETE",
  });
}

export async function importaProdotti(file) {
  const body = new FormData();
  body.append("file", file);
  return businessRequest("/prodotti/importa", {
    method: "POST",
    body,
  });
}
