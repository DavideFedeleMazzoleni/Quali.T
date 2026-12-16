import { GeocodingError, geocodificaQuery } from "./geocoding.js";

export function leggiOrigine(query) {
  const hasLatitude = query.latitudine !== undefined;
  const hasLongitude = query.longitudine !== undefined;
  const hasAddress = query.indirizzo !== undefined;

  if (hasAddress && (hasLatitude || hasLongitude)) {
    return { error: "Indica coordinate GPS oppure un indirizzo, non entrambi." };
  }

  if (hasLatitude !== hasLongitude) {
    return { error: "latitudine e longitudine devono essere indicate insieme." };
  }

  if (hasLatitude) {
    const formatoCoordinata = /^-?(?:\d+(?:\.\d*)?|\.\d+)$/;
    if (
      typeof query.latitudine !== "string" ||
      typeof query.longitudine !== "string" ||
      !formatoCoordinata.test(query.latitudine.trim()) ||
      !formatoCoordinata.test(query.longitudine.trim())
    ) {
      return { error: "Coordinate GPS non valide." };
    }
    const latitudine = Number(query.latitudine);
    const longitudine = Number(query.longitudine);
    if (
      !Number.isFinite(latitudine) ||
      latitudine < -90 ||
      latitudine > 90 ||
      !Number.isFinite(longitudine) ||
      longitudine < -180 ||
      longitudine > 180
    ) {
      return { error: "Coordinate GPS fuori dai limiti consentiti." };
    }
    return { origine: { latitudine, longitudine } };
  }

  if (hasAddress) {
    if (
      typeof query.indirizzo !== "string" ||
      query.indirizzo.trim().length < 3 ||
      query.indirizzo.trim().length > 255
    ) {
      return { error: "indirizzo deve contenere da 3 a 255 caratteri." };
    }
    return { indirizzo: query.indirizzo.trim() };
  }

  return {};
}

export async function risolviOrigine(query) {
  const input = leggiOrigine(query);
  if (input.error || !input.indirizzo) return input;

  try {
    return { origine: await geocodificaQuery(input.indirizzo) };
  } catch (error) {
    if (!(error instanceof GeocodingError)) throw error;
    return {
      error: error.message,
      status: error.code === "ADDRESS_NOT_FOUND" || error.code === "ADDRESS_AMBIGUOUS"
        ? 422
        : 503,
    };
  }
}

export function leggiRaggio(query, defaultRadius = null) {
  if (query.raggio_km === undefined) return { raggioKm: defaultRadius };
  if (typeof query.raggio_km !== "string") {
    return { error: "raggio_km deve essere un numero tra 0 e 100." };
  }
  if (!/^(?:\d+(?:\.\d*)?|\.\d+)$/.test(query.raggio_km.trim())) {
    return { error: "raggio_km deve essere un numero tra 0 e 100." };
  }
  const raggioKm = Number(query.raggio_km);
  if (!Number.isFinite(raggioKm) || raggioKm < 0 || raggioKm > 100) {
    return { error: "raggio_km deve essere un numero tra 0 e 100." };
  }
  return { raggioKm };
}

export function leggiPaginazione(query, defaultLimit = 50) {
  const limit = query.limit === undefined ? defaultLimit : Number(query.limit);
  const offset = query.offset === undefined ? 0 : Number(query.offset);
  if (
    typeof limit !== "number" ||
    !Number.isSafeInteger(limit) ||
    limit < 1 ||
    limit > 100 ||
    typeof offset !== "number" ||
    !Number.isSafeInteger(offset) ||
    offset < 0
  ) {
    return { error: "limit deve essere tra 1 e 100 e offset un intero non negativo." };
  }
  return { limit, offset };
}

export function distanzaKmSql(alias) {
  return `6371 * 2 * ASIN(SQRT(LEAST(1,
    POWER(SIN(RADIANS(${alias}.latitudine - ?) / 2), 2) +
    COS(RADIANS(?)) * COS(RADIANS(${alias}.latitudine)) *
    POWER(SIN(RADIANS(${alias}.longitudine - ?) / 2), 2)
  )))`;
}

export function parametriDistanza(origine) {
  return [origine.latitudine, origine.latitudine, origine.longitudine];
}
