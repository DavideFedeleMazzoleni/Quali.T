import express from "express";
import negoziRouter from "./routes/negozi.js";
import prodottiRouter from "./routes/prodotti.js";
import utentiRouter from "./routes/utenti.js";
import pool from "./db.js";

const app = express();

app.use(express.json());

app.get("/", (req, res) => {
  res.json({ status: "ok" });
});

// Liveness: il processo risponde senza consultare il database.
app.get("/health/live", (req, res) => {
  res.json({ status: "ok" });
});

// Readiness: segnala 503 solo se il pool non riesce a ottenere una connessione.
app.get("/health/ready", async (req, res) => {
  let conn;
  try {
    conn = await pool.getConnection();
    if (conn.query) await conn.query("SELECT 1");
    return res.json({ status: "ok" });
  } catch {
    return res.status(503).json({
      error: "Database non disponibile.",
      codice: "SERVIZIO_NON_DISPONIBILE",
    });
  } finally {
    if (conn) conn.release();
  }
});

// Una risorsa = un router in src/routes/ (es. src/routes/utenti.js).
app.use("/utenti", utentiRouter);
app.use("/negozi", negoziRouter);
app.use("/prodotti", prodottiRouter);

app.use((req, res) => {
  res.status(404).json({
    error: "Risorsa non trovata.",
    codice: "RISORSA_NON_TROVATA",
  });
});

app.use((err, req, res, next) => {
  console.error(err);
  const status = Number.isInteger(err.status) && err.status >= 400 && err.status < 500
    ? err.status
    : 500;
  res.status(status).json({
    error: status === 500 ? "Errore interno del server" : "Richiesta non valida.",
  });
});

export default app;
