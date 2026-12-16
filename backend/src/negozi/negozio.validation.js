import { validaPassword } from "../lib/password.js";

const giorni = new Set(["lun", "mar", "mer", "gio", "ven", "sab", "dom"]);
const tipiNegozio = new Set(["temporaneo", "permanente"]);
const formatoOra = /^(?:[01]\d|2[0-3]):[0-5]\d(?::[0-5]\d)?$/;

function secondiDallaMezzanotte(ora) {
  // Normalize both HH:mm and HH:mm:ss before comparing opening intervals.
  const [ore, minuti, secondi = "0"] = ora.split(":");
  return Number(ore) * 3600 + Number(minuti) * 60 + Number(secondi);
}

function isString(value, maxLength) {
  return typeof value === "string" &&
    value.trim().length > 0 &&
    value.trim().length <= maxLength;
}

export function validatePosizioni(posizioni) {
  if (!Array.isArray(posizioni) || posizioni.length === 0) {
    return "E richiesta almeno una posizione.";
  }

  let numeroOrari = 0;

  for (const posizione of posizioni) {
    if (
      !posizione ||
      !isString(posizione.via, 255) ||
      !isString(posizione.civico, 20) ||
      !isString(posizione.comune, 255) ||
      typeof posizione.cap !== "string" ||
      !/^\d{5}$/.test(posizione.cap)
    ) {
      return "Ogni posizione richiede via, civico, comune e CAP valido.";
    }

    if (!Array.isArray(posizione.orari)) {
      return "Gli orari devono essere una lista.";
    }

    const giorniInseriti = new Set();
    for (const orario of posizione.orari) {
      if (
        !orario ||
        !giorni.has(orario.g_set) ||
        !formatoOra.test(orario.ora_aper) ||
        !formatoOra.test(orario.ora_chius) ||
        secondiDallaMezzanotte(orario.ora_aper) >=
          secondiDallaMezzanotte(orario.ora_chius) ||
        giorniInseriti.has(orario.g_set)
      ) {
        return "Orario non valido o giorno duplicato.";
      }

      giorniInseriti.add(orario.g_set);
      numeroOrari += 1;
    }
  }

  if (numeroOrari === 0) {
    return "E richiesto almeno un orario di apertura.";
  }

  return null;
}

export function validateRegistrazione(body) {
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    return "Il body deve essere un oggetto JSON.";
  }

  if (!isString(body.nome, 255)) {
    return "nome è obbligatorio (massimo 255 caratteri).";
  }

  if (
    !isString(body.email, 255) ||
    !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(body.email.trim())
  ) {
    return "email valida obbligatoria.";
  }

  // Contratto API: nel body il campo è `password` (CH-ACC-12); `pw` resta
  // solo il nome della colonna che contiene l'hash nel database.
  // D14: policy ASVS condivisa con i cittadini (lib/password.js,
  // CH-ACC-07: 8-128 caratteri, rifiuta le comuni e l'uguaglianza con
  // l'email). Prima: sola lunghezza 8-255 senza controllo comuni.
  const errorePassword = validaPassword(body.password, { email: body.email });
  if (errorePassword) {
    return errorePassword.messaggio;
  }

  if (!tipiNegozio.has(body.tipo)) {
    return "tipo deve essere temporaneo o permanente.";
  }

  if (
    body.telefono !== undefined &&
    body.telefono !== null &&
    (typeof body.telefono !== "string" || body.telefono.length > 20)
  ) {
    return "telefono deve contenere al massimo 20 caratteri.";
  }

  return validatePosizioni(body.posizioni);
}

export function validateAggiornamento(body) {
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    return "Il body deve essere un oggetto JSON.";
  }

  if (!isString(body.nome, 255)) {
    return "nome è obbligatorio (massimo 255 caratteri).";
  }

  if (!tipiNegozio.has(body.tipo)) {
    return "tipo deve essere temporaneo o permanente.";
  }

  if (
    body.telefono !== undefined &&
    body.telefono !== null &&
    (typeof body.telefono !== "string" || body.telefono.length > 20)
  ) {
    return "telefono deve contenere al massimo 20 caratteri.";
  }

  if (
    body.email !== undefined
    || body.pw !== undefined
    || body.password !== undefined
  ) {
    return "email e password non sono modificabili da questo endpoint.";
  }

  return validatePosizioni(body.posizioni);
}
