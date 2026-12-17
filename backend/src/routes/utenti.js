import { Router } from "express";
import pool from "../db.js";
import { inviaErrore } from "../lib/errori.js";
import { accodaVerificaEmail } from "../lib/outbox.js";
import { hashPassword, validaPassword } from "../lib/password.js";
import { generaToken, hashToken } from "../lib/token.js";
import { clientIds, verificaIdToken } from "../lib/google.js";
import { authenticateRuolo } from "../auth/authenticate.js";
import { gestoreCambioPassword } from "../lib/cambio-password.js";
import { loginConPassword, rispondiLogin } from "../lib/login.js";
import { gestoriResetPassword } from "../lib/reset-password.js";
import { creaSessione } from "../lib/sessione.js";
import {
  normalizzaEmail,
  validaAnagrafica,
  validaEmail,
  validaProfilo,
  validaRegistrazione,
} from "../lib/validazione.js";

const router = Router();

// US-01 / RF2 / UC-03: login cittadino email/password (spec §4.1, §3).
// Campi assenti ricondotti al 401 generico; stati distinti solo dopo
// credenziali corrette (helper lib/login.js).
router.post("/login", async (req, res) => {
  const email = normalizzaEmail(req.body?.email);
  const password = typeof req.body?.password === "string" ? req.body.password : "";
  let conn;
  try {
    conn = await pool.getConnection();
    const esito = await loginConPassword(conn, { ruolo: "cittadino", email, password });
    return rispondiLogin(res, esito);
  } catch (err) {
    console.error("POST /utenti/login errore", err?.code ?? err?.errno ?? "sconosciuto");
    return inviaErrore(res, "ERRORE_INTERNO");
  } finally {
    if (conn) conn.release();
  }
});

// US-02 / RF4 / UC-04: registrazione cittadino con password (AC-US02-01..04).
// Body JSON: { "nome", "cognome", "email", "password" } (la colonna DB resta `pw`).
// L'account nasce `in_attesa` con token di verifica e voce outbox, in un'unica
// transazione: nessun JWT, nessun segreto nella risposta (spec §4.2, S21).
router.post("/", async (req, res) => {
  const esito = validaRegistrazione(req.body);
  if (esito.errore) {
    return inviaErrore(res, esito.errore.codice, { error: esito.errore.messaggio });
  }
  const { nome, cognome, email, password } = esito.valori;

  let conn;
  let inTransazione = false;
  try {
    // Hash fuori dalla transazione: CPU-bound, non tenere la connessione.
    const hash = await hashPassword(password);

    conn = await pool.getConnection();
    await conn.beginTransaction();
    inTransazione = true;

    const risultato = await conn.query(
      "INSERT INTO utente (nome, cognome, email, pw, stato) VALUES (?, ?, ?, ?, 'in_attesa')",
      [nome, cognome, email, hash],
    );
    const idUtente = Number(risultato.insertId);

    // Un solo token attivo per utente: invalida gli eventuali precedenti.
    await conn.query(
      "UPDATE token_verifica_email SET data_utilizzo = NOW() " +
        "WHERE fk_utente = ? AND data_utilizzo IS NULL",
      [idUtente],
    );
    const token = generaToken();
    await conn.query(
      "INSERT INTO token_verifica_email (fk_utente, token_hash, data_creazione, data_scadenza) " +
        "VALUES (?, ?, NOW(), DATE_ADD(NOW(), INTERVAL 24 HOUR))",
      [idUtente, token.hash],
    );

    try {
      await accodaVerificaEmail(conn, {
        utente: { id_utente: idUtente, email },
        token,
      });
    } catch (errOutbox) {
      errOutbox.tipo = "outbox";
      throw errOutbox;
    }

    await conn.commit();
    inTransazione = false;

    return res.status(201).json({
      id_utente: idUtente,
      nome,
      cognome,
      email,
      stato: "in_attesa",
    });
  } catch (err) {
    if (conn && inTransazione) {
      try {
        await conn.rollback();
      } catch {
        // La connessione verra' rilasciata/comunque scartata dal pool.
      }
    }
    const duplicata =
      err &&
      (err.code === "ER_DUP_ENTRY" ||
        err.errno === 1062 ||
        /uk_utente_(email|google_sub)/.test(err.sqlMessage ?? ""));
    if (duplicata) {
      return inviaErrore(res, "EMAIL_GIA_REGISTRATA");
    }
    if (err?.tipo === "outbox") {
      // Solo codice/errno: i parametri SQL possono contenere il token (outbox).
      console.error("POST /utenti errore outbox", err.code ?? err.errno ?? "sconosciuto");
      return inviaErrore(res, "SERVIZIO_EMAIL_NON_DISPONIBILE");
    }
    console.error("POST /utenti errore", err?.code ?? err?.errno ?? "sconosciuto");
    return inviaErrore(res, "ERRORE_INTERNO");
  } finally {
    if (conn) conn.release();
  }
});

