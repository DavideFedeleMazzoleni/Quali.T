// US-02 / T-08: POST /utenti/verifica-email e /verifica-email/reinvio (AC-US02-04, S09-S14).
import request from "supertest";
import app from "./helpers/app.js";
import pool from "./helpers/db.js";
import { creaTokenVerifica } from "./helpers/token.js";

const PAYLOAD = {
  nome: "Mario",
  cognome: "Rossi",
  email: "mario.rossi@email.it",
  password: "Segreta!Trento42",
};
const MESSAGGIO_202 =
  "Se l'indirizzo e' registrato e non ancora verificato, riceverai una nuova email.";

const envOriginale = process.env.REINVIO_ATTESA_SECONDI;
afterEach(() => {
  if (envOriginale === undefined) delete process.env.REINVIO_ATTESA_SECONDI;
  else process.env.REINVIO_ATTESA_SECONDI = envOriginale;
});

async function registra() {
  const res = await request(app).post("/utenti").send(PAYLOAD);
  expect(res.status).toBe(201);
  const [outbox] = await pool.query(
    "SELECT corpo FROM email_outbox WHERE destinatario = ? ORDER BY id_email DESC LIMIT 1",
    [PAYLOAD.email.toLowerCase()],
  );
  const token = outbox.corpo.match(/token=([A-Za-z0-9_-]{43})/)[1];
  return { idUtente: res.body.id_utente, token };
}

async function inserisciUtente(extra = {}) {
  const u = {
    nome: "Mario",
    cognome: "Rossi",
    email: "mario.rossi@email.it",
    pw: "hash-di-prova",
    google_sub: null,
    stato: "in_attesa",
    ...extra,
  };
  const res = await pool.query(
    "INSERT INTO utente (nome, cognome, email, pw, google_sub, stato) VALUES (?, ?, ?, ?, ?, ?)",
    [u.nome, u.cognome, u.email, u.pw, u.google_sub, u.stato],
  );
  return Number(res.insertId);
}

async function statoUtente(id) {
  const [u] = await pool.query("SELECT stato, data_verifica_email FROM utente WHERE id_utente = ?", [id]);
  return u;
}

describe("T-08 verifica email", () => {
  test("1. token valido -> 200, utente attivo, date valorizzate (S09)", async () => {
    const { idUtente, token } = await registra();
    const res = await request(app).post("/utenti/verifica-email").send({ token });
    expect(res.status).toBe(200);
    expect(res.body).toEqual({ email: "mario.rossi@email.it", stato: "attivo" });
    const u = await statoUtente(idUtente);
    expect(u.stato).toBe("attivo");
    expect(u.data_verifica_email).toBeTruthy();
    const [t] = await pool.query(
      "SELECT data_utilizzo FROM token_verifica_email WHERE fk_utente = ?",
      [idUtente],
    );
    expect(t.data_utilizzo).toBeTruthy();
  });

  test("2. stesso token due volte -> secondo 410, stato invariato (S11)", async () => {
    const { idUtente, token } = await registra();
    await request(app).post("/utenti/verifica-email").send({ token });
    const res = await request(app).post("/utenti/verifica-email").send({ token });
    expect(res.status).toBe(410);
    expect(res.body.codice).toBe("LINK_NON_VALIDO");
    expect((await statoUtente(idUtente)).stato).toBe("attivo");
  });

  test("3. token creato 25h fa -> 410, utente resta in_attesa (S10)", async () => {
    const id = await inserisciUtente();
    const token = await creaTokenVerifica({
      fkUtente: id,
      chiaro: "token-scaduto-25h",
      dataCreazione: new Date(Date.now() - 25 * 3600 * 1000),
      dataScadenza: new Date(Date.now() - 60 * 60 * 1000),
    });
    const res = await request(app).post("/utenti/verifica-email").send({ token });
    expect(res.status).toBe(410);
    expect((await statoUtente(id)).stato).toBe("in_attesa");
  });

  test("4. token casuale/vuoto/assente -> 410 / 400 / 400 (S12)", async () => {
    let res = await request(app)
      .post("/utenti/verifica-email")
      .send({ token: "token-completamente-casuale" });
    expect(res.status).toBe(410);
    expect(res.body.codice).toBe("LINK_NON_VALIDO");

    res = await request(app).post("/utenti/verifica-email").send({ token: "" });
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("TOKEN_OBBLIGATORIO");

    res = await request(app).post("/utenti/verifica-email").send({});
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("TOKEN_OBBLIGATORIO");

    res = await request(app).post("/utenti/verifica-email").send({ token: 42 });
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("TOKEN_OBBLIGATORIO");
  });

  test("5. messaggi dei tre casi 410 identici byte per byte (S12)", async () => {
    const { token } = await registra();
    await request(app).post("/utenti/verifica-email").send({ token });
    const usato = await request(app).post("/utenti/verifica-email").send({ token });

    const id = await inserisciUtente({ email: "altro@email.it" });
    const scadutoTok = await creaTokenVerifica({
      fkUtente: id,
      chiaro: "token-scaduto-x",
      dataCreazione: new Date(Date.now() - 25 * 3600 * 1000),
      dataScadenza: new Date(Date.now() - 3600 * 1000),
    });
    const scaduto = await request(app)
      .post("/utenti/verifica-email")
      .send({ token: scadutoTok });
    const ignoto = await request(app)
      .post("/utenti/verifica-email")
      .send({ token: "mai-esistito" });

    expect(usato.body.error).toBe(scaduto.body.error);
    expect(scaduto.body.error).toBe(ignoto.body.error);
    expect(usato.body.codice).toBe(ignoto.body.codice);
  });
});

