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
