// US-02 / RF4 / UC-04: validazione e normalizzazione dei dati di registrazione.
// Ordine dei campi: nome, cognome, email, password; restituisce il PRIMO errore.
// I campi sconosciuti (es. conferma_password, pw) vengono ignorati (Q4/C-16).
import { validaPassword } from "./password.js";

const REGEX_EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const REGEX_ANAGRAFICA = /^[\p{L}]+(?:[\s'’-][\p{L}]+)*$/u;

export function normalizzaEmail(email) {
  return typeof email === "string" ? email.trim().toLowerCase() : "";
}

export function validaEmail(email) {
  const normalizzata = normalizzaEmail(email);
  return normalizzata.length <= 255 && REGEX_EMAIL.test(normalizzata);
}

export function validaAnagrafica(valore) {
  if (typeof valore !== "string") return false;
  const pulito = valore.trim();
  return pulito.length >= 1 && pulito.length <= 100 && REGEX_ANAGRAFICA.test(pulito);
}

function erroreCampo(campo, codice, messaggio) {
  return { errore: { campo, codice, messaggio } };
}

// { valori } normalizzati (password intatta) oppure { errore } sul primo campo errato.
export function validaRegistrazione(body) {
  const dati = body && typeof body === "object" ? body : {};

  if (typeof dati.nome !== "string") {
    return erroreCampo("nome", "CAMPO_OBBLIGATORIO", "nome obbligatorio");
  }
  if (!validaAnagrafica(dati.nome)) {
    return erroreCampo("nome", "NOME_NON_VALIDO", "nome non valido");
  }

  if (typeof dati.cognome !== "string") {
    return erroreCampo("cognome", "CAMPO_OBBLIGATORIO", "cognome obbligatorio");
  }
  if (!validaAnagrafica(dati.cognome)) {
    return erroreCampo("cognome", "COGNOME_NON_VALIDO", "cognome non valido");
  }

  if (typeof dati.email !== "string") {
    return erroreCampo("email", "CAMPO_OBBLIGATORIO", "email obbligatoria");
  }
  const email = normalizzaEmail(dati.email);
  if (!validaEmail(email)) {
    return erroreCampo("email", "EMAIL_NON_VALIDA", "email valida obbligatoria");
  }

  if (typeof dati.password !== "string" || dati.password === "") {
    return erroreCampo("password", "CAMPO_OBBLIGATORIO", "password obbligatoria");
  }
  const errorePassword = validaPassword(dati.password, {
    email,
    nome: dati.nome.trim(),
    cognome: dati.cognome.trim(),
  });
  if (errorePassword) {
    return erroreCampo("password", errorePassword.codice, errorePassword.messaggio);
  }

  return {
    valori: {
      nome: dati.nome.trim(),
      cognome: dati.cognome.trim(),
      email,
      password: dati.password,
    },
  };
}

// US-01 / spec §7.6 (MU-Fig.4): validazione PATCH /utenti/me, atomica lato
// handler (qualsiasi errore => nessuna scrittura). Campi noti aggiornabili
// in `CAMPI_PROFILO`; gli sconosciuti/esclusi sono ignorati dal chiamante
// (qui semplicemente non letti), `email` e' gestita prima (EMAIL_NON_MODIFICABILE).
export const CAMPI_PROFILO = [
  "nome", "cognome", "telefono", "indirizzo", "foto",
  "notifiche_offerte", "notifiche_email", "notifiche_sms",
];

const REGEX_TELEFONO = /^\+?[0-9][0-9 .()\-]*$/;

function fotoValida(valore) {
  if (valore.length > 255 || /[\s\u0000-\u001f\u007f]/.test(valore) || valore.includes("..")) {
    return false;
  }
  if (/^https?:\/\//i.test(valore)) {
    try {
      const url = new URL(valore);
      return url.protocol === "http:" || url.protocol === "https:";
    } catch {
      return false;
    }
  }
  // Percorso relativo: nessuno schema (niente ":", niente "//"), mai data:.
  if (valore.includes(":") || valore.startsWith("//")) return false;
  return /^[A-Za-z0-9._\-/%]+$/.test(valore);
}

function erroreProfilo(codice, messaggio) {
  return { errore: { codice, messaggio } };
}

// { valori } parziale (solo campi presenti e validi) oppure { errore }.
export function validaProfilo(body) {
  const dati = body && typeof body === "object" && !Array.isArray(body) ? body : {};
  const presenti = CAMPI_PROFILO.filter((c) => Object.prototype.hasOwnProperty.call(dati, c));
  if (presenti.length === 0) {
    return erroreProfilo("CAMPO_OBBLIGATORIO", "nessun campo aggiornabile");
  }
  const valori = {};

  if (presenti.includes("nome")) {
    if (!validaAnagrafica(dati.nome)) return erroreProfilo("NOME_NON_VALIDO", "nome non valido");
    valori.nome = dati.nome.trim();
  }
  if (presenti.includes("cognome")) {
    if (!validaAnagrafica(dati.cognome)) return erroreProfilo("COGNOME_NON_VALIDO", "cognome non valido");
    valori.cognome = dati.cognome.trim();
  }
  if (presenti.includes("telefono")) {
    if (dati.telefono === null) valori.telefono = null;
    else if (typeof dati.telefono !== "string" || dati.telefono.trim() === ""
      || dati.telefono.trim().length > 20 || !REGEX_TELEFONO.test(dati.telefono.trim())) {
      return erroreProfilo("CAMPO_NON_VALIDO", "telefono non valido");
    } else valori.telefono = dati.telefono.trim();
  }
  if (presenti.includes("indirizzo")) {
    if (dati.indirizzo === null) valori.indirizzo = null;
    else if (typeof dati.indirizzo !== "string" || dati.indirizzo.trim() === ""
      || dati.indirizzo.trim().length > 255) {
      return erroreProfilo("CAMPO_NON_VALIDO", "indirizzo non valido");
    } else valori.indirizzo = dati.indirizzo.trim();
  }
  if (presenti.includes("foto")) {
    if (dati.foto === null) valori.foto = null;
    else if (typeof dati.foto !== "string" || dati.foto.trim() === "" || !fotoValida(dati.foto.trim())) {
      return erroreProfilo("CAMPO_NON_VALIDO", "foto non valida");
    } else valori.foto = dati.foto.trim();
  }
  for (const campo of ["notifiche_offerte", "notifiche_email", "notifiche_sms"]) {
    if (presenti.includes(campo)) {
      if (typeof dati[campo] !== "boolean") {
        return erroreProfilo("CAMPO_NON_VALIDO", `${campo} non valido`);
      }
      valori[campo] = dati[campo];
    }
  }
  return { valori };
}