// US-02 / CH-ACC-08: finestra di cooldown reinvio da env, fallback 60s.
function leggiAttesaReinvioSecondi() {
  const raw = process.env.REINVIO_ATTESA_SECONDI;
  if (raw === undefined || String(raw).trim() === "") return 60;
  const n = Number(raw);
  if (!Number.isFinite(n) || n < 0) return 60;
  return Math.floor(n);
}

const MESSAGGIO_REINVIO =
  "Se l'indirizzo e' registrato e non ancora verificato, riceverai una nuova email.";

// US-02 / RF4 / UC-04: conferma email con token monouso (AC-US02-04, S09-S12).
router.post("/verifica-email", async (req, res) => {
  const token = req.body?.token;
  if (typeof token !== "string" || token === "") {
    return inviaErrore(res, "TOKEN_OBBLIGATORIO");
  }

  let conn;
  let inTransazione = false;
  try {
    conn = await pool.getConnection();
    await conn.beginTransaction();
    inTransazione = true;

    const righe = await conn.query(
      "SELECT t.id_token, t.data_utilizzo, t.data_scadenza, u.id_utente AS fk_utente, u.email " +
        "FROM token_verifica_email t JOIN utente u ON u.id_utente = t.fk_utente " +
        "WHERE t.token_hash = ? FOR UPDATE",
      [hashToken(token)],
    );
    const riga = Array.isArray(righe) ? righe[0] : null;
    const scaduto =
      !riga || new Date(riga.data_scadenza).getTime() <= Date.now();

    if (!riga || riga.data_utilizzo != null || scaduto) {
      await conn.rollback();
      inTransazione = false;
      // Stesso messaggio per ignoto, scaduto e gia' usato (spec §4.3).
      return inviaErrore(res, "LINK_NON_VALIDO");
    }

    await conn.query(
      "UPDATE token_verifica_email SET data_utilizzo = NOW() WHERE id_token = ?",
      [riga.id_token],
    );
    await conn.query(
      "UPDATE utente SET stato = 'attivo', data_verifica_email = NOW() WHERE id_utente = ?",
      [riga.fk_utente],
    );
    await conn.commit();
    inTransazione = false;

    return res.status(200).json({ email: riga.email, stato: "attivo" });
  } catch (err) {
    if (conn && inTransazione) {
      try {
        await conn.rollback();
      } catch {
        // Rilascio in finally.
      }
    }
    console.error("POST /utenti/verifica-email errore", err?.code ?? err?.errno ?? "sconosciuto");
    return inviaErrore(res, "ERRORE_INTERNO");
  } finally {
    if (conn) conn.release();
  }
});

