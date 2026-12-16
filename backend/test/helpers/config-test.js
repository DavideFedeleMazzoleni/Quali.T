// US-02 / T-03: validazione pura della configurazione di test.
// Fail-fast esplicito: un test DB-backed senza variabili deve fermarsi subito,
// non agganciare per errore il database di sviluppo.

const OBBLIGATORIE = ["DB_HOST", "DB_USER", "DB_NAME_TEST"];

export function validaConfigTest(env = process.env) {
  const mancanti = OBBLIGATORIE.filter(
    (nome) => !env[nome] || String(env[nome]).trim() === "",
  );
  if (mancanti.length > 0) {
    throw new Error(
      `Configurazione di test incompleta: mancano ${mancanti.join(", ")}. ` +
        "Impostare le variabili in backend/.env.test (vedi .env.test.example) " +
        "o nell'ambiente della CI.",
    );
  }

  const nomeDb = String(env.DB_NAME_TEST).trim();
  if (!/^[A-Za-z0-9_]+$/.test(nomeDb)) {
    throw new Error(
      `DB_NAME_TEST non valido: "${nomeDb}" (ammessi solo lettere, cifre e "_").`,
    );
  }

  const porta = Number(env.DB_PORT ?? 3306);
  if (!Number.isInteger(porta) || porta <= 0) {
    throw new Error(`DB_PORT non valido: "${env.DB_PORT}".`);
  }

  return {
    host: String(env.DB_HOST).trim(),
    port: porta,
    user: String(env.DB_USER).trim(),
    password: env.DB_PASSWORD ?? "",
    databaseTest: nomeDb,
  };
}
