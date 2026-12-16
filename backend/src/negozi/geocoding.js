export class GeocodingError extends Error {
  constructor(message, code) {
    super(message);
    this.name = "GeocodingError";
    this.code = code;
  }
}

function appartieneAllaProvinciaDiTrento(risultati) {
  return risultati.some((risultato) =>
    risultato.address_components?.some((componente) =>
      componente.types?.includes("administrative_area_level_2") &&
      componente.short_name === "TN"
    )
  );
}

function validaCoordinate(location) {
  return location &&
    Number.isFinite(location.lat) &&
    Number.isFinite(location.lng) &&
    location.lat >= -90 &&
    location.lat <= 90 &&
    location.lng >= -180 &&
    location.lng <= 180;
}

async function geocodifica(address, fetchImpl) {
  const apiKey = process.env.GOOGLE_MAPS_API_KEY;
  if (!apiKey) {
    throw new GeocodingError(
      "Il servizio di geocodifica non è configurato.",
      "GEOCODING_UNAVAILABLE",
    );
  }

  const url = new URL("https://maps.googleapis.com/maps/api/geocode/json");
  url.searchParams.set("address", address);
  url.searchParams.set("key", apiKey);

  try {
    // Per cambiare provider, intervenire qui: la route si aspetta un solo risultato
    // { latitudine, longitudine } e gli errori GeocodingError con codice tipizzato.
    // Sostituire endpoint/autenticazione e mapping delle risposte, mantenendo timeout e validazione coordinate.
    const response = await fetchImpl(url, { signal: AbortSignal.timeout(5000) });
    if (!response.ok) {
      throw new Error(`Google Geocoding HTTP ${response.status}`);
    }

    const data = await response.json();
    if (data.status === "ZERO_RESULTS") {
      throw new GeocodingError("Indirizzo non trovato.", "ADDRESS_NOT_FOUND");
    }
    if (data.status !== "OK" || !Array.isArray(data.results)) {
      throw new Error(`Google Geocoding status ${data.status}`);
    }
    if (data.results.length !== 1 || data.results[0]?.partial_match === true) {
      throw new GeocodingError("Indirizzo ambiguo.", "ADDRESS_AMBIGUOUS");
    }

    const location = data.results[0]?.geometry?.location;
    if (!validaCoordinate(location)) {
      throw new Error("Google Geocoding ha restituito coordinate non valide.");
    }
    if (!appartieneAllaProvinciaDiTrento(data.results)) {
      throw new GeocodingError(
        "La posizione deve trovarsi nella provincia di Trento.",
        "ADDRESS_OUTSIDE_PROVINCE",
      );
    }

    return {
      latitudine: location.lat,
      longitudine: location.lng,
    };
  } catch (error) {
    if (error instanceof GeocodingError) throw error;
    throw new GeocodingError(
      "Il servizio di geocodifica non è disponibile.",
      "GEOCODING_UNAVAILABLE",
    );
  }
}

export function geocodificaIndirizzo(indirizzo, fetchImpl = globalThis.fetch) {
  const address = [
    indirizzo.via,
    indirizzo.civico,
    indirizzo.comune,
    indirizzo.cap,
  ].join(", ");
  return geocodifica(address, fetchImpl);
}

export async function verificaCoordinateProvincia(
  latitudine,
  longitudine,
  fetchImpl = globalThis.fetch,
) {
  const apiKey = process.env.GOOGLE_MAPS_API_KEY;
  if (!apiKey) {
    throw new GeocodingError(
      "Il servizio di geocodifica non è configurato.",
      "GEOCODING_UNAVAILABLE",
    );
  }

  const url = new URL("https://maps.googleapis.com/maps/api/geocode/json");
  url.searchParams.set("latlng", `${latitudine},${longitudine}`);
  url.searchParams.set("key", apiKey);

  try {
    const response = await fetchImpl(url, { signal: AbortSignal.timeout(5000) });
    if (!response.ok) {
      throw new Error(`Google Geocoding HTTP ${response.status}`);
    }
    const data = await response.json();
    if (data.status !== "OK" || !Array.isArray(data.results)) {
      throw new Error(`Google Geocoding status ${data.status}`);
    }
    if (!appartieneAllaProvinciaDiTrento(data.results)) {
      throw new GeocodingError(
        "La posizione deve trovarsi nella provincia di Trento.",
        "ADDRESS_OUTSIDE_PROVINCE",
      );
    }
    return { latitudine, longitudine };
  } catch (error) {
    if (error instanceof GeocodingError) throw error;
    throw new GeocodingError(
      "Il servizio di geocodifica non è disponibile.",
      "GEOCODING_UNAVAILABLE",
    );
  }
}

export function geocodificaQuery(address, fetchImpl = globalThis.fetch) {
  return geocodifica(address, fetchImpl);
}