describe("T-08 reinvio", () => {
  test("6. reinvio in_attesa oltre cooldown -> 202, vecchio invalidato, nuovo token+outbox (S13)", async () => {
    const { idUtente } = await registra();
    await pool.query(
      "UPDATE token_verifica_email SET data_creazione = DATE_SUB(NOW(), INTERVAL 61 SECOND) WHERE fk_utente = ?",
      [idUtente],
    );
    const res = await request(app)
      .post("/utenti/verifica-email/reinvio")
      .send({ email: PAYLOAD.email });
    expect(res.status).toBe(202);
    expect(res.body.message).toBe(MESSAGGIO_202);

    const token = await pool.query(
      "SELECT data_utilizzo FROM token_verifica_email WHERE fk_utente = ? ORDER BY id_token",
      [idUtente],
    );
    expect(token).toHaveLength(2);
    expect(token[0].data_utilizzo).toBeTruthy(); // vecchio invalidato
    expect(token[1].data_utilizzo).toBeNull(); // nuovo attivo
    const outbox = await pool.query("SELECT COUNT(*) AS n FROM email_outbox");
    expect(Number(outbox[0].n)).toBe(2);
  });

  test("7. reinvio entro 60s -> 429, nessuna nuova riga (S13/cooldown)", async () => {
    await registra();
    const res = await request(app)
      .post("/utenti/verifica-email/reinvio")
      .send({ email: PAYLOAD.email });
    expect(res.status).toBe(429);
    expect(res.body.codice).toBe("TROPPE_RICHIESTE");
    const t = await pool.query("SELECT COUNT(*) AS n FROM token_verifica_email");
    const e = await pool.query("SELECT COUNT(*) AS n FROM email_outbox");
    expect(Number(t[0].n)).toBe(1);
    expect(Number(e[0].n)).toBe(1);
  });

  test("8. REINVIO_ATTESA_SECONDI=0 -> 202 immediato", async () => {
    process.env.REINVIO_ATTESA_SECONDI = "0";
    await registra();
    const res = await request(app)
      .post("/utenti/verifica-email/reinvio")
      .send({ email: PAYLOAD.email });
    expect(res.status).toBe(202);
  });

  test("9. reinvio email sconosciuta -> 202 generico, nessuna outbox (S14)", async () => {
    const res = await request(app)
      .post("/utenti/verifica-email/reinvio")
      .send({ email: "sconosciuta@email.it" });
    expect(res.status).toBe(202);
    expect(res.body.message).toBe(MESSAGGIO_202);
    const e = await pool.query("SELECT COUNT(*) AS n FROM email_outbox");
    expect(Number(e[0].n)).toBe(0);
  });

  test("10. reinvio utente gia' attivo -> 202, nessuna outbox (S14)", async () => {
    await inserisciUtente({ stato: "attivo" });
    const res = await request(app)
      .post("/utenti/verifica-email/reinvio")
      .send({ email: PAYLOAD.email });
    expect(res.status).toBe(202);
    const e = await pool.query("SELECT COUNT(*) AS n FROM email_outbox");
    expect(Number(e[0].n)).toBe(0);
  });

  test("11. reinvio utente Google -> 202, nessuna outbox", async () => {
    await inserisciUtente({
      email: "luca.verdi@gmail.com",
      pw: null,
      google_sub: "sub-luca",
      stato: "attivo",
    });
    const res = await request(app)
      .post("/utenti/verifica-email/reinvio")
      .send({ email: "luca.verdi@gmail.com" });
    expect(res.status).toBe(202);
    const e = await pool.query("SELECT COUNT(*) AS n FROM email_outbox");
    expect(Number(e[0].n)).toBe(0);
  });

  test("12. dopo il reinvio vecchio token 410, nuovo 200 (S13)", async () => {
    const { idUtente, token: vecchio } = await registra();
    await pool.query(
      "UPDATE token_verifica_email SET data_creazione = DATE_SUB(NOW(), INTERVAL 61 SECOND) WHERE fk_utente = ?",
      [idUtente],
    );
    await request(app)
      .post("/utenti/verifica-email/reinvio")
      .send({ email: PAYLOAD.email });
    const [outbox] = await pool.query(
      "SELECT corpo FROM email_outbox ORDER BY id_email DESC LIMIT 1",
    );
    const nuovo = outbox.corpo.match(/token=([A-Za-z0-9_-]{43})/)[1];

    let res = await request(app).post("/utenti/verifica-email").send({ token: vecchio });
    expect(res.status).toBe(410);
    res = await request(app).post("/utenti/verifica-email").send({ token: nuovo });
    expect(res.status).toBe(200);
    expect((await statoUtente(idUtente)).stato).toBe("attivo");
  });

  test("13. REINVIO_ATTESA_SECONDI non numerico -> fallback 60, nessun crash", async () => {
    process.env.REINVIO_ATTESA_SECONDI = "abc";
    await registra();
    const res = await request(app)
      .post("/utenti/verifica-email/reinvio")
      .send({ email: PAYLOAD.email });
    expect(res.status).toBe(429); // token appena creato: cooldown di default attivo
  });

  test("extra. reinvio con email malformata -> 400 EMAIL_NON_VALIDA; assente -> CAMPO_OBBLIGATORIO", async () => {
    let res = await request(app)
      .post("/utenti/verifica-email/reinvio")
      .send({ email: "non-valida" });
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("EMAIL_NON_VALIDA");
    res = await request(app).post("/utenti/verifica-email/reinvio").send({});
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("CAMPO_OBBLIGATORIO");
  });
});
