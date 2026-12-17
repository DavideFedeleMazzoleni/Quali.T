// US-01 / RF2 / UC-03: middleware di autenticazione comune per ruolo.
// Generalizza il vecchio controllo solo-negoziante (US-06): verifica firma,
// ruolo ammesso (con precedenza sul controllo tv), esistenza dell'account e
// claim `tv` contro `token_version` corrente. Token legacy senza `tv` sono
// trattati come tv=0 (spec §2.4, scenario S25). JWT_SECRET assente => errore
// interno via next(err) (mai bypass). Lo stato dell'account viene esposto in
// req.auth.stato: sono gli handler US-01 a tradurlo nei codici distinti §3.
import jwt from "jsonwebtoken";
import pool from "../db.js";
import { inviaErrore } from "../lib/errori.js";

// Tabella/colonna id/stato per ruolo JWT. `negozio` e' il ruolo DB del reset.
const TABELLE = {
  cittadino: { tabella: "utente", id: "id_utente", stato: "stato AS stato_account" },
  negoziante: { tabella: "negozio", id: "id_negozio", stato: "stato_account" },
  operatore: { tabella: "operatore", id: "id_operatore", stato: "stato_account" },
};

export function authenticateRuolo(ruoliAmmessi) {
  const ammessi = new Set(ruoliAmmessi);
  return async function middleware(req, res, next) {
    const authorization = req.get("authorization") ?? "";
    const [scheme, token, ...extra] = authorization.split(" ");

    if (scheme !== "Bearer" || !token || extra.length > 0) {
      return inviaErrore(res, "NON_AUTENTICATO");
    }

    const secret = process.env.JWT_SECRET;
    if (!secret) {
      return next(new Error("La variabile JWT_SECRET non è configurata."));
    }

    let claims;
    try {
      claims = jwt.verify(token, secret, { algorithms: ["HS256"] });
    } catch (error) {
      if (
        error.name === "JsonWebTokenError" ||
        error.name === "TokenExpiredError" ||
        error.name === "NotBeforeError"
      ) {
        return inviaErrore(res, "NON_AUTENTICATO");
      }
      return next(error);
    }

    // Il ruolo precede la verifica tv: un token di altro ruolo non rivela
    // nulla sullo stato dell'account altrui (spec §2.2 p.2).
    if (!ammessi.has(claims?.role)) {
      return inviaErrore(res, "RUOLO_NON_AUTORIZZATO");
    }

    const id = Number(claims.sub);
    if (!Number.isSafeInteger(id) || id < 1) {
      return inviaErrore(res, "NON_AUTENTICATO");
    }
    // tv assente => legacy = 0 (§2.4); tv presente non intero => 401.
    const tvToken = claims.tv === undefined ? 0 : claims.tv;
    if (!Number.isSafeInteger(tvToken) || tvToken < 0) {
      return inviaErrore(res, "NON_AUTENTICATO");
    }

    const cfg = TABELLE[claims.role];
    let conn;
    try {
      conn = await pool.getConnection();
      const righe = await conn.query(
        `SELECT ${cfg.id} AS id, token_version, ${cfg.stato} FROM ${cfg.tabella} WHERE ${cfg.id} = ?`,
        [id],
      );
      const account = Array.isArray(righe) ? righe[0] : null;
      if (!account || tvToken !== Number(account.token_version ?? 0)) {
        return inviaErrore(res, "NON_AUTENTICATO");
      }
      req.auth = {
        id,
        sub: id,
        role: claims.role,
        tokenVersion: Number(account.token_version ?? 0),
        stato: account.stato_account ?? null,
        // Retrocompatibilita' US-06: le rotte negozio leggono idNegozio.
        ...(claims.role === "negoziante" ? { idNegozio: id } : {}),
        ...(claims.role === "cittadino" ? { idUtente: id } : {}),
        ...(claims.role === "operatore" ? { idOperatore: id } : {}),
      };
      return next();
    } catch (error) {
      return next(error);
    } finally {
      if (conn) conn.release();
    }
  };
}

// Alias con il nome alternativo previsto dal piano (T-03).
export const requireRuolo = authenticateRuolo;

// US-06: wrapper storico per il solo negoziante (path /negozi* e /prodotti*).
export const authenticate = authenticateRuolo(["negoziante"]);
