import { Router } from "express";
import { parse as parseCsv } from "csv-parse/sync";
import multer from "multer";
import { authenticate } from "../auth/authenticate.js";
import pool from "../db.js";
import { serializzaProdotto } from "../negozi/catalogo.js";
import { attachNegozioContext } from "../negozi/negozio-context.js";
import { creaLimiteRichieste } from "../middleware/rate-limit.js";
import {
  distanzaKmSql,
  leggiOrigine,
  leggiPaginazione,
  leggiRaggio,
  parametriDistanza,
  risolviOrigine,
} from "../negozi/geographic-search.js";
import {
  validateImportazione,
  validateProdotto,
} from "../negozi/catalogo.validation.js";

const router = Router();
const caricaFile = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: 2 * 1024 * 1024,
    files: 1,
    fields: 0,
    parts: 1,
    fieldNameSize: 100,
  },
});
const limitaRicercaPubblica = creaLimiteRichieste({
  maxRichieste: 60,
  finestraMs: 60 * 1000,
  prefisso: "prodotti-pubblici",
});

const campiImportazione = {
  name: "nome",
  nome: "nome",
  category: "categoria",
  categoria: "categoria",
  price: "prezzo",
  prezzo: "prezzo",
  quantity: "quantita",
  quantita: "quantita",
  stock: "quantita",
  allergens: "allergeni",
  allergeni: "allergeni",
  tags: "tag",
  tag: "tag",
  published: "pubblicato",
  pubblicato: "pubblicato",
};

function normalizzaRigaImportata(riga) {
  const prodotto = {};
  for (const [intestazione, valore] of Object.entries(riga)) {
    const campo = campiImportazione[intestazione.trim().toLowerCase()];
    if (campo) prodotto[campo] = valore;
  }
  if (typeof prodotto.tag === "string") {
    const tags = prodotto.tag.trim();
    try {
      prodotto.tag = tags.startsWith("[")
        ? JSON.parse(tags)
        : tags.split(/[|;]/).map((tag) => tag.trim()).filter(Boolean);
    } catch {
      prodotto.tag = tags.split(/[|;]/).map((tag) => tag.trim()).filter(Boolean);
    }
  }
  if (typeof prodotto.pubblicato === "string") {
    const pubblicato = prodotto.pubblicato.trim().toLowerCase();
    if (["true", "1", "si", "sì"].includes(pubblicato)) {
      prodotto.pubblicato = true;
    } else if (["false", "0", "no"].includes(pubblicato)) {
      prodotto.pubblicato = false;
    }
  }
  return prodotto;
}

function leggiFileImportato(file) {
  const nome = file.originalname.toLowerCase();
  const contenuto = file.buffer.toString("utf8");
  if (nome.endsWith(".json")) {
    const dati = JSON.parse(contenuto);
    const righe = Array.isArray(dati) ? dati : dati?.prodotti;
    if (!Array.isArray(righe)) {
      throw new Error("Il JSON deve contenere una lista di prodotti.");
    }
    return righe.map(normalizzaRigaImportata);
  }
  if (!nome.endsWith(".csv")) {
    throw new Error("Il file deve avere estensione .csv o .json.");
  }
  return parseCsv(contenuto, {
    bom: true,
    columns: true,
    delimiter: [",", ";"],
    max_record_size: 10_000,
    skip_empty_lines: true,
    trim: true,
  }).map(normalizzaRigaImportata);
}

async function leggiProdotto(conn, idProdotto, idNegozio) {
  const rows = await conn.query(
    `SELECT id_prodotto, fk_negozio, nome, categoria, prezzo, quantita,
            allergeni, tag, pubblicato
     FROM prodotto
     WHERE id_prodotto = ? AND fk_negozio = ?`,
    [idProdotto, idNegozio],
  );
  return rows[0] ? serializzaProdotto(rows[0]) : null;
}