// US-02 / RF4 / UC-04: reinvio link di verifica con cooldown (AC-US02-04, S13-S14).
router.post("/verifica-email/reinvio", async (req, res) => {
  const emailRaw = req.body?.email;
  if (typeof emailRaw !== "string") {
    return inviaErrore(res, "CAMPO_OBBLIGATORIO", { error: "email obbligatoria" });
  }
  const email = normalizzaEmail(emailRaw);
  if (!validaEmail(email)) {
    return inviaErrore(res, "EMAIL_NON_VALIDA");
  }

  const rispostaGenerica = () => res.status(202).json({ message: MESSAGGIO_REINVIO });

  let conn;
  let inTransazione = false;
  try {
    conn = await pool.getConnection();
    await conn.beginTransaction();
    inTransazione = true;

    const righe = await conn.query(
      "SELECT id_utente, stato, pw, google_sub FROM utente WHERE email = ? FOR UPDATE",
      [email],
    );
    const utente = Array.isArray(righe) ? righe[0] : null;

    // Email sconosciuta, account attivo o solo Google: 202 generico, nessuna scrittura.
    if (!utente || utente.stato !== "in_attesa" || (utente.google_sub && !utente.pw)) {
      await conn.rollback();
      inTransazione = false;
      return rispostaGenerica();
    }

    const attesa = leggiAttesaReinvioSecondi();
    if (attesa > 0) {
      const ultimi = await conn.query(
        "SELECT data_creazione FROM token_verifica_email WHERE fk_utente = ? " +
          "ORDER BY id_token DESC LIMIT 1",
        [utente.id_utente],
      );
      const ultimo = Array.isArray(ultimi) ? ultimi[0] : null;
      if (ultimo && Date.now() - new Date(ultimo.data_creazione).getTime() < attesa * 1000) {
        await conn.rollback();
        inTransazione = false;
        return inviaErrore(res, "TROPPE_RICHIESTE");
      }
    }

    await conn.query(
      "UPDATE token_verifica_email SET data_utilizzo = NOW() " +
        "WHERE fk_utente = ? AND data_utilizzo IS NULL",
      [utente.id_utente],
    );
    const token = generaToken();
    await conn.query(
      "INSERT INTO token_verifica_email (fk_utente, token_hash, data_creazione, data_scadenza) " +
        "VALUES (?, ?, NOW(), DATE_ADD(NOW(), INTERVAL 24 HOUR))",
      [utente.id_utente, token.hash],
    );

    try {
      await accodaVerificaEmail(conn, {
        utente: { id_utente: utente.id_utente, email },
        token,
      });
    } catch (errOutbox) {
      errOutbox.tipo = "outbox";
      throw errOutbox;
    }

    await conn.commit();
    inTransazione = false;
    return rispostaGenerica();
  } catch (err) {
    if (conn && inTransazione) {
      try {
        await conn.rollback();
      } catch {
        // Rilascio in finally.
      }
    }
    if (err?.tipo === "outbox") {
      console.error("POST /utenti/verifica-email/reinvio errore outbox", err.code ?? err.errno ?? "sconosciuto");
      return inviaErrore(res, "SERVIZIO_EMAIL_NON_DISPONIBILE");
    }
    console.error("POST /utenti/verifica-email/reinvio errore", err?.code ?? err?.errno ?? "sconosciuto");
    return inviaErrore(res, "ERRORE_INTERNO");
  } finally {
    if (conn) conn.release();
  }
});

