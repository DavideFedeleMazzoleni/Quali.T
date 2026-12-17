// US-01 / T-09: reset password tre ruoli (S16-S20, S22, S24, legacy §5.4).
import { createHash } from "node:crypto";
import request from "supertest";
import app from "./helpers/app.js";
import pool from "./helpers/db.js";
import { creaTokenReset } from "./helpers/token-reset.js";
import { hashPassword, verifyPassword } from "../src/lib/password.js";
import { firmaTokenSessione } from "../src/lib/sessione.js";

const VECCHIA = "Vecchia!Pass42";
const NUOVA = "Nuova!Pass42";
let hashVecchia;
beforeAll(async () => {
  process.env.JWT_SECRET = "test-secret-reset-us01";
  hashVecchia = await hashPassword(VECCHIA);
});
afterAll(() => { delete process.env.JWT_SECRET; });

const CASES = [
  {
    nome: "cittadino", base: "/utenti", ruoloDb: "cittadino", ruoloJwt: "cittadino",
    email: "reset.citt@email.it", fk: "fk_utente",
    crea: async () => {
      const r = await pool.query(
        "INSERT INTO utente (nome, cognome, email, pw, stato) VALUES ('Mario','Rossi',?,?, 'attivo')",
        ["reset.citt@email.it", hashVecchia],
      );
      return Number(r.insertId);
    },
    login: (password) => request(app).post("/utenti/login").send({ email: "reset.citt@email.it", password }),
    tokenPreReset: (id) => firmaTokenSessione({ id, ruolo: "cittadino", tokenVersion: 0 }),
    usaToken: (token) => request(app).get("/utenti/me").set("authorization", `Bearer ${token}`),
  },
  {
    nome: "negoziante", base: "/negozi", ruoloDb: "negozio", ruoloJwt: "negoziante",
    email: "reset.neg@email.it", fk: "fk_negozio",
    crea: async () => {
      const r = await pool.query(
        "INSERT INTO negozio (nome, email, pw, tipo) VALUES ('Neg',?,?, 'permanente')",
        ["reset.neg@email.it", hashVecchia],
      );
      return Number(r.insertId);
    },
    login: (password) => request(app).post("/negozi/login").send({ email: "reset.neg@email.it", password }),
    tokenPreReset: (id) => firmaTokenSessione({ id, ruolo: "negoziante", tokenVersion: 0 }),
    usaToken: (token) => request(app).get("/negozi/me").set("authorization", `Bearer ${token}`),
  },
  {
    nome: "operatore", base: "/operatori", ruoloDb: "operatore", ruoloJwt: "operatore",
    email: "operatore@qualit.local", fk: "fk_operatore",
    crea: async () => {
      await pool.query(
        "INSERT INTO operatore (id_operatore, email, pw) VALUES (1, 'operatore@qualit.local', ?)", [hashVecchia],
      );
      return 1;
    },
    login: (password) => request(app).post("/operatori/login").send({ email: "operatore@qualit.local", password }),
    tokenPreReset: (id) => firmaTokenSessione({ id, ruolo: "operatore", tokenVersion: 0 }),
    usaToken: (token) => request(app).post("/operatori/me/password").set("authorization", `Bearer ${token}`)
      .send({ currentPassword: NUOVA, newPassword: "Altra!Pass42" }),
  },
];

async function tokenDaOutbox(email) {
  const [o] = await pool.query(
    "SELECT corpo FROM email_outbox WHERE destinatario = ? ORDER BY id_email DESC LIMIT 1", [email],
  );
  return o.corpo.match(/token=([A-Za-z0-9_-]+)/)[1];
}
const sha256 = (s) => createHash("sha256").update(s).digest("hex");

