import express from "express";
import negoziRouter from "./routes/negozi.js";
import utentiRouter from "./routes/utenti.js";

const app = express();

app.use(express.json());

app.get("/", (req, res) => {
  res.json({ status: "ok" });
});

// Una risorsa = un router in src/routes/ (es. src/routes/utenti.js).
app.use("/utenti", utentiRouter);
app.use("/negozi", negoziRouter);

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
