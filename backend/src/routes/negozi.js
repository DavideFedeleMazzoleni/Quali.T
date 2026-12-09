import { Router } from "express";
import { authenticate } from "../auth/authenticate.js";
import { hashPassword } from "../auth/password.js";
import pool from "../db.js";
import { attachNegozioContext } from "../negozi/negozio-context.js";
import {
  validateAggiornamento,
  validateRegistrazione,
} from "../negozi/negozio.validation.js";

const router = Router();

async function inserisciPosizioni(conn, idNegozio, posizioni) {
  for (const posizione of posizioni) {
    const result = await conn.query(
      "INSERT INTO pos (via, cap) VALUES (?, ?)",
      [posizione.via.trim(), posizione.cap],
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
    `SELECT id_negozio, nome, email, telefono, tipo
     FROM negozio
     WHERE id_negozio = ?`,
    [idNegozio],
  );

  if (negozi.length === 0) {
    return null;
  }

  // The join returns one row per opening hour; rebuild one object per position.
  const posizioni = await conn.query(
    `SELECT p.id_pos, p.via, p.cap, o.g_set, o.ora_aper, o.ora_chius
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
        cap: row.cap,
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

router.post("/", async (req, res, next) => {
  const validationError = validateRegistrazione(req.body);
  if (validationError) {
    return res.status(400).json({ error: validationError });
  }

  let conn;
  try {
    conn = await pool.getConnection();
    // Keep the shop and all its positions and hours in one atomic operation.
    await conn.beginTransaction();

    const { nome, email, pw, telefono = null, tipo, posizioni } = req.body;
    const hashedPassword = await hashPassword(pw);
    const result = await conn.query(
      `INSERT INTO negozio (nome, email, pw, telefono, tipo)
       VALUES (?, ?, ?, ?, ?)`,
      [nome.trim(), email.trim().toLowerCase(), hashedPassword, telefono, tipo],
    );

    const idNegozio = Number(result.insertId);
    await inserisciPosizioni(conn, idNegozio, posizioni);
    const negozio = await leggiNegozio(conn, idNegozio);
    await conn.commit();

    return res.status(201).json(negozio);
  } catch (error) {
    if (conn) {
      await conn.rollback();
    }
    if (error.code === "ER_DUP_ENTRY" || error.errno === 1062) {
      const dettaglio = `${error.sqlMessage ?? ""} ${error.message ?? ""}`;
      if (/uk_negozio_email/i.test(dettaglio)) {
        return res.status(409).json({ error: "Email gia registrata per un negozio." });
      }
      // Indice indirizzo: uk_pos_via_cap (schema) / uk_pos_indirizzo (mock test).
      if (/uk_pos_indirizzo|uk_pos_via_cap|indirizzo/i.test(dettaglio)) {
        return res.status(409).json({ error: "Indirizzo gia registrato per un altro negozio." });
      }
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

    await inserisciPosizioni(conn, req.negozio.id_negozio, req.body.posizioni);
    const negozio = await leggiNegozio(conn, req.negozio.id_negozio);
    await conn.commit();

    return res.json(negozio);
  } catch (error) {
    if (conn) {
      await conn.rollback();
    }
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

export default router;