// US-02 / RF4 / UC-04 + US-01 CH-ACC-19: registrazione Google con password
// locale obbligatoria (AC-US02-05 contratto aggiornato §9.1, S07c).
// Ordine§9.1: (1) password presente; (2) verifica identita' Google;
// (3) policy con contesto email/nome/cognome; (4) INSERT con hash pw.
// Nessun collegamento automatico a una email gia' presente (409).
router.post("/google", async (req, res) => {
  const password = req.body?.password;
  if (typeof password !== "string" || password === "") {
    return inviaErrore(res, "CAMPO_OBBLIGATORIO", { error: "password obbligatoria" });
  }
  const idToken = req.body?.id_token;
  if (typeof idToken !== "string" || idToken === "") {
    return inviaErrore(res, "ID_TOKEN_OBBLIGATORIO");
  }

  let info;
  try {
    info = await verificaIdToken(idToken, { clientIds: clientIds() });
  } catch (err) {
    if (err?.tipo === "non_disponibile") {
      console.error("POST /utenti/google servizio non disponibile", err.code ?? "sconosciuto");
      return inviaErrore(res, "SERVIZIO_GOOGLE_NON_DISPONIBILE");
    }
    return inviaErrore(res, err?.codice ?? "IDENTITA_GOOGLE_NON_VALIDA");
  }

  const email = normalizzaEmail(info.email);
  const nome = info.givenName;
  const cognome = info.familyName;
  if (!validaAnagrafica(nome) || !validaAnagrafica(cognome)) {
    return inviaErrore(res, "DATI_GOOGLE_INSUFFICIENTI");
  }

  const errorePassword = validaPassword(password, { email, nome, cognome });
  if (errorePassword) {
    return inviaErrore(res, errorePassword.codice, { error: errorePassword.messaggio });
  }

  let conn;
  try {
    const hash = await hashPassword(password);
    conn = await pool.getConnection();
    const risultato = await conn.query(
      "INSERT INTO utente (nome, cognome, email, pw, google_sub, stato, data_verifica_email) " +
        "VALUES (?, ?, ?, ?, ?, 'attivo', NOW())",
      [nome, cognome, email, hash, info.sub],
    );
    return res.status(201).json({
      id_utente: Number(risultato.insertId),
      nome,
      cognome,
      email,
      stato: "attivo",
    });
  } catch (err) {
    const duplicata =
      err &&
      (err.code === "ER_DUP_ENTRY" ||
        err.errno === 1062 ||
        /uk_utente_(email|google_sub)/.test(err.sqlMessage ?? ""));
    if (duplicata) {
      return inviaErrore(res, "ACCOUNT_GIA_ESISTENTE");
    }
    console.error("POST /utenti/google errore", err?.code ?? err?.errno ?? "sconosciuto");
    return inviaErrore(res, "ERRORE_INTERNO");
  } finally {
    if (conn) conn.release();
  }
});

