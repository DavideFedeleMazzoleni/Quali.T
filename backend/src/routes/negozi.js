import { Router } from "express";
import jwt from "jsonwebtoken";
import { authenticate } from "../auth/authenticate.js";
import { hashPassword, validaPassword, verifyPassword } from "../lib/password.js";
import pool from "../db.js";
import { serializzaProdotto } from "../negozi/catalogo.js";
import {
  distanzaKmSql,
  leggiOrigine,
  leggiPaginazione,
  leggiRaggio,
  parametriDistanza,
  risolviOrigine,
} from "../negozi/geographic-search.js";
import { attachNegozioContext } from "../negozi/negozio-context.js";
import { GeocodingError, geocodificaIndirizzo } from "../negozi/geocoding.js";
import {
  validateAggiornamento,
  validateRegistrazione,
} from "../negozi/negozio.validation.js";

const router = Router();

function normalizzaPosizione(posizione, coordinate) {
  return {
    via: posizione.via.trim().replace(/\s+/g, " "),
    civico: posizione.civico.trim(),
    comune: posizione.comune.trim().replace(/\s+/g, " "),
    cap: posizione.cap,
    latitudine: coordinate.latitudine,
    longitudine: coordinate.longitudine,
    orari: posizione.orari,
  };
}

// AC-US06-03: ogni posizione viene geocodificata dal server prima di
// qualunque scrittura; se il provider fallisce la registrazione si ferma.
async function geocodificaPosizioni(posizioni) {
  const geocodificate = [];
  for (const posizione of posizioni) {
    const coordinate = await geocodificaIndirizzo({
      via: posizione.via.trim(),
      civico: posizione.civico.trim(),
      comune: posizione.comune.trim(),
      cap: posizione.cap,
    });
    geocodificate.push(normalizzaPosizione(posizione, coordinate));
  }
  return geocodificate;
}

function rispondiErroreGeocoding(res, error) {
  const status = error.code === "GEOCODING_UNAVAILABLE" ? 503 : 422;
  return res.status(status).json({ error: error.message });
}

// Distingue il conflitto email da quello sull'indirizzo (AC-US06-02).
// Restituisce true se ha già risposto al client.
function rispondiConflittoDuplicato(error, res) {
  if (error.code !== "ER_DUP_ENTRY" && error.errno !== 1062) {
    return false;
  }
  const dettaglio = `${error.sqlMessage ?? ""} ${error.message ?? ""}`;
  if (/uk_negozio_email/i.test(dettaglio)) {
    res.status(409).json({ error: "Email gia registrata per un negozio." });
    return true;
  }
  if (/uk_pos_indirizzo|indirizzo/i.test(dettaglio)) {
    res.status(409).json({ error: "Indirizzo gia registrato per un altro negozio." });
    return true;
  }
  return false;
}