async function inserisciProdotto(conn, idNegozio, prodotto) {
  const result = await conn.query(
    `INSERT INTO prodotto
       (fk_negozio, nome, categoria, prezzo, quantita, allergeni, tag, pubblicato)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    [
      idNegozio,
      prodotto.nome,
      prodotto.categoria,
      prodotto.prezzo,
      prodotto.quantita,
      prodotto.allergeni,
      JSON.stringify(prodotto.tag),
      prodotto.pubblicato,
    ],
  );
  return Number(result.insertId);
}

router.get("/pubblici", limitaRicercaPubblica, async (req, res, next) => {
  const origineInput = leggiOrigine(req.query);
  if (origineInput.error) {
    return res.status(400).json({ error: origineInput.error });
  }
  const origineRisolta = await risolviOrigine(req.query);
  if (origineRisolta.error) {
    return res.status(origineRisolta.status ?? 400).json({ error: origineRisolta.error });
  }
  const origine = origineRisolta.origine;

  const paginazione = leggiPaginazione(req.query);
  if (paginazione.error) {
    return res.status(400).json({ error: paginazione.error });
  }
  const raggio = leggiRaggio(req.query);
  if (raggio.error || (raggio.raggioKm !== null && !origine)) {
    return res.status(400).json({
      error: raggio.error || "Per filtrare per raggio devi indicare coordinate o indirizzo.",
    });
  }

  const nome = req.query.nome;
  const allergeni = req.query.allergeni;
  const tag = req.query.tag;
  if (
    (nome !== undefined && (typeof nome !== "string" || nome.trim().length > 100)) ||
    (allergeni !== undefined &&
      (typeof allergeni !== "string" || allergeni.trim().length > 100)) ||
    (tag !== undefined && (typeof tag !== "string" || tag.trim().length > 50))
  ) {
    return res.status(400).json({
      error: "nome e allergeni devono contenere al massimo 100 caratteri; tag al massimo 50.",
    });
  }
  let negozioId = null;
  if (req.query.negozio_id !== undefined) {
    negozioId = Number(req.query.negozio_id);
    if (!Number.isSafeInteger(negozioId) || negozioId < 1) {
      return res.status(400).json({ error: "negozio_id non valido." });
    }
  }

  let conn;
  try {
    conn = await pool.getConnection();
    const condizioni = [
      "p.pubblicato = TRUE",
      "n.stato_account = 'attivo'",
    ];
    const filterParams = [];
    if (nome?.trim()) {
      condizioni.push("p.nome LIKE ?");
      filterParams.push(`%${nome.trim()}%`);
    }
    if (allergeni?.trim()) {
      condizioni.push("p.allergeni LIKE ?");
      filterParams.push(`%${allergeni.trim()}%`);
    }
    if (tag?.trim()) {
      condizioni.push("JSON_CONTAINS(p.tag, JSON_QUOTE(?))");
      filterParams.push(tag.trim().toLowerCase());
    }
    if (negozioId !== null) {
      condizioni.push("n.id_negozio = ?");
      filterParams.push(negozioId);
    }

    const distanzaSelect = origine
      ? `, ${distanzaKmSql("posizione")} AS distanza_km`
      : "";
    const nearestPosition = origine
      ? `(SELECT p2.id_pos
          FROM pos_neg pn2
          JOIN pos p2 ON p2.id_pos = pn2.fk_pos
          WHERE pn2.fk_negozio = n.id_negozio
            AND p2.latitudine IS NOT NULL AND p2.longitudine IS NOT NULL
          ORDER BY ${distanzaKmSql("p2")}, p2.id_pos
          LIMIT 1)`
      : `(SELECT MIN(p2.id_pos)
          FROM pos_neg pn2
          JOIN pos p2 ON p2.id_pos = pn2.fk_pos
          WHERE pn2.fk_negozio = n.id_negozio)`;
    const joinPosition = origine
      ? `JOIN pos posizione ON posizione.id_pos = ${nearestPosition}`
      : `LEFT JOIN pos posizione ON posizione.id_pos = ${nearestPosition}`;
    const having = raggio.raggioKm === null ? "" : "HAVING distanza_km <= ?";
    const params = [];
    if (origine) {
      params.push(...parametriDistanza(origine), ...parametriDistanza(origine));
    }
    params.push(...filterParams);
    if (raggio.raggioKm !== null) params.push(raggio.raggioKm);
    params.push(paginazione.limit, paginazione.offset);
    const rows = await conn.query(
      `SELECT p.id_prodotto, p.fk_negozio, p.nome, p.categoria, p.prezzo,
              p.quantita, p.allergeni, p.tag, p.pubblicato,
              n.nome AS negozio_nome, posizione.via AS negozio_via,
              posizione.civico AS negozio_civico, posizione.comune AS negozio_comune,
              posizione.cap AS negozio_cap, posizione.latitudine AS negozio_latitudine,
              posizione.longitudine AS negozio_longitudine${distanzaSelect},
              p.aggiornato_il
       FROM prodotto p
       JOIN negozio n ON n.id_negozio = p.fk_negozio
       ${joinPosition}
       WHERE ${condizioni.join(" AND ")}
       ${having}
       ORDER BY ${origine ? "distanza_km ASC," : ""} p.aggiornato_il DESC, p.id_prodotto DESC
       LIMIT ? OFFSET ?`,
      params,
    );
    return res.json(rows.map((row) => ({
      ...serializzaProdotto(row),
      ...(row.distanza_km !== undefined
        ? { distanza_km: Number(Number(row.distanza_km).toFixed(2)) }
        : {}),
      negozio: {
        id_negozio: Number(row.fk_negozio),
        nome: row.negozio_nome,
        posizione: row.negozio_via === null ? null : {
          via: row.negozio_via,
          civico: row.negozio_civico,
          comune: row.negozio_comune,
          cap: row.negozio_cap,
          latitudine: Number(row.negozio_latitudine),
          longitudine: Number(row.negozio_longitudine),
        },
      },
    })));
  } catch (error) {
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

router.use(authenticate, attachNegozioContext);

router.get("/", async (req, res, next) => {
  let conn;
  try {
    conn = await pool.getConnection();
    const rows = await conn.query(
      `SELECT id_prodotto, fk_negozio, nome, categoria, prezzo, quantita,
              allergeni, tag, pubblicato
       FROM prodotto
       WHERE fk_negozio = ?
       ORDER BY nome, id_prodotto`,
      [req.negozio.id_negozio],
    );
    return res.json(rows.map(serializzaProdotto));
  } catch (error) {
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

router.post("/importa", caricaFile.single("file"), async (req, res, next) => {
  let prodottiInput = req.body?.prodotti;
  if (req.file) {
    try {
      prodottiInput = leggiFileImportato(req.file);
    } catch (error) {
      return res.status(400).json({ error: `File non valido: ${error.message}` });
    }
  } else if (req.is("multipart/form-data")) {
    return res.status(400).json({ error: "Allega il file nel campo 'file'." });
  }

  const validation = validateImportazione({ prodotti: prodottiInput });
  if (validation.error) {
    return res.status(400).json({
      error: validation.error,
      ...(validation.errori ? { errori: validation.errori } : {}),
    });
  }

  let conn;
  try {
    conn = await pool.getConnection();
    await conn.beginTransaction();
    const values = validation.prodotti.map(() => "(?, ?, ?, ?, ?, ?, ?, ?)").join(", ");
    const params = validation.prodotti.flatMap((prodotto) => [
      req.negozio.id_negozio,
      prodotto.nome,
      prodotto.categoria,
      prodotto.prezzo,
      prodotto.quantita,
      prodotto.allergeni,
      JSON.stringify(prodotto.tag),
      prodotto.pubblicato,
    ]);
    await conn.query(
      `INSERT INTO prodotto
         (fk_negozio, nome, categoria, prezzo, quantita, allergeni, tag, pubblicato)
       VALUES ${values}`,
      params,
    );
    await conn.commit();

    return res.status(201).json({
      prodotti: validation.prodotti.length,
      rifiutati: validation.errori.length,
      errori: validation.errori,
    });
  } catch (error) {
    if (conn) await conn.rollback();
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

router.post("/", async (req, res, next) => {
  const validation = validateProdotto(req.body);
  if (validation.error) {
    return res.status(400).json({ error: validation.error });
  }

  let conn;
  try {
    conn = await pool.getConnection();
    const idProdotto = await inserisciProdotto(
      conn,
      req.negozio.id_negozio,
      validation.prodotto,
    );
    const prodotto = await leggiProdotto(conn, idProdotto, req.negozio.id_negozio);
    return res.status(201).json(prodotto);
  } catch (error) {
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

router.patch("/:id", async (req, res, next) => {
  const idProdotto = Number(req.params.id);
  if (!Number.isSafeInteger(idProdotto) || idProdotto < 1) {
    return res.status(400).json({ error: "id prodotto non valido." });
  }
  const campiConsentiti = new Set([
    "nome",
    "categoria",
    "prezzo",
    "quantita",
    "allergeni",
    "tag",
    "pubblicato",
  ]);
  if (
    !req.body ||
    typeof req.body !== "object" ||
    Array.isArray(req.body) ||
    Object.keys(req.body).length === 0 ||
    Object.keys(req.body).some((campo) => !campiConsentiti.has(campo))
  ) {
    return res.status(400).json({ error: "Indica almeno un campo prodotto valido da aggiornare." });
  }

  let conn;
  try {
    conn = await pool.getConnection();
    const esistente = await leggiProdotto(conn, idProdotto, req.negozio.id_negozio);
    if (!esistente) {
      return res.status(404).json({ error: "Prodotto non trovato." });
    }
    const validation = validateProdotto({ ...esistente, ...req.body });
    if (validation.error) {
      return res.status(400).json({ error: validation.error });
    }

    const prodotto = validation.prodotto;
    await conn.query(
      `UPDATE prodotto
       SET nome = ?, categoria = ?, prezzo = ?, quantita = ?, allergeni = ?,
           tag = ?, pubblicato = ?
       WHERE id_prodotto = ? AND fk_negozio = ?`,
      [
        prodotto.nome,
        prodotto.categoria,
        prodotto.prezzo,
        prodotto.quantita,
        prodotto.allergeni,
        JSON.stringify(prodotto.tag),
        prodotto.pubblicato,
        idProdotto,
        req.negozio.id_negozio,
      ],
    );
    return res.json(await leggiProdotto(conn, idProdotto, req.negozio.id_negozio));
  } catch (error) {
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

router.put("/:id", async (req, res, next) => {
  const idProdotto = Number(req.params.id);
  if (!Number.isSafeInteger(idProdotto) || idProdotto < 1) {
    return res.status(400).json({ error: "id prodotto non valido." });
  }
  const validation = validateProdotto(req.body, { completo: true });
  if (validation.error) {
    return res.status(400).json({ error: validation.error });
  }

  let conn;
  try {
    conn = await pool.getConnection();
    const esistente = await leggiProdotto(conn, idProdotto, req.negozio.id_negozio);
    if (!esistente) {
      return res.status(404).json({ error: "Prodotto non trovato." });
    }
    const prodotto = validation.prodotto;
    await conn.query(
      `UPDATE prodotto
       SET nome = ?, categoria = ?, prezzo = ?, quantita = ?, allergeni = ?,
           tag = ?, pubblicato = ?
       WHERE id_prodotto = ? AND fk_negozio = ?`,
      [
        prodotto.nome,
        prodotto.categoria,
        prodotto.prezzo,
        prodotto.quantita,
        prodotto.allergeni,
        JSON.stringify(prodotto.tag),
        prodotto.pubblicato,
        idProdotto,
        req.negozio.id_negozio,
      ],
    );
    return res.json(await leggiProdotto(conn, idProdotto, req.negozio.id_negozio));
  } catch (error) {
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

router.delete("/:id", async (req, res, next) => {
  const idProdotto = Number(req.params.id);
  if (!Number.isSafeInteger(idProdotto) || idProdotto < 1) {
    return res.status(400).json({ error: "id prodotto non valido." });
  }

  let conn;
  try {
    conn = await pool.getConnection();
    const result = await conn.query(
      "DELETE FROM prodotto WHERE id_prodotto = ? AND fk_negozio = ?",
      [idProdotto, req.negozio.id_negozio],
    );
    if (result.affectedRows === 0) {
      return res.status(404).json({ error: "Prodotto non trovato." });
    }
    return res.status(204).end();
  } catch (error) {
    return next(error);
  } finally {
    if (conn) conn.release();
  }
});

export default router;