for (const cfg of CASES) {
  describe(`T-09 reset ${cfg.nome} [AC-US01-07]`, () => {
    test(`[S16] ${cfg.nome}: richiesta attivo -> 202, token solo hash in DB, outbox con link, scadenza 1h`, async () => {
      const id = await cfg.crea();
      const res = await request(app).post(`${cfg.base}/password-reset`).send({ email: cfg.email });
      expect(res.status).toBe(202);
      expect(res.body.message).toBeTruthy();
      expect(res.body.codice).toBeUndefined();
      const chiaro = await tokenDaOutbox(cfg.email);
      expect(JSON.stringify(res.body)).not.toContain(chiaro);
      const [t] = await pool.query("SELECT * FROM token_reset_password");
      expect(t.ruolo).toBe(cfg.ruoloDb);
      expect(Number(t[cfg.fk])).toBe(id);
      expect(t.token_hash).toBe(sha256(chiaro));
      expect(t.token_hash).not.toBe(chiaro);
      const entro = new Date(t.data_scadenza).getTime() - Date.now();
      expect(entro).toBeGreaterThan(50 * 60 * 1000);
      expect(entro).toBeLessThanOrEqual(60 * 60 * 1000);
      const [o] = await pool.query("SELECT tipo FROM email_outbox ORDER BY id_email DESC LIMIT 1");
      expect(o.tipo).toBe("reimpostazione_password");
    });

    test(`[S18/S22] ${cfg.nome}: conferma entro validita -> 200 senza JWT; nuova password accede; JWT pre-reset 401`, async () => {
      const id = await cfg.crea();
      const tokenPre = cfg.tokenPreReset(id);
      await request(app).post(`${cfg.base}/password-reset`).send({ email: cfg.email });
      const chiaro = await tokenDaOutbox(cfg.email);
      const res = await request(app).post(`${cfg.base}/password-reset/conferma`)
        .send({ token: chiaro, newPassword: NUOVA });
      expect(res.status).toBe(200);
      expect(res.body.token).toBeUndefined();
      const login = await cfg.login(NUOVA);
      expect(login.status).toBe(200);
      const loginVecchia = await cfg.login(VECCHIA);
      expect(loginVecchia.status).toBe(401);
      const usa = await cfg.usaToken(tokenPre);
      expect(usa.status).toBe(401);
      // Token gia usato -> 410 identico.
      const riuso = await request(app).post(`${cfg.base}/password-reset/conferma`)
        .send({ token: chiaro, newPassword: "Altra!Pass42" });
      expect(riuso.status).toBe(410);
      expect(riuso.body.codice).toBe("LINK_NON_VALIDO");
    });

    test(`[S19] ${cfg.nome}: scaduto/sconosciuto -> 410 LINK_NON_VALIDO, password invariata; policy KO non consuma`, async () => {
      const id = await cfg.crea();
      await creaTokenReset({
        ruoloDb: cfg.ruoloDb, fkCol: cfg.fk, fkId: id, chiaro: "token-scaduto-1",
        dataScadenza: new Date(Date.now() - 1000),
      });
      let res = await request(app).post(`${cfg.base}/password-reset/conferma`)
        .send({ token: "token-scaduto-1", newPassword: NUOVA });
      expect(res.status).toBe(410);
      expect(res.body.codice).toBe("LINK_NON_VALIDO");
      res = await request(app).post(`${cfg.base}/password-reset/conferma`)
        .send({ token: "mai-esistito", newPassword: NUOVA });
      expect(res.status).toBe(410);
      const login = await cfg.login(VECCHIA);
      expect(login.status).toBe(200);

      // Policy KO su token valido: 400 e token NON consumato.
      await pool.query("DELETE FROM token_reset_password");
      await request(app).post(`${cfg.base}/password-reset`).send({ email: cfg.email });
      const chiaro = await tokenDaOutbox(cfg.email);
      res = await request(app).post(`${cfg.base}/password-reset/conferma`)
        .send({ token: chiaro, newPassword: "corta" });
      expect(res.status).toBe(400);
      expect(res.body.codice).toBe("PASSWORD_NON_VALIDA");
      res = await request(app).post(`${cfg.base}/password-reset/conferma`)
        .send({ token: chiaro, newPassword: NUOVA });
      expect(res.status).toBe(200);
    });

    test(`[S20] ${cfg.nome}: seconda richiesta entro 60s -> stessa 202, nessuna emissione, primo link valido`, async () => {
      await cfg.crea();
      const prima = await request(app).post(`${cfg.base}/password-reset`).send({ email: cfg.email });
      const chiaro = await tokenDaOutbox(cfg.email);
      const seconda = await request(app).post(`${cfg.base}/password-reset`).send({ email: cfg.email });
      expect(seconda.status).toBe(202);
      expect(seconda.body).toEqual(prima.body);
      const [n] = await pool.query("SELECT COUNT(*) AS n FROM token_reset_password");
      expect(Number(n.n)).toBe(1);
      const res = await request(app).post(`${cfg.base}/password-reset/conferma`)
        .send({ token: chiaro, newPassword: NUOVA });
      expect(res.status).toBe(200);
    });
  });
}

