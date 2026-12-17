// US-02 / RF4 / UC-04: risposte di errore { "error": "...", "codice": "..." }.
// Il codice e' stabile e indipendente dalla lingua (CH-ACC-11): il client
// traduce in base a `codice`, i test asseriscono status + codice.

// US-02 / T-02: mappa codice -> { status, messaggio }.
export const CODICI = Object.freeze({
  CAMPO_OBBLIGATORIO: { status: 400, messaggio: "campo obbligatorio mancante" },
  EMAIL_NON_VALIDA: { status: 400, messaggio: "email valida obbligatoria" },
  NOME_NON_VALIDO: { status: 400, messaggio: "nome non valido" },
  COGNOME_NON_VALIDO: { status: 400, messaggio: "cognome non valido" },
  PASSWORD_NON_VALIDA: { status: 400, messaggio: "password non conforme alla policy" },
  PASSWORD_COMUNE: { status: 400, messaggio: "password troppo comune" },
  TOKEN_OBBLIGATORIO: { status: 400, messaggio: "token obbligatorio" },
  ID_TOKEN_OBBLIGATORIO: { status: 400, messaggio: "id_token obbligatorio" },
  RICHIESTA_NON_VALIDA: { status: 400, messaggio: "richiesta non valida" },
  IDENTITA_GOOGLE_NON_VALIDA: { status: 401, messaggio: "identita Google non valida" },
  EMAIL_GOOGLE_NON_VERIFICATA: { status: 401, messaggio: "email Google non verificata" },
  DATI_GOOGLE_INSUFFICIENTI: { status: 401, messaggio: "dati anagrafici Google insufficienti" },
  EMAIL_GIA_REGISTRATA: { status: 409, messaggio: "email gia registrata" },
  ACCOUNT_GIA_ESISTENTE: { status: 409, messaggio: "account gia esistente" },
  NON_TROVATO: { status: 404, messaggio: "non trovato" },
  LINK_NON_VALIDO: { status: 410, messaggio: "link di verifica non valido o scaduto" },
  TROPPE_RICHIESTE: { status: 429, messaggio: "troppe richieste, riprova piu tardi" },
  RICHIESTA_TROPPO_GRANDE: { status: 413, messaggio: "richiesta troppo grande" },
  // US-06: readiness fallita (database non raggiungibile).
  SERVIZIO_NON_DISPONIBILE: { status: 503, messaggio: "Database non disponibile." },
  ERRORE_INTERNO: { status: 500, messaggio: "Errore interno del server" },
  SERVIZIO_EMAIL_NON_DISPONIBILE: { status: 503, messaggio: "servizio email non disponibile" },
  SERVIZIO_GOOGLE_NON_DISPONIBILE: { status: 503, messaggio: "servizio Google non disponibile" },
  // US-01 / spec §4.5: codici stabili di accesso/autenticazione.
  CREDENZIALI_NON_VALIDE: { status: 401, messaggio: "credenziali non valide" },
  EMAIL_NON_CONFERMATA: { status: 403, messaggio: "email da confermare" },
  ACCOUNT_SOSPESO: { status: 403, messaggio: "account sospeso" },
  REGISTRAZIONE_NECESSARIA: { status: 403, messaggio: "registrazione necessaria, crea prima il tuo account" },
  NON_AUTENTICATO: { status: 401, messaggio: "autenticazione richiesta" },
  RUOLO_NON_AUTORIZZATO: { status: 403, messaggio: "ruolo non autorizzato" },
  EMAIL_NON_MODIFICABILE: { status: 400, messaggio: "email non modificabile" },
  CAMPO_NON_VALIDO: { status: 400, messaggio: "campo non valido" },
});

// Corpo di errore per un codice noto; i codici ignoti ricadono su ERRORE_INTERNO.
// `extra` puo' personalizzare `error` (es. "nome obbligatorio") ma mai `codice`.
export function errore(codice, extra = {}) {
  const info = CODICI[codice] ?? CODICI.ERRORE_INTERNO;
  const { codice: _ignorato, ...resto } = extra ?? {};
  return {
    error: info.messaggio,
    ...resto,
    codice: CODICI[codice] ? codice : "ERRORE_INTERNO",
  };
}

// Scrive la risposta di errore con status coerente col codice.
export function inviaErrore(res, codice, extra = {}) {
  const info = CODICI[codice] ?? CODICI.ERRORE_INTERNO;
  return res.status(info.status).json(errore(codice, extra));
}
