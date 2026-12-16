import pool from "../db.js";

export async function attachNegozioContext(req, res, next) {
  let conn;

  try {
    conn = await pool.getConnection();
    const rows = await conn.query(
      `SELECT id_negozio, nome, email, telefono, tipo, stato_account
       FROM negozio
       WHERE id_negozio = ?`,
      [req.auth.idNegozio],
    );

    if (rows.length === 0) {
      return res.status(404).json({ error: "Negozio non trovato." });
    }

    req.negozio = rows[0];
    return next();
  } catch (error) {
    return next(error);
  } finally {
    if (conn) conn.release();
  }
}