async function inserisciPosizioni(conn, idNegozio, posizioni) {
  for (const posizione of posizioni) {
    const result = await conn.query(
      `INSERT INTO pos (via, civico, comune, cap, latitudine, longitudine)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [
        posizione.via,
        posizione.civico,
        posizione.comune,
        posizione.cap,
        posizione.latitudine,
        posizione.longitudine,
      ],
    );
    const idPosizione = Number(result.insertId);

    await conn.query(
      "INSERT INTO pos_neg (fk_pos, fk_negozio) VALUES (?, ?)",
      [idPosizione, idNegozio],
    );

    for (const orario of posizione.orari) {
      await conn.query(
        `INSERT INTO orario_gior (g_set, ora_aper, ora_chius, fk_pos)
         VALUES (?, ?, ?, ?)`,
        [orario.g_set, orario.ora_aper, orario.ora_chius, idPosizione],
      );
    }
  }
}

async function leggiNegozio(conn, idNegozio) {
  const negozi = await conn.query(
    `SELECT id_negozio, nome, email, telefono, tipo, stato_account
     FROM negozio
     WHERE id_negozio = ?`,
    [idNegozio],
  );

  if (negozi.length === 0) {
    return null;
  }

  // The join returns one row per opening hour; rebuild one object per position.
  const posizioni = await conn.query(
    `SELECT p.id_pos, p.via, p.civico, p.comune, p.cap, p.latitudine, p.longitudine,
            o.g_set, o.ora_aper, o.ora_chius
     FROM pos_neg pn
     JOIN pos p ON p.id_pos = pn.fk_pos
     LEFT JOIN orario_gior o ON o.fk_pos = p.id_pos
     WHERE pn.fk_negozio = ?
     ORDER BY p.id_pos, FIELD(o.g_set, 'lun', 'mar', 'mer', 'gio', 'ven', 'sab', 'dom')`,
    [idNegozio],
  );

  const posizioniById = new Map();
  for (const row of posizioni) {
    if (!posizioniById.has(row.id_pos)) {
      posizioniById.set(row.id_pos, {
        id_pos: Number(row.id_pos),
        via: row.via,
        civico: row.civico,
        comune: row.comune,
        cap: row.cap,
        latitudine: row.latitudine == null ? null : Number(row.latitudine),
        longitudine: row.longitudine == null ? null : Number(row.longitudine),
        orari: [],
      });
    }

    if (row.g_set) {
      posizioniById.get(row.id_pos).orari.push({
        g_set: row.g_set,
        ora_aper: row.ora_aper,
        ora_chius: row.ora_chius,
      });
    }
  }

  return {
    ...negozi[0],
    id_negozio: Number(negozi[0].id_negozio),
    posizioni: [...posizioniById.values()],
  };
}

// US-06 / RF1, RF2 / UC-03: accesso del negozio con JWT di ruolo (1 ora).
router.post("/login", async (req, res, next) => {
  const email = typeof req.body?.email === "string"
    ? req.body.email.trim().toLowerCase()
    : "";
  const password = typeof req.body?.password === "string" ? req.body.password : "";

  if (!email || !password) {
    return res.status(401).json({ error: "Credenziali non valide." });
  }
  if (!process.env.JWT_SECRET) {
    return next(new Error("La variabile JWT_SECRET non è configurata."));
  }

  let conn;
  try {
    conn = await pool.getConnection();
    const rows = await conn.query(
      `SELECT id_negozio, email, pw, stato_account
       FROM negozio
       WHERE email = ?`,
      [email],
    );
    const negozio = rows[0];
    const credenzialiValide = Boolean(negozio)
      && negozio.stato_account === "attivo"
      && await verifyPassword(password, negozio.pw);

    // Errore generico identico per email sconosciuta, password errata o
    // account non ancora attivo: non rivela quale dato sia sbagliato.
    if (!credenzialiValide) {
      return res.status(401).json({ error: "Credenziali non valide." });
    }

    const token = jwt.sign(
      { role: "negoziante" },
      process.env.JWT_SECRET,
      { subject: String(negozio.id_negozio), expiresIn: "1h" },
    );
    return res.json({ token, email: negozio.email });
  } catch (error) {
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

router.post("/", async (req, res, next) => {
  const validationError = validateRegistrazione(req.body);
  if (validationError) {
    return res.status(400).json({ error: validationError });
  }

  let posizioniGeocodificate;
  try {
    posizioniGeocodificate = await geocodificaPosizioni(req.body.posizioni);
  } catch (error) {
    if (error instanceof GeocodingError) {
      return rispondiErroreGeocoding(res, error);
    }
    return next(error);
  }

  let conn;
  try {
    conn = await pool.getConnection();
    // Keep the shop and all its positions and hours in one atomic operation.
    await conn.beginTransaction();

    const { nome, email, password, telefono = null, tipo } = req.body;
    const hashedPassword = await hashPassword(password);
    const result = await conn.query(
      `INSERT INTO negozio (nome, email, pw, telefono, tipo)
       VALUES (?, ?, ?, ?, ?)`,
      [nome.trim(), email.trim().toLowerCase(), hashedPassword, telefono, tipo],
    );

    const idNegozio = Number(result.insertId);
    await inserisciPosizioni(conn, idNegozio, posizioniGeocodificate);
    const negozio = await leggiNegozio(conn, idNegozio);
    await conn.commit();

    return res.status(201).json(negozio);
  } catch (error) {
    if (conn) {
      await conn.rollback();
    }
    if (rispondiConflittoDuplicato(error, res)) {
      return undefined;
    }
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

router.get("/me", authenticate, attachNegozioContext, async (req, res, next) => {
  let conn;
  try {
    conn = await pool.getConnection();
    const negozio = await leggiNegozio(conn, req.negozio.id_negozio);
    return res.json(negozio);
  } catch (error) {
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

router.put("/me", authenticate, attachNegozioContext, async (req, res, next) => {
  const validationError = validateAggiornamento(req.body);
  if (validationError) {
    return res.status(400).json({ error: validationError });
  }

  let posizioniGeocodificate;
  try {
    posizioniGeocodificate = await geocodificaPosizioni(req.body.posizioni);
  } catch (error) {
    if (error instanceof GeocodingError) {
      return rispondiErroreGeocoding(res, error);
    }
    return next(error);
  }

  let conn;
  try {
    conn = await pool.getConnection();
    // Replace the profile and its complete position set atomically.
    await conn.beginTransaction();

    await conn.query(
      `UPDATE negozio
       SET nome = ?, telefono = ?, tipo = ?
       WHERE id_negozio = ?`,
      [
        req.body.nome.trim(),
        req.body.telefono ?? null,
        req.body.tipo,
        req.negozio.id_negozio,
      ],
    );

    const oldPositions = await conn.query(
      "SELECT fk_pos FROM pos_neg WHERE fk_negozio = ?",
      [req.negozio.id_negozio],
    );
    await conn.query("DELETE FROM pos_neg WHERE fk_negozio = ?", [
      req.negozio.id_negozio,
    ]);

    // Positions may be shared, so remove only those no other shop references.
    for (const row of oldPositions) {
      await conn.query(
        `DELETE FROM pos
         WHERE id_pos = ?
           AND NOT EXISTS (
             SELECT 1 FROM pos_neg WHERE fk_pos = ?
           )`,
        [row.fk_pos, row.fk_pos],
      );
    }

    await inserisciPosizioni(conn, req.negozio.id_negozio, posizioniGeocodificate);
    const negozio = await leggiNegozio(conn, req.negozio.id_negozio);
    await conn.commit();

    return res.json(negozio);
  } catch (error) {
    if (conn) {
      await conn.rollback();
    }
    if (rispondiConflittoDuplicato(error, res)) {
      return undefined;
    }
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

// US-06 / RF2 / UC-03: cambio password del negozio autenticato.
router.post("/me/password", authenticate, async (req, res, next) => {
  const currentPassword = req.body?.currentPassword;
  const newPassword = req.body?.newPassword;
  if (
    typeof currentPassword !== "string" || !currentPassword
    || typeof newPassword !== "string" || newPassword.length < 8
  ) {
    return res.status(400).json({
      error: "Password attuale e nuova password (minimo 8 caratteri) sono obbligatorie.",
    });
  }

  let conn;
  try {
    conn = await pool.getConnection();
    const rows = await conn.query(
      `SELECT pw, email, nome, stato_account
       FROM negozio
       WHERE id_negozio = ?`,
      [req.auth.idNegozio],
    );
    const negozio = rows[0];
    const passwordCorretta = Boolean(negozio)
      && negozio.stato_account === "attivo"
      && await verifyPassword(currentPassword, negozio.pw);
    if (!passwordCorretta) {
      return res.status(401).json({ error: "Credenziali non valide." });
    }

    // D14: stessa policy ASVS dei cittadini (CH-ACC-07 via lib/password.js)
    // anche al cambio password del negoziante.
    const errorePassword = validaPassword(newPassword, {
      email: negozio.email,
      nome: negozio.nome,
    });
    if (errorePassword) {
      return res.status(400).json({ error: errorePassword.messaggio });
    }

    const hashedPassword = await hashPassword(newPassword);
    await conn.query(
      "UPDATE negozio SET pw = ? WHERE id_negozio = ?",
      [hashedPassword, req.auth.idNegozio],
    );
    return res.status(204).end();
  } catch (error) {
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

// US-06 / RF9 / UC-01: ricerca negozi per coordinate GPS o indirizzo.
// La posizione dell'utente è elaborata solo in memoria per la richiesta
// e non viene mai persistita (RNF12).
router.get("/ricerca", async (req, res, next) => {
  const origineInput = leggiOrigine(req.query);
  if (origineInput.error) {
    return res.status(400).json({ error: origineInput.error });
  }
  const origineRisolta = await risolviOrigine(req.query);
  if (origineRisolta.error) {
    return res.status(origineRisolta.status ?? 400).json({ error: origineRisolta.error });
  }
  const origine = origineRisolta.origine;
  if (!origine) {
    return res.status(400).json({
      error: "Indica latitudine e longitudine oppure un indirizzo.",
    });
  }

  const raggio = leggiRaggio(req.query, 10);
  if (raggio.error) {
    return res.status(400).json({ error: raggio.error });
  }
  const paginazione = leggiPaginazione(req.query, 50);
  if (paginazione.error) {
    return res.status(400).json({ error: paginazione.error });
  }

  const nearestPosition = `(SELECT p2.id_pos
      FROM pos_neg pn2
      JOIN pos p2 ON p2.id_pos = pn2.fk_pos
      WHERE pn2.fk_negozio = n.id_negozio
        AND p2.latitudine IS NOT NULL AND p2.longitudine IS NOT NULL
      ORDER BY ${distanzaKmSql("p2")}, p2.id_pos
      LIMIT 1)`;

  let conn;
  try {
    conn = await pool.getConnection();
    const rows = await conn.query(
      `SELECT n.id_negozio, n.nome, n.telefono, n.tipo,
              p.id_pos, p.via, p.civico, p.comune, p.cap, p.latitudine, p.longitudine,
              o.g_set, o.ora_aper, o.ora_chius,
              ${distanzaKmSql("p")} AS distanza_km
       FROM negozio n
       JOIN pos p ON p.id_pos = ${nearestPosition}
       LEFT JOIN orario_gior o ON o.fk_pos = p.id_pos
       WHERE n.stato_account = 'attivo'
       HAVING distanza_km <= ?
       ORDER BY distanza_km, n.id_negozio, p.id_pos
       LIMIT ? OFFSET ?`,
      [
        ...parametriDistanza(origine),
        ...parametriDistanza(origine),
        raggio.raggioKm,
        paginazione.limit,
        paginazione.offset,
      ],
    );

    // Una riga per orario: ricompone un oggetto negozio per posizione più vicina.
    const perNegozio = new Map();
    for (const row of rows) {
      if (!perNegozio.has(row.id_negozio)) {
        perNegozio.set(row.id_negozio, {
          id_negozio: Number(row.id_negozio),
          nome: row.nome,
          telefono: row.telefono,
          tipo: row.tipo,
          distanza_km: Number(Number(row.distanza_km).toFixed(2)),
          posizione: {
            id_pos: Number(row.id_pos),
            via: row.via,
            civico: row.civico,
            comune: row.comune,
            cap: row.cap,
            latitudine: row.latitudine == null ? null : Number(row.latitudine),
            longitudine: row.longitudine == null ? null : Number(row.longitudine),
            orari: [],
          },
        });
      }
      if (row.g_set) {
        perNegozio.get(row.id_negozio).posizione.orari.push({
          g_set: row.g_set,
          ora_aper: row.ora_aper,
          ora_chius: row.ora_chius,
        });
      }
    }
    return res.json([...perNegozio.values()]);
  } catch (error) {
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

// US-06 / RF6, RF9 / UC-01: scheda pubblica del negozio (solo prodotti
// pubblicati; l'email del negozio non viene esposta).
router.get("/:id", async (req, res, next) => {
  const idNegozio = Number(req.params.id);
  if (!Number.isSafeInteger(idNegozio) || idNegozio < 1) {
    return res.status(400).json({ error: "id negozio non valido." });
  }

  let conn;
  try {
    conn = await pool.getConnection();
    const negozio = await leggiNegozio(conn, idNegozio);
    if (!negozio || negozio.stato_account !== "attivo") {
      return res.status(404).json({ error: "Negozio non trovato." });
    }

    const rows = await conn.query(
      `SELECT id_prodotto, fk_negozio, nome, categoria, prezzo, quantita,
              allergeni, tag, pubblicato
       FROM prodotto
       WHERE fk_negozio = ? AND pubblicato = TRUE
       ORDER BY nome, id_prodotto`,
      [idNegozio],
    );

    const { email: _email, ...profiloPubblico } = negozio;
    return res.json({
      ...profiloPubblico,
      prodotti: rows.map(serializzaProdotto),
    });
  } catch (error) {
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

export default router;
