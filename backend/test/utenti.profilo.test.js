// US-01 / T-07: GET/PATCH /utenti/me (SP01-SP04, AC-US01-08..11 definitivi).
import request from "supertest";
import app from "./helpers/app.js";
import pool from "./helpers/db.js";
import { firmaTokenSessione } from "../src/lib/sessione.js";

let idUtente, tokenCittadino;
beforeAll(() => { process.env.JWT_SECRET = "test-secret-profilo-us01"; });
afterAll(() => { delete process.env.JWT_SECRET; });

async function cittadino({ stato = "attivo", tv = 0 } = {}) {
  const r = await pool.query(
    "INSERT INTO utente (nome, cognome, email, pw, stato, token_version, telefono, indirizzo, foto, notifiche_offerte, notifiche_email, notifiche_sms) " +
    "VALUES ('Mario','Rossi','profilo@email.it','hash',?,?,?, 'vecchio-indirizzo', NULL, 1, 0, 0)",
    [stato, tv, "0461000000"],
  );
  const id = Number(r.insertId);
  return { id, token: firmaTokenSessione({ id, ruolo: "cittadino", tokenVersion: tv }) };
}

describe("T-07 profilo cittadino [AC-US01-08..11]", () => {
  test("1. [SP01/AC-US01-08] GET -> dati correnti MU-Fig.4, nessun campo escluso", async () => {
    const { token } = await cittadino();
    const res = await request(app).get("/utenti/me").set("authorization", `Bearer ${token}`);
    expect(res.status).toBe(200);
    expect(res.body).toMatchObject({
      nome: "Mario", cognome: "Rossi", email: "profilo@email.it",
      telefono: "0461000000", indirizzo: "vecchio-indirizzo", foto: null,
      notifiche_offerte: true, notifiche_email: false, notifiche_sms: false,
    });
    expect(res.body.id_utente).toBeGreaterThan(0);
    for (const escluso of ["pw", "google_sub", "punti", "stato", "data_verifica_email", "token_version"]) {
      expect(res.body).not.toHaveProperty(escluso);
    }
  });

  test("2. [SP02/AC-US01-09] PATCH multi-campo validi -> 200 rileggibile; null azzera telefono/indirizzo/foto", async () => {
    const { token } = await cittadino();
    const patch = await request(app).patch("/utenti/me").set("authorization", `Bearer ${token}`).send({
      nome: "Luigi", telefono: "+39 0461 123456", indirizzo: " Via Roma 1 ",
      foto: "https://example.com/foto.jpg", notifiche_email: true, notifiche_sms: true,
    });
    expect(patch.status).toBe(200);
    expect(patch.body).toMatchObject({
      nome: "Luigi", telefono: "+39 0461 123456", indirizzo: "Via Roma 1",
      foto: "https://example.com/foto.jpg", notifiche_email: true, notifiche_sms: true,
      email: "profilo@email.it",
    });
    const azzera = await request(app).patch("/utenti/me").set("authorization", `Bearer ${token}`).send({
      telefono: null, indirizzo: null, foto: null,
    });
    expect(azzera.status).toBe(200);
    expect(azzera.body.telefono).toBeNull();
    expect(azzera.body.indirizzo).toBeNull();
    expect(azzera.body.foto).toBeNull();
  });

  test("3. [SP03/AC-US01-10] email presente (anche identica) -> 400 EMAIL_NON_MODIFICABILE atomica", async () => {
    const { id, token } = await cittadino();
    const res = await request(app).patch("/utenti/me").set("authorization", `Bearer ${token}`).send({
      email: "profilo@email.it", nome: "Luigi",
    });
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("EMAIL_NON_MODIFICABILE");
    const [u] = await pool.query("SELECT nome FROM utente WHERE id_utente = ?", [id]);
    expect(u.nome).toBe("Mario");
  });

  test("4. [SP03] validazioni atomiche: nome/telefono/foto/notifiche -> 400, nessuna scrittura", async () => {
    const { id, token } = await cittadino();
    const casi = [
      [{ nome: "Mario123", cognome: "Bianchi" }, "NOME_NON_VALIDO"],
      [{ cognome: null }, "COGNOME_NON_VALIDO"],
      [{ nome: "Luigi", telefono: "abc!" }, "CAMPO_NON_VALIDO"],
      [{ telefono: "  " }, "CAMPO_NON_VALIDO"],
      [{ telefono: "1".repeat(21) }, "CAMPO_NON_VALIDO"],
      [{ indirizzo: "   " }, "CAMPO_NON_VALIDO"],
      [{ foto: "data:image/png;base64,xxx" }, "CAMPO_NON_VALIDO"],
      [{ foto: "../fuori/path.jpg" }, "CAMPO_NON_VALIDO"],
      [{ notifiche_sms: "si" }, "CAMPO_NON_VALIDO"],
      [{ notifiche_offerte: 1 }, "CAMPO_NON_VALIDO"],
    ];
    for (const [body, codice] of casi) {
      const res = await request(app).patch("/utenti/me").set("authorization", `Bearer ${token}`).send(body);
      expect(res.status).toBe(400);
      expect(res.body.codice).toBe(codice);
    }
    const [u] = await pool.query("SELECT nome, cognome, telefono FROM utente WHERE id_utente = ?", [id]);
    expect(u).toMatchObject({ nome: "Mario", cognome: "Rossi", telefono: "0461000000" });
  });

  test("5. [SP03] campi sconosciuti/esclusi ignorati; nessun campo aggiornabile -> 400 CAMPO_OBBLIGATORIO", async () => {
    const { token } = await cittadino();
    let res = await request(app).patch("/utenti/me").set("authorization", `Bearer ${token}`)
      .send({ sconosciuto: 1, pw: "tentativo", punti: 999 });
    expect(res.status).toBe(400);
    expect(res.body.codice).toBe("CAMPO_OBBLIGATORIO");
    res = await request(app).patch("/utenti/me").set("authorization", `Bearer ${token}`)
      .send({ sconosciuto: 1, telefono: "0461999999" });
    expect(res.status).toBe(200);
    expect(res.body.telefono).toBe("0461999999");
    expect(res.body).not.toHaveProperty("pw");
    expect(res.body).not.toHaveProperty("punti");
  });

  test("6. [SP04/AC-US01-11] token negoziante/operatore -> 403; senza token -> 401", async () => {
    const rn = await pool.query(
      "INSERT INTO negozio (nome, email, pw, tipo) VALUES ('N','profilo.neg@email.it','hash','permanente')",
    );
    const tokenNeg = firmaTokenSessione({ id: Number(rn.insertId), ruolo: "negoziante", tokenVersion: 0 });
    await pool.query("INSERT INTO operatore (id_operatore, email, pw) VALUES (1,'operatore@qualit.local','hash-op')");
    const tokenOp = firmaTokenSessione({ id: 1, ruolo: "operatore", tokenVersion: 0 });
    for (const t of [tokenNeg, tokenOp]) {
      const res = await request(app).get("/utenti/me").set("authorization", `Bearer ${t}`);
      expect(res.status).toBe(403);
      expect(res.body.codice).toBe("RUOLO_NON_AUTORIZZATO");
    }
    const res = await request(app).get("/utenti/me");
    expect(res.status).toBe(401);
    expect(res.body.codice).toBe("NON_AUTENTICATO");
  });

  test("7. account non attivo -> codici distinti (in_attesa 403 EMAIL_NON_CONFERMATA, sospeso ACCOUNT_SOSPESO)", async () => {
    let c = await cittadino({ stato: "in_attesa" });
    // email uguale: la seconda insert collide, usa email diversa via update diretto
    let res = await request(app).get("/utenti/me").set("authorization", `Bearer ${c.token}`);
    expect(res.status).toBe(403);
    expect(res.body.codice).toBe("EMAIL_NON_CONFERMATA");
    await pool.query("UPDATE utente SET stato = 'sospeso' WHERE id_utente = ?", [c.id]);
    res = await request(app).patch("/utenti/me").set("authorization", `Bearer ${c.token}`).send({ nome: "Luigi" });
    expect(res.status).toBe(403);
    expect(res.body.codice).toBe("ACCOUNT_SOSPESO");
  });
});
