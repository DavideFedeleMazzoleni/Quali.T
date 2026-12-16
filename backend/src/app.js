import express from "express";
import utentiRouter from "./routes/utenti.js";
import { inviaErrore } from "./lib/errori.js";

const app = express();

app.use(express.json());

app.get("/", (req, res) => {
  res.json({ status: "ok" });
});

// Una risorsa = un router in src/routes/ (es. src/routes/utenti.js).
app.use("/utenti", utentiRouter);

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
