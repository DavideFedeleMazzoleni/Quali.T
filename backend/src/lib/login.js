// US-01 / RF2 / UC-03: login email/password comune ai tre ruoli (spec §3).
// Ordine§3: prima le credenziali (esito generico non_valide), poi lo stato
// (email_non_confermata solo cittadino in_attesa, sospeso per qualsiasi
// ruolo) — mai un JWT per account non attivi. Tabella/colonne provengono
// da mappe chiuse interne, mai da input utente; la query resta parametrizzata.
import { inviaErrore } from "./errori.js";
import { creaSessione } from "./sessione.js";
import { verifyPassword } from "./password.js";

const SUPERFICI = {
  cittadino: { tabella: "utente", id: "id_utente", stato: "stato", inAttesaDistinta: true },
  negoziante: { tabella: "negozio", id: "id_negozio", stato: "stato_account", inAttesaDistinta: false },
  operatore: { tabella: "operatore", id: "id_operatore", stato: "stato_account", inAttesaDistinta: false },
};

// Restituisce { tipo: "ok", sessione } | { tipo: "non_valide" } |
// { tipo: "email_non_confermata" } | { tipo: "sospeso" }.
export async function loginConPassword(conn, { ruolo, email, password }) {
  if (!process.env.JWT_SECRET) {
    throw new Error("La variabile JWT_SECRET non è configurata.");
  }
  const cfg = SUPERFICI[ruolo];
  const righe = await conn.query(
    `SELECT ${cfg.id} AS id, email, pw, ${cfg.stato} AS stato_account, token_version ` +
      `FROM ${cfg.tabella} WHERE email = ?`,
    [email],
  );
  const account = Array.isArray(righe) ? righe[0] : null;

  const credenzialiOk =
    Boolean(account) &&
    account.pw != null &&
    (await verifyPassword(password, account.pw));
  if (!credenzialiOk) return { tipo: "non_valide" };

  if (account.stato_account === "sospeso") return { tipo: "sospeso" };
  if (account.stato_account === "in_attesa" && cfg.inAttesaDistinta) {
    return { tipo: "email_non_confermata" };
  }
  if (account.stato_account !== "attivo") return { tipo: "non_valide" };

  return {
    tipo: "ok",
    sessione: creaSessione({
      // `id` e' l'alias della SELECT; il fallback copre i mock US-06 esistenti.
      id: Number(account.id ?? account[cfg.id]),
      ruolo,
      email: account.email,
      tokenVersion: Number(account.token_version ?? 0),
    }),
  };
}

// Traduce l'esito in risposta HTTP con i codici stabili §4.5.
export function rispondiLogin(res, esito) {
  if (esito.tipo === "ok") return res.status(200).json(esito.sessione);
  if (esito.tipo === "sospeso") return inviaErrore(res, "ACCOUNT_SOSPESO");
  if (esito.tipo === "email_non_confermata") return inviaErrore(res, "EMAIL_NON_CONFERMATA");
  return inviaErrore(res, "CREDENZIALI_NON_VALIDE");
}