// US-01 / RF2 / UC-03: login Google cittadino con collegamento condizionato
// (spec §4.3). Ordine: sub gia collegato -> login; email verificata su
// solo-password attivo -> collegamento in transazione; stati non attivi ->
// 403 distinti senza collegare; sub diverso -> 401; inesistente -> 403
// REGISTRAZIONE_NECESSARIA. La creazione non avviene mai dal login.
router.post("/google/login", async (req, res) => {
  const idToken = req.body?.id_token;
  if (typeof idToken !== "string" || idToken === "") {
    return inviaErrore(res, "ID_TOKEN_OBBLIGATORIO");
  }

  let info;
  try {
    info = await verificaIdToken(idToken, {
      clientIds: clientIds(),
      richiediAnagrafica: false,
    });
  } catch (err) {
    if (err?.tipo === "non_disponibile") {
      console.error("POST /utenti/google/login servizio non disponibile", err.code ?? "sconosciuto");
      return inviaErrore(res, "SERVIZIO_GOOGLE_NON_DISPONIBILE");
    }
    return inviaErrore(res, err?.codice ?? "IDENTITA_GOOGLE_NON_VALIDA");
  }

  const email = normalizzaEmail(info.email);
  let conn;
  let inTransazione = false;
  try {
    conn = await pool.getConnection();
    await conn.beginTransaction();
    inTransazione = true;

    const perSub = await conn.query(
      "SELECT id_utente, email, stato, token_version FROM utente WHERE google_sub = ? FOR UPDATE",
      [info.sub],
    );
    const collegato = Array.isArray(perSub) ? perSub[0] : null;

    const rispondiStato = (account) => {
      if (account.stato === "sospeso") return inviaErrore(res, "ACCOUNT_SOSPESO");
      if (account.stato === "in_attesa") return inviaErrore(res, "EMAIL_NON_CONFERMATA");
      return null;
    };

    if (collegato) {
      const erroreStato = rispondiStato(collegato);
      await conn.commit();
      inTransazione = false;
      if (erroreStato) return undefined;
      return res.status(200).json(creaSessione({
        id: Number(collegato.id_utente), ruolo: "cittadino",
        email: collegato.email, tokenVersion: Number(collegato.token_version ?? 0),
      }));
    }

    const perEmail = await conn.query(
      "SELECT id_utente, email, pw, google_sub, stato, token_version FROM utente WHERE email = ? FOR UPDATE",
      [email],
    );
    const account = Array.isArray(perEmail) ? perEmail[0] : null;

    if (!account) {
      await conn.rollback();
      inTransazione = false;
      return inviaErrore(res, "REGISTRAZIONE_NECESSARIA");
    }
    if (account.google_sub) {
      // Sub diverso da quello presentato (quello uguale e' gestito sopra).
      await conn.rollback();
      inTransazione = false;
      return inviaErrore(res, "CREDENZIALI_NON_VALIDE");
    }
    const erroreStato = rispondiStato(account);
    if (erroreStato) {
      await conn.rollback();
      inTransazione = false;
      return undefined;
    }
    // Collegamento condizionato: solo-password attivo (pw impostata).
    if (account.pw == null) {
      await conn.rollback();
      inTransazione = false;
      return inviaErrore(res, "CREDENZIALI_NON_VALIDE");
    }
    await conn.query("UPDATE utente SET google_sub = ? WHERE id_utente = ?", [info.sub, account.id_utente]);
    const sessione = creaSessione({
      id: Number(account.id_utente), ruolo: "cittadino",
      email: account.email, tokenVersion: Number(account.token_version ?? 0),
    });
    await conn.commit();
    inTransazione = false;
    return res.status(200).json(sessione);
  } catch (err) {
    if (conn && inTransazione) {
      try { await conn.rollback(); } catch { /* rilascio in finally */ }
    }
    console.error("POST /utenti/google/login errore", err?.code ?? err?.errno ?? "sconosciuto");
    return inviaErrore(res, "ERRORE_INTERNO");
  } finally {
    if (conn) conn.release();
  }
});

// US-01 / RF4 / UC-03: profilo cittadino MU-Fig.4 (spec §7.6, SP01-SP04).
// In lettura solo i campi di §7.6; mai esposti pw/google_sub/punti/stato/
// data_verifica_email/token_version. Account non attivo: codici distinti §3.
function profiloDaRiga(r) {
  const bool = (v) => v === true || Number(v) === 1;
  return {
    id_utente: Number(r.id_utente),
    nome: r.nome,
    cognome: r.cognome,
    email: r.email,
    telefono: r.telefono ?? null,
    indirizzo: r.indirizzo ?? null,
    foto: r.foto ?? null,
    notifiche_offerte: bool(r.notifiche_offerte),
    notifiche_email: bool(r.notifiche_email),
    notifiche_sms: bool(r.notifiche_sms),
  };
}

function statoNonAttivo(req, res) {
  if (req.auth.stato === "attivo") return false;
  if (req.auth.stato === "in_attesa") inviaErrore(res, "EMAIL_NON_CONFERMATA");
  else inviaErrore(res, "ACCOUNT_SOSPESO");
  return true;
}

const COLONNE_PROFILO =
  "id_utente, nome, cognome, email, telefono, indirizzo, foto, " +
  "notifiche_offerte, notifiche_email, notifiche_sms";

