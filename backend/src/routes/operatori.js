import { Router } from "express";
import pool from "../db.js";
import { gestoreCambioPassword } from "../lib/cambio-password.js";
import { normalizzaEmail } from "../lib/validazione.js";
import { loginConPassword, rispondiLogin } from "../lib/login.js";
import { gestoriResetPassword } from "../lib/reset-password.js";

const router = Router();

// US-01 / RF2 / UC-03: login operatore da superficie separata (spec §4.4).
// Account unico singleton (id 1), provisioning manuale: nessun endpoint di
// creazione e nessun GET /operatori/me in US-01.
router.post("/login", async (req, res, next) => {
  const email = normalizzaEmail(req.body?.email);
  const password = typeof req.body?.password === "string" ? req.body.password : "";
  let conn;
  try {
    conn = await pool.getConnection();
    const esito = await loginConPassword(conn, { ruolo: "operatore", email, password });
    return rispondiLogin(res, esito);
  } catch (error) {
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

// US-01 / RF2 / UC-03: cambio password operatore con nuova sessione (S13).
router.post(
  "/me/password",
  ...gestoreCambioPassword({
    ruolo: "operatore", tabella: "operatore", idColonna: "id_operatore",
    statoColonna: "stato_account", conNome: false,
  }),
);

// US-01 / RF2 / UC-03: reset password operatore (spec §6, S16-S20).
const resetOperatore = gestoriResetPassword({
  ruoloJwt: "operatore", ruoloDb: "operatore", tabella: "operatore",
  idColonna: "id_operatore", statoColonna: "stato_account", fkColonna: "fk_operatore",
  conNome: false,
});
router.post("/password-reset", resetOperatore.richiesta);
router.post("/password-reset/conferma", resetOperatore.conferma);

export default router;
