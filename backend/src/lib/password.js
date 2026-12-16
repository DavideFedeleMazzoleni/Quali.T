// US-02 / RF4 / UC-04: hashing scrypt e policy password (ASVS 5.0 L2, CH-ACC-07).
// Formato salvato (D2): scrypt$16384$8$1$<salt_base64>$<hash_base64>.
import { randomBytes, scrypt, timingSafeEqual } from "node:crypto";
import { promisify } from "node:util";
import { passwordComune } from "./password-comuni.js";

const scryptAsync = promisify(scrypt);

const N = 16384;
const R = 8;
const P = 1;
const KEYLEN = 64;
const MAXMEM = 64 * 1024 * 1024;
const SALT_BYTES = 16;

export async function hashPassword(password) {
  const salt = randomBytes(SALT_BYTES);
  const derivata = await scryptAsync(password, salt, KEYLEN, {
    N,
    r: R,
    p: P,
    maxmem: MAXMEM,
  });
  return ["scrypt", N, R, P, salt.toString("base64"), derivata.toString("base64")].join("$");
}

// Restituisce sempre boolean: hash malformati o algoritmo diverso -> false, mai eccezioni.
export async function verifyPassword(password, hashSalvato) {
  try {
    if (typeof password !== "string" || typeof hashSalvato !== "string") return false;
    const parti = hashSalvato.split("$");
    if (parti.length !== 6 || parti[0] !== "scrypt") return false;

    const n = Number(parti[1]);
    const r = Number(parti[2]);
    const p = Number(parti[3]);
    // Guardia sui parametri: evita derivazioni arbitrarie da hash non fidati.
    if (!Number.isInteger(n) || n < 2 || n > 2 ** 20 || (n & (n - 1)) !== 0) return false;
    if (!Number.isInteger(r) || r < 1 || r > 64) return false;
    if (!Number.isInteger(p) || p < 1 || p > 64) return false;

    const salt = Buffer.from(parti[4], "base64");
    const attesa = Buffer.from(parti[5], "base64");
    // Lunghezze attese dai nostri hash: un hash troncato non deve mai verificare.
    if (salt.length !== SALT_BYTES || attesa.length !== KEYLEN) return false;

    const derivata = await scryptAsync(password, salt, attesa.length, {
      N: n,
      r,
      p,
      maxmem: MAXMEM,
    });
    return derivata.length === attesa.length && timingSafeEqual(derivata, attesa);
  } catch {
    return false;
  }
}

// US-02 / spec §6.1: 8–128 caratteri Unicode, nessun trim, nessuna composizione.
// Precedenza: lunghezza -> comune -> uguale a email/nome/cognome. Null se valida.
export function validaPassword(password, { email, nome, cognome } = {}) {
  if (typeof password !== "string" || password.length < 8 || password.length > 128) {
    return {
      codice: "PASSWORD_NON_VALIDA",
      messaggio: "la password deve avere da 8 a 128 caratteri",
    };
  }
  if (passwordComune(password)) {
    return { codice: "PASSWORD_COMUNE", messaggio: "password troppo comune" };
  }
  const bassa = password.toLowerCase();
  const vietate = new Set();
  const aggiungi = (v) => {
    if (typeof v === "string" && v.trim() !== "") vietate.add(v.trim().toLowerCase());
  };
  aggiungi(email);
  aggiungi(nome);
  aggiungi(cognome);
  if (nome && cognome) {
    aggiungi(`${nome} ${cognome}`);
    aggiungi(`${nome}${cognome}`);
  }
  if (vietate.has(bassa)) {
    return {
      codice: "PASSWORD_NON_VALIDA",
      messaggio: "la password non puo' coincidere con email, nome o cognome",
    };
  }
  return null;
}
