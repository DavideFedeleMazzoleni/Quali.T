// US-02 / T-11: suite E2E backend — flussi completi per AC (S01, S06, S13, S16, S19, S21).
import { OAuth2Client } from "google-auth-library";
import request from "supertest";
import app from "./helpers/app.js";
import pool from "./helpers/db.js";
import {
  firmaTokenGoogle,
  installaCertificatiDiTest,
} from "./helpers/google-token.js";

let ripristina;
beforeAll(() => {
  ripristina = installaCertificatiDiTest(OAuth2Client);
});
afterAll(() => ripristina?.());

const PASSWORD = "Segreta!Trento42";

async function tokenDaOutbox(email) {
  const [outbox] = await pool.query(
    "SELECT corpo FROM email_outbox WHERE destinatario = ? ORDER BY id_email DESC LIMIT 1",
    [email],
  );
  return outbox.corpo.match(/token=([A-Za-z0-9_-]{43})/)[1];
}

describe("T-11 E2E registrazione cittadino", () => {
  test("1. POST -> verifica 200 -> seconda verifica 410 (AC-US02-01, 02, 04 / S01, S11)", async () => {
    const reg = await request(app).post("/utenti").send({
      nome: "Mario",
      cognome: "Rossi",
      email: "mario.rossi@email.it",
      password: PASSWORD,
    });
    expect(reg.status).toBe(201);

    const token = await tokenDaOutbox("mario.rossi@email.it");
    const ver = await request(app).post("/utenti/verifica-email").send({ token });
    expect(ver.status).toBe(200);
    expect(ver.body.stato).toBe("attivo");

    const bis = await request(app).post("/utenti/verifica-email").send({ token });
    expect(bis.status).toBe(410);
    expect(bis.body.codice).toBe("LINK_NON_VALIDO");

    const [u] = await pool.query("SELECT stato FROM utente WHERE id_utente = ?", [
      reg.body.id_utente,
    ]);
    expect(u.stato).toBe("attivo");
  });

  test("2. POST -> reinvio dopo cooldown -> nuovo token 200, vecchio 410 (AC-US02-04 / S13)", async () => {
    const reg = await request(app).post("/utenti").send({
      nome: "Mario",
      cognome: "Rossi",
      email: "mario.rossi@email.it",
      password: PASSWORD,
    });
    const vecchio = await tokenDaOutbox("mario.rossi@email.it");
    await pool.query(
      "UPDATE token_verifica_email SET data_creazione = DATE_SUB(NOW(), INTERVAL 61 SECOND) WHERE fk_utente = ?",
      [reg.body.id_utente],
    );

    const reinvio = await request(app)
      .post("/utenti/verifica-email/reinvio")
      .send({ email: "mario.rossi@email.it" });
    expect(reinvio.status).toBe(202);

    const nuovo = await tokenDaOutbox("mario.rossi@email.it");
    expect(nuovo).not.toBe(vecchio);
    expect((await request(app).post("/utenti/verifica-email").send({ token: vecchio })).status).toBe(410);
    expect((await request(app).post("/utenti/verifica-email").send({ token: nuovo })).status).toBe(200);
  });

  test("3. email di negozio: POST password 201 e POST Google su altra email negozio 201 (AC-US02-03 / S06, S19)", async () => {
    await pool.query(
      "INSERT INTO negozio (nome, email, pw) VALUES (?, ?, ?), (?, ?, ?)",
      [
        "Negozio Uno",
        "condivisa1@email.it",
        "hash-negozio-1",
        "Negozio Due",
        "condivisa2@email.it",
        "hash-negozio-2",
      ],
    );

    const locale = await request(app).post("/utenti").send({
      nome: "Mario",
      cognome: "Rossi",
      email: "condivisa1@email.it",
      password: PASSWORD,
    });
    expect(locale.status).toBe(201);

    const google = await request(app)
      .post("/utenti/google")
      .send({
        id_token: firmaTokenGoogle({
          email: "condivisa2@email.it",
          sub: "sub-condivisa2",
        }),
        password: PASSWORD,
      });
    expect(google.status).toBe(201);

    const negozi = await pool.query("SELECT email, pw FROM negozio ORDER BY email");
    expect(negozi.map((n) => n.pw)).toEqual(["hash-negozio-1", "hash-negozio-2"]);
    const utenti = await pool.query("SELECT COUNT(*) AS n FROM utente");
    expect(Number(utenti[0].n)).toBe(2);
  });

  // US-01/T-06: contratto aggiornato, pw impostata alla creazione Google.
  test("4. flusso Google completo con JWKS di test (AC-US02-05 / S16 aggiornato US-01)", async () => {
    const res = await request(app)
      .post("/utenti/google")
      .send({ id_token: firmaTokenGoogle(), password: PASSWORD });
    expect(res.status).toBe(201);
    expect(res.body.stato).toBe("attivo");
    const [u] = await pool.query("SELECT * FROM utente WHERE id_utente = ?", [
      res.body.id_utente,
    ]);
    expect(u.pw).not.toBeNull();
    expect(u.google_sub).toBe("google-sub-di-test");
    expect(u.data_verifica_email).toBeTruthy();
    const [e] = await pool.query("SELECT COUNT(*) AS n FROM email_outbox");
    expect(Number(e.n)).toBe(0);
  });

  test("5. scansione risposte: nessun segreto (scrypt$, password, id_token, token) (S21)", async () => {
    const risposte = [];
    const reg = await request(app).post("/utenti").send({
      nome: "Mario",
      cognome: "Rossi",
      email: "mario.rossi@email.it",
      password: PASSWORD,
    });
    risposte.push(reg);
    const token = await tokenDaOutbox("mario.rossi@email.it");
    risposte.push(await request(app).post("/utenti/verifica-email").send({ token }));

    const idToken = firmaTokenGoogle({
      email: "giulia.bianchi@gmail.com",
      sub: "sub-scan",
    });
    risposte.push(await request(app).post("/utenti/google").send({ id_token: idToken, password: PASSWORD }));

    const [u] = await pool.query(
      "SELECT pw FROM utente WHERE email = 'mario.rossi@email.it'",
    );
    const segreti = ["scrypt$", PASSWORD, token, idToken, u.pw];
    for (const res of risposte) {
      expect([200, 201, 202]).toContain(res.status);
      const corpo = JSON.stringify(res.body);
      for (const segreto of segreti) {
        expect(corpo).not.toContain(segreto);
      }
      expect(corpo.toLowerCase()).not.toContain("password");
      expect(corpo.toLowerCase()).not.toContain("id_token");
    }
  });
});
