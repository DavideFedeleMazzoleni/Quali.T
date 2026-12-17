import express from "express";
import negoziRouter from "./routes/negozi.js";
import operatoriRouter from "./routes/operatori.js";
import prodottiRouter from "./routes/prodotti.js";
import utentiRouter from "./routes/utenti.js";
import { inviaErrore } from "./lib/errori.js";
import pool from "./db.js";

const app = express();

app.use(express.json());

app.get("/", (req, res) => {
  res.json({ status: "ok" });
});

// US-06: liveness senza accesso al database.
app.get("/health/live", (req, res) => {
  res.json({ status: "ok" });
});

// US-06: readiness; 503 stabile solo se il pool non ottiene una connessione.
app.get("/health/ready", async (req, res) => {
  let conn;
  try {
    conn = await pool.getConnection();
    if (conn.query) await conn.query("SELECT 1");
    return res.json({ status: "ok" });
  } catch {
    return inviaErrore(res, "SERVIZIO_NON_DISPONIBILE");
  } finally {
    if (conn) conn.release();
  }
});

// Una risorsa = un router in src/routes/ (es. src/routes/utenti.js).
app.use("/utenti", utentiRouter);
app.use("/negozi", negoziRouter);
app.use("/operatori", operatoriRouter);
app.use("/prodotti", prodottiRouter);

// US-02 / T-02: rotte sconosciute -> 404 JSON (mai HTML di default di Express).
app.use((req, res) => {
  inviaErrore(res, "NON_TROVATO");
});

// US-02 / T-02: error handler finale JSON. JSON malformato -> 400, payload
// troppo grande -> 413, qualsiasi altro errore -> 500 senza dettagli interni.
// eslint-disable-next-line no-unused-vars -- la firma a 4 argomenti e' richiesta da Express
app.use((err, req, res, next) => {
  if (res.headersSent) return;
  if (err?.type === "entity.parse.failed") {
    return inviaErrore(res, "RICHIESTA_NON_VALIDA");
  }
  if (err?.type === "entity.too.large" || err?.status === 413) {
    return inviaErrore(res, "RICHIESTA_TROPPO_GRANDE");
  }
  console.error(err);
  return inviaErrore(res, "ERRORE_INTERNO");
});

export default app;
