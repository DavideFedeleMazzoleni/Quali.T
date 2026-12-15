// US-02 / T-09: verifica id_token Google con JWKS firmate in locale (D7, Q6).
import { OAuth2Client } from "google-auth-library";
import { clientIds, verificaIdToken } from "../../src/lib/google.js";
import {
  clientGoogleDiTest,
  firmaTokenGoogle,
} from "../helpers/google-token.js";

describe("T-09 lib/google", () => {
  test("1. token firmato, aud configurata, claim completi -> payload mappato", async () => {
    const client = await clientGoogleDiTest();
    const info = await verificaIdToken(firmaTokenGoogle(), {
      clientIds: ["test-client-id"],
      oauthClient: client,
    });
    expect(info).toEqual({
      sub: "google-sub-di-test",
      email: "giulia.bianchi@gmail.com",
      givenName: "Giulia",
      familyName: "Bianchi",
    });
  });

  test("2. aud non configurata -> invalido", async () => {
    const client = await clientGoogleDiTest();
    await expect(
      verificaIdToken(firmaTokenGoogle(), {
        clientIds: ["altra-client-id"],
        oauthClient: client,
      }),
    ).rejects.toMatchObject({ tipo: "invalido" });
  });

  test("3. iss errato, exp passato, iat futuro, firma alterata -> invalido", async () => {
    const client = await clientGoogleDiTest();
    const ora = Math.floor(Date.now() / 1000);
    const opzioni = { clientIds: ["test-client-id"], oauthClient: client };

    await expect(
      verificaIdToken(firmaTokenGoogle({ iss: "https://evil.example" }), opzioni),
    ).rejects.toMatchObject({ tipo: "invalido" });

    await expect(
      verificaIdToken(
        firmaTokenGoogle({ iat: ora - 7200, exp: ora - 10 }),
        opzioni,
      ),
    ).rejects.toMatchObject({ tipo: "invalido" });

    await expect(
      verificaIdToken(
        firmaTokenGoogle({ iat: ora + 3600, exp: ora + 7200 }),
        opzioni,
      ),
    ).rejects.toMatchObject({ tipo: "invalido" });

    const valido = firmaTokenGoogle();
    const alterato = valido.slice(0, -4) + "AAAA";
    await expect(verificaIdToken(alterato, opzioni)).rejects.toMatchObject({
      tipo: "invalido",
    });
  });

  test("4. email_verified falso o assente -> invalido EMAIL_GOOGLE_NON_VERIFICATA", async () => {
    const client = await clientGoogleDiTest();
    const opzioni = { clientIds: ["test-client-id"], oauthClient: client };
    await expect(
      verificaIdToken(firmaTokenGoogle({ email_verified: false }), opzioni),
    ).rejects.toMatchObject({ tipo: "invalido", codice: "EMAIL_GOOGLE_NON_VERIFICATA" });
    await expect(
      verificaIdToken(firmaTokenGoogle({ email_verified: undefined }), opzioni),
    ).rejects.toMatchObject({ tipo: "invalido", codice: "EMAIL_GOOGLE_NON_VERIFICATA" });
  });

  test("5. solo name, senza given_name/family_name -> invalido DATI_GOOGLE_INSUFFICIENTI", async () => {
    const client = await clientGoogleDiTest();
    await expect(
      verificaIdToken(
        firmaTokenGoogle({
          given_name: undefined,
          family_name: undefined,
          name: "Giulia Bianchi",
        }),
        { clientIds: ["test-client-id"], oauthClient: client },
      ),
    ).rejects.toMatchObject({ tipo: "invalido", codice: "DATI_GOOGLE_INSUFFICIENTI" });
  });

  test("6. JWKS non raggiungibile -> non_disponibile", async () => {
    const client = new OAuth2Client();
    client.getFederatedSignonCertsAsync = async () => {
      const err = new Error("getaddrinfo ENOTFOUND www.googleapis.com");
      err.code = "ENOTFOUND";
      throw err;
    };
    await expect(
      verificaIdToken(firmaTokenGoogle(), {
        clientIds: ["test-client-id"],
        oauthClient: client,
      }),
    ).rejects.toMatchObject({ tipo: "non_disponibile" });
  });

  test("7. GOOGLE_CLIENT_IDS con spazi/voci vuote -> array pulito; assente -> fail-fast", () => {
    expect(clientIds({ GOOGLE_CLIENT_IDS: "  a-id , ,b-id , " })).toEqual([
      "a-id",
      "b-id",
    ]);
    expect(() => clientIds({})).toThrow(/GOOGLE_CLIENT_IDS/);
    expect(() => clientIds({ GOOGLE_CLIENT_IDS: " , ," })).toThrow(/GOOGLE_CLIENT_IDS/);
  });
});