describe("T-09 reset: casi uniformi e legacy", () => {
  test("[S17] email sconosciuta -> identica 202, zero scritture; malformata -> 400 EMAIL_NON_VALIDA", async () => {
    for (const base of ["/utenti", "/negozi", "/operatori"]) {
      const res = await request(app).post(`${base}/password-reset`).send({ email: "ignota@email.it" });
      expect(res.status).toBe(202);
    }
    const [t] = await pool.query("SELECT COUNT(*) AS n FROM token_reset_password");
    const [o] = await pool.query("SELECT COUNT(*) AS n FROM email_outbox");
    expect(Number(t.n)).toBe(0);
    expect(Number(o.n)).toBe(0);
    const mala = await request(app).post("/utenti/password-reset").send({ email: "non-una-email" });
    expect(mala.status).toBe(400);
    expect(mala.body.codice).toBe("EMAIL_NON_VALIDA");
  });

  test("[S17] account in_attesa -> stessa 202 senza scritture (cittadino)", async () => {
    await pool.query(
      "INSERT INTO utente (nome, cognome, email, pw, stato) VALUES ('Mario','Rossi','attesa.reset@email.it',?,'in_attesa')",
      [hashVecchia],
    );
    const res = await request(app).post("/utenti/password-reset").send({ email: "attesa.reset@email.it" });
    expect(res.status).toBe(202);
    const [t] = await pool.query("SELECT COUNT(*) AS n FROM token_reset_password");
    expect(Number(t.n)).toBe(0);
  });

  test("[S20b] richiesta ammessa oltre cooldown sostituisce e invalida il primo link", async () => {
    const cfg = CASES[0];
    const id = await cfg.crea();
    await creaTokenReset({
      ruoloDb: "cittadino", fkCol: "fk_utente", fkId: id, chiaro: "primo-link-1",
      dataCreazione: new Date(Date.now() - 61_000),
    });
    const res = await request(app).post("/utenti/password-reset").send({ email: cfg.email });
    expect(res.status).toBe(202);
    const vecchio = await request(app).post("/utenti/password-reset/conferma")
      .send({ token: "primo-link-1", newPassword: NUOVA });
    expect(vecchio.status).toBe(410);
    const nuovoChiaro = await tokenDaOutbox(cfg.email);
    const conferma = await request(app).post("/utenti/password-reset/conferma")
      .send({ token: nuovoChiaro, newPassword: NUOVA });
    expect(conferma.status).toBe(200);
  });

  test("[legacy §5.4] reset su pw NULL crea la password: poi login locale e cambio OK", async () => {
    const r = await pool.query(
      "INSERT INTO utente (nome, cognome, email, pw, google_sub, stato) VALUES ('Luca','Verdi','legacy.reset@gmail.com',NULL,'sub-legacy-reset','attivo')",
    );
    await request(app).post("/utenti/password-reset").send({ email: "legacy.reset@gmail.com" });
    const chiaro = await tokenDaOutbox("legacy.reset@gmail.com");
    const res = await request(app).post("/utenti/password-reset/conferma")
      .send({ token: chiaro, newPassword: NUOVA });
    expect(res.status).toBe(200);
    const [u] = await pool.query("SELECT pw FROM utente WHERE id_utente = ?", [Number(r.insertId)]);
    expect(u.pw).not.toBeNull();
    await expect(verifyPassword(NUOVA, u.pw)).resolves.toBe(true);
    const login = await request(app).post("/utenti/login")
      .send({ email: "legacy.reset@gmail.com", password: NUOVA });
    expect(login.status).toBe(200);
    const cambio = await request(app).post("/utenti/me/password")
      .set("authorization", `Bearer ${login.body.token}`)
      .send({ currentPassword: NUOVA, newPassword: "Altra!Pass42" });
    expect(cambio.status).toBe(200);
  });
});
