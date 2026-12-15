// US-02 / T-09 (D7): helper per firmare id_token Google con chiave RSA locale.
// Nessun progetto Google Cloud e nessuna rete: i test agganciano la chiave
// pubblica sostituendo getFederatedSignonCertsAsync del client della libreria,
// che verifica comunque firma, issuer, audience e scadenza per davvero.
import { createSign, generateKeyPairSync } from "node:crypto";

export const KID_DI_TEST = "kid-di-test-us02";

const { publicKey, privateKey } = generateKeyPairSync("rsa", { modulusLength: 2048 });
export const CERT_PEM_DI_TEST = publicKey.export({ type: "spki", format: "pem" });

function b64urlJson(obj) {
  return Buffer.from(JSON.stringify(obj)).toString("base64url");
}

// Firma un JWT RS256 con kid di test. Campi a undefined vengono omessi dal JSON.
export function firmaTokenGoogle(claims = {}) {
  const ora = Math.floor(Date.now() / 1000);
  const payload = {
    iss: "https://accounts.google.com",
    aud: "test-client-id",
    sub: "google-sub-di-test",
    email: "giulia.bianchi@gmail.com",
    email_verified: true,
    given_name: "Giulia",
    family_name: "Bianchi",
    iat: ora,
    exp: ora + 3600,
    ...claims,
  };
  const intestazione = b64urlJson({ alg: "RS256", kid: KID_DI_TEST, typ: "JWT" });
  const corpo = b64urlJson(payload);
  const dati = `${intestazione}.${corpo}`;
  const firma = createSign("RSA-SHA256").update(dati).sign(privateKey).toString("base64url");
  return `${dati}.${firma}`;
}

// Sostituisce i certificati remoti con la chiave pubblica di test (restituisce restore).
export function installaCertificatiDiTest(OAuth2Client) {
  const originale = OAuth2Client.prototype.getFederatedSignonCertsAsync;
  OAuth2Client.prototype.getFederatedSignonCertsAsync = async () => ({
    certs: { [KID_DI_TEST]: CERT_PEM_DI_TEST },
  });
  return () => {
    OAuth2Client.prototype.getFederatedSignonCertsAsync = originale;
  };
}

// Client gia' predisposto con i certificati di test, per i test unitari di lib/google.js.
export async function clientGoogleDiTest() {
  const { OAuth2Client } = await import("google-auth-library");
  const client = new OAuth2Client();
  client.getFederatedSignonCertsAsync = async () => ({
    certs: { [KID_DI_TEST]: CERT_PEM_DI_TEST },
  });
  return client;
}