router.get("/me", authenticateRuolo(["cittadino"]), async (req, res) => {
  if (statoNonAttivo(req, res)) return undefined;
  let conn;
  try {
    conn = await pool.getConnection();
    const righe = await conn.query(
      `SELECT ${COLONNE_PROFILO} FROM utente WHERE id_utente = ?`, [req.auth.idUtente],
    );
    const riga = Array.isArray(righe) ? righe[0] : null;
    if (!riga) return inviaErrore(res, "NON_AUTENTICATO");
    return res.status(200).json(profiloDaRiga(riga));
  } catch (err) {
    console.error("GET /utenti/me errore", err?.code ?? err?.errno ?? "sconosciuto");
    return inviaErrore(res, "ERRORE_INTERNO");
  } finally {
    if (conn) conn.release();
  }
});

// US-01 / RF2 / UC-03: cambio password cittadino con nuova sessione (S13).
router.post(
  "/me/password",
  ...gestoreCambioPassword({
    ruolo: "cittadino", tabella: "utente", idColonna: "id_utente",
    statoColonna: "stato", conCognome: true,
  }),
);

router.patch("/me", authenticateRuolo(["cittadino"]), async (req, res) => {
  if (statoNonAttivo(req, res)) return undefined;
  // Email fissa: la sua sola presenza (anche identica) e' un 400 atomico.
  if (req.body && typeof req.body === "object"
    && Object.prototype.hasOwnProperty.call(req.body, "email")) {
    return inviaErrore(res, "EMAIL_NON_MODIFICABILE");
  }
  const esito = validaProfilo(req.body);
  if (esito.errore) {
    return inviaErrore(res, esito.errore.codice, { error: esito.errore.messaggio });
  }
  let conn;
  try {
    conn = await pool.getConnection();
    const righe = await conn.query(
      `SELECT ${COLONNE_PROFILO} FROM utente WHERE id_utente = ?`, [req.auth.idUtente],
    );
    const attuale = Array.isArray(righe) ? righe[0] : null;
    if (!attuale) return inviaErrore(res, "NON_AUTENTICATO");
    // Validazione completa prima della scrittura: PATCH atomica (SP03).
    const unione = { ...attuale, ...esito.valori };
    const boolDb = (v) => (v === true || Number(v) === 1 ? 1 : 0);
    await conn.query(
      "UPDATE utente SET nome = ?, cognome = ?, telefono = ?, indirizzo = ?, foto = ?, " +
        "notifiche_offerte = ?, notifiche_email = ?, notifiche_sms = ? WHERE id_utente = ?",
      [
        unione.nome, unione.cognome, unione.telefono ?? null, unione.indirizzo ?? null,
        unione.foto ?? null, boolDb(unione.notifiche_offerte), boolDb(unione.notifiche_email),
        boolDb(unione.notifiche_sms), req.auth.idUtente,
      ],
    );
    const aggiornate = await conn.query(
      `SELECT ${COLONNE_PROFILO} FROM utente WHERE id_utente = ?`, [req.auth.idUtente],
    );
    return res.status(200).json(profiloDaRiga(aggiornate[0]));
  } catch (err) {
    console.error("PATCH /utenti/me errore", err?.code ?? err?.errno ?? "sconosciuto");
    return inviaErrore(res, "ERRORE_INTERNO");
  } finally {
    if (conn) conn.release();
  }
});

// US-01 / RF2 / UC-03: reset password cittadino (spec §6, S16-S20).
const resetCittadino = gestoriResetPassword({
  ruoloJwt: "cittadino", ruoloDb: "cittadino", tabella: "utente",
  idColonna: "id_utente", statoColonna: "stato", fkColonna: "fk_utente", conCognome: true,
});
router.post("/password-reset", resetCittadino.richiesta);
router.post("/password-reset/conferma", resetCittadino.conferma);

// US-02 / T-10 (CH-ACC-12): i PATCH pubblici storici sono rimossi perche'
// scrivevano `pw` in chiaro senza autenticazione. La modifica del profilo
// (con cambio password autenticato) appartiene a US-01. Regressione 404 in
// test/utenti.patch-rimossi.test.js.

export default router;
