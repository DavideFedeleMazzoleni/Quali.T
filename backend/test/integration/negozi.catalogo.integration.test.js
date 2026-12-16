import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import jwt from "jsonwebtoken";
import request from "supertest";
import { afterAll, beforeAll, test } from "@jest/globals";
import app from "../../src/app.js";
import { hashPassword } from "../../src/auth/password.js";
import pool from "../../src/db.js";

const emailTest = `integration-${randomUUID()}@example.test`;
let idNegozio;
let token;
let idProdotto;

beforeAll(async () => {
  const conn = await pool.getConnection();
  try {
    const result = await conn.query(
      `INSERT INTO negozio
         (nome, email, pw, tipo, stato_account)
       VALUES (?, ?, ?, 'permanente', 'attivo')`,
      ["Negozio integrazione", emailTest, await hashPassword("TestIntegrativo!4820")],
    );
    idNegozio = Number(result.insertId);
  } finally {
    conn.release();
  }
  token = jwt.sign(
    { role: "negoziante" },
    process.env.JWT_SECRET,
    { subject: String(idNegozio), expiresIn: "1h" },
  );
});

afterAll(async () => {
  const conn = await pool.getConnection();
  try {
    if (idNegozio) {
      await conn.query("DELETE FROM negozio WHERE id_negozio = ?", [idNegozio]);
    }
  } finally {
    conn.release();
    await pool.end();
  }
});

test("persists and lists a product through the authenticated API and qualit_test", async () => {
  const creation = await request(app)
    .post("/prodotti")
    .set("authorization", `Bearer ${token}`)
    .send({
      nome: "Prodotto di integrazione",
      prezzo: 3.5,
      quantita: 4,
    });

  assert.equal(creation.status, 201);
  idProdotto = creation.body.id_prodotto;

  const listing = await request(app)
    .get("/prodotti")
    .set("authorization", `Bearer ${token}`);

  assert.equal(listing.status, 200);
  assert.ok(listing.body.some((prodotto) =>
    prodotto.id_prodotto === idProdotto &&
    prodotto.nome === "Prodotto di integrazione"
  ));
});
