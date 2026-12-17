import assert from "node:assert/strict";
import jwt from "jsonwebtoken";
import request from "supertest";
import { afterAll, afterEach, beforeAll, jest, test } from "@jest/globals";
import app from "../src/app.js";
import pool from "../src/db.js";

const secret = "test-secret-for-shop-catalog";
let token;

beforeAll(() => {
  process.env.JWT_SECRET = secret;
  token = jwt.sign({ role: "negoziante" }, secret, {
    subject: "17",
    expiresIn: "1h",
  });
});

afterAll(async () => {
  delete process.env.JWT_SECRET;
  // Niente pool.end(): il pool e' chiuso dall'harness (setupAfterEnv US-02).
});

afterEach(() => {
  jest.restoreAllMocks();
});

function shopContextConnection() {
  return {
    query: async (sql, params) => {
      assert.match(sql, /FROM negozio/i);
      assert.deepEqual(params, [17]);
      return [{
        id_negozio: 17,
        nome: "Negozio test",
        email: "negozio@example.it",
        telefono: null,
        tipo: "permanente",
        stato_account: "attivo",
      }];
    },
    release() {},
  };
}

test("shop catalog is scoped to the authenticated shop", async () => {
  const rows = [{
    id_prodotto: 4,
    fk_negozio: 17,
    nome: "Miele",
    categoria: "Dispensa",
    prezzo: "8.50",
    quantita: 10,
    allergeni: "",
    tag: '["miele"]',
    pubblicato: 1,
  }];
  let connectionNumber = 0;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionNumber += 1;
    // US-01/T-13: connessione 1 = lookup auth (tv), 2 = contesto negozio.
    if (connectionNumber <= 2) return shopContextConnection();
    return {
      query: async (sql, params) => {
        assert.match(sql, /FROM prodotto/i);
        assert.deepEqual(params, [17]);
        return rows;
      },
      release() {},
    };
  });

  const response = await request(app)
    .get("/prodotti")
    .set("authorization", `Bearer ${token}`);
  const body = response.body;

  assert.equal(response.status, 200);
  assert.equal(body.length, 1);
  assert.equal(body[0].id_prodotto, 4);
  assert.deepEqual(body[0].tag, ["miele"]);
});

test("shop can create a product and receives automatically suggested category and tags", async () => {
  let connectionNumber = 0;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionNumber += 1;
    // US-01/T-13: connessione 1 = lookup auth (tv), 2 = contesto negozio.
    if (connectionNumber <= 2) return shopContextConnection();
    return {
      query: async (sql, params) => {
        if (sql.includes("INSERT INTO prodotto")) {
          assert.equal(params[0], 17);
          assert.equal(params[2], "Ortofrutta");
          return { insertId: 23 };
        }
        assert.match(sql, /FROM prodotto/i);
        return [{
          id_prodotto: 23,
          fk_negozio: 17,
          nome: "Mele biologiche",
          categoria: "Ortofrutta",
          prezzo: "2.50",
          quantita: 8,
          allergeni: "",
          tag: '["mele","biologiche"]',
          pubblicato: 1,
        }];
      },
      release() {},
    };
  });

  const response = await request(app)
    .post("/prodotti")
    .set("authorization", `Bearer ${token}`)
    .send({
      nome: "Mele biologiche",
      prezzo: 2.5,
      quantita: 8,
    });
  const body = response.body;

  assert.equal(response.status, 201);
  assert.equal(body.id_prodotto, 23);
  assert.equal(body.categoria, "Ortofrutta");
});

test("shop can atomically import a batch of products", async () => {
  let connectionNumber = 0;
  let committed = false;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionNumber += 1;
    // US-01/T-13: connessione 1 = lookup auth (tv), 2 = contesto negozio.
    if (connectionNumber <= 2) return shopContextConnection();
    return {
      beginTransaction: async () => {},
      commit: async () => { committed = true; },
      rollback: async () => {},
      release() {},
      query: async (sql, params) => {
        assert.match(sql, /INSERT INTO prodotto/i);
        assert.equal((sql.match(/\(\?, \?, \?, \?, \?, \?, \?, \?\)/g) || []).length, 2);
        assert.equal(params.length, 16);
        return {};
      },
    };
  });

  const response = await request(app)
    .post("/prodotti/importa")
    .set("authorization", `Bearer ${token}`)
    .send({
      prodotti: [
        { nome: "Mele", prezzo: 2, quantita: 3 },
        { nome: "Pane", prezzo: 4, quantita: 2 },
      ],
    });

  assert.equal(response.status, 201);
  assert.deepEqual(response.body, { prodotti: 2, rifiutati: 0, errori: [] });
  assert.equal(committed, true);
});

test("shop can import valid CSV rows while receiving errors for rejected rows", async () => {
  let connectionNumber = 0;
  let committed = false;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionNumber += 1;
    // US-01/T-13: connessione 1 = lookup auth (tv), 2 = contesto negozio.
    if (connectionNumber <= 2) return shopContextConnection();
    return {
      beginTransaction: async () => {},
      commit: async () => { committed = true; },
      rollback: async () => {},
      release() {},
      query: async (sql, params) => {
        assert.match(sql, /INSERT INTO prodotto/i);
        assert.equal((sql.match(/\(\?, \?, \?, \?, \?, \?, \?, \?\)/g) || []).length, 2);
        assert.equal(params.length, 16);
        return {};
      },
    };
  });

  const response = await request(app)
    .post("/prodotti/importa")
    .set("authorization", `Bearer ${token}`)
    .attach(
      "file",
      Buffer.from("nome;prezzo;quantita\nMele;2;3\n;4;2\nPane;5;1\n"),
      { filename: "catalogo.csv", contentType: "text/csv" },
    );

  assert.equal(response.status, 201);
  assert.deepEqual(response.body, {
    prodotti: 2,
    rifiutati: 1,
    errori: [{ riga: 2, error: "nome è obbligatorio (massimo 255 caratteri)." }],
  });
  assert.equal(committed, true);
});

test("shop cannot update a product owned by another shop", async () => {
  let connectionNumber = 0;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionNumber += 1;
    // US-01/T-13: connessione 1 = lookup auth (tv), 2 = contesto negozio.
    if (connectionNumber <= 2) return shopContextConnection();
    return {
      query: async (sql, params) => {
        assert.match(sql, /WHERE id_prodotto = \? AND fk_negozio = \?/i);
        assert.deepEqual(params, [91, 17]);
        return [];
      },
      release() {},
    };
  });

  const response = await request(app)
    .put("/prodotti/91")
    .set("authorization", `Bearer ${token}`)
    .send({
      nome: "Pane",
      categoria: "Panetteria",
      prezzo: 3,
      quantita: 1,
      allergeni: "",
      tag: [],
      pubblicato: true,
    });

  assert.equal(response.status, 404);
});

test("partial product updates preserve fields omitted by the client", async () => {
  let connectionNumber = 0;
  let updateParams;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionNumber += 1;
    // US-01/T-13: connessione 1 = lookup auth (tv), 2 = contesto negozio.
    if (connectionNumber <= 2) return shopContextConnection();
    return {
      query: async (sql, params) => {
        if (sql.includes("SELECT id_prodotto")) {
          return [{
            id_prodotto: 7,
            fk_negozio: 17,
            nome: "Miele",
            categoria: "Dispensa",
            prezzo: "8.50",
            quantita: 10,
            allergeni: "polline",
            tag: '["locale"]',
            pubblicato: 1,
          }];
        }
        if (sql.includes("UPDATE prodotto")) {
          updateParams = params;
          return { affectedRows: 1 };
        }
        throw new Error(`Unexpected query: ${sql}`);
      },
      release() {},
    };
  });

  const response = await request(app)
    .patch("/prodotti/7")
    .set("authorization", `Bearer ${token}`)
    .send({ prezzo: 9.25 });

  assert.equal(response.status, 200);
  assert.deepEqual(updateParams, [
    "Miele", "Dispensa", 9.25, 10, "polline", '["locale"]', true, 7, 17,
  ]);
});

test("catalog endpoints reject requests without a shop token", async () => {
  const response = await request(app).get("/prodotti");
  assert.equal(response.status, 401);
});

test("public product feed only exposes published products from active shops", async () => {
  let connectionRequested = false;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionRequested = true;
    return {
      query: async (sql, params) => {
        assert.match(sql, /p\.pubblicato = TRUE/);
        assert.match(sql, /n\.stato_account = 'attivo'/);
        assert.deepEqual(params, [20, 10]);
        return [{
          id_prodotto: 4,
          fk_negozio: 17,
          nome: "Miele",
          categoria: "Dispensa",
          prezzo: "8.50",
          quantita: 10,
          allergeni: "",
          tag: '["miele","locale"]',
          pubblicato: 1,
          negozio_nome: "Negozio test",
          negozio_via: "Via Roma",
          negozio_civico: "10",
          negozio_comune: "Trento",
          negozio_cap: "38122",
          negozio_latitudine: "46.07",
          negozio_longitudine: "11.12",
        }];
      },
      release() {},
    };
  });

  const response = await request(app).get("/prodotti/pubblici?limit=20&offset=10");
  const body = response.body;

  assert.equal(response.status, 200);
  assert.deepEqual(body[0].tag, ["miele", "locale"]);
  assert.deepEqual(body[0].negozio, {
    id_negozio: 17,
    nome: "Negozio test",
    posizione: {
      via: "Via Roma",
      civico: "10",
      comune: "Trento",
      cap: "38122",
      latitudine: 46.07,
      longitudine: 11.12,
    },
  });
  assert.equal(connectionRequested, true);
});

test("public product feed sorts by nearest shop location and filters RF6 criteria", async () => {
  jest.spyOn(pool, "getConnection").mockImplementation(async () => ({
    query: async (sql, params) => {
      assert.match(sql, /ORDER BY distanza_km ASC/);
      assert.match(sql, /p\.nome LIKE \?/);
      assert.match(sql, /p\.allergeni LIKE \?/);
      assert.match(sql, /JSON_CONTAINS\(p\.tag, JSON_QUOTE\(\?\)\)/);
      assert.deepEqual(params, [
        46.07, 46.07, 11.12,
        46.07, 46.07, 11.12,
        "%miele%", "%latte%", "miele", 17, 50, 0,
      ]);
      return [{
        id_prodotto: 4,
        fk_negozio: 17,
        nome: "Miele",
        categoria: "Dispensa",
        prezzo: "8.50",
        quantita: 10,
        allergeni: "può contenere latte",
        tag: '["miele"]',
        pubblicato: 1,
        negozio_nome: "Negozio test",
        negozio_via: "Via Roma",
        negozio_civico: "10",
        negozio_comune: "Trento",
        negozio_cap: "38122",
        negozio_latitudine: "46.07",
        negozio_longitudine: "11.12",
        distanza_km: "0",
      }];
    },
    release() {},
  }));

  const response = await request(app)
    .get("/prodotti/pubblici")
    .query({
      latitudine: 46.07,
      longitudine: 11.12,
      nome: "miele",
      allergeni: "latte",
      tag: "miele",
      negozio_id: 17,
    });
  const body = response.body;

  assert.equal(response.status, 200);
  assert.equal(body[0].distanza_km, 0);
  assert.equal(body[0].negozio.posizione.via, "Via Roma");
});

test("public product feed validates pagination before querying the database", async () => {
  let connectionRequested = false;
  jest.spyOn(pool, "getConnection").mockImplementation(async () => {
    connectionRequested = true;
    throw new Error("Invalid pagination must not reach the database");
  });

  const response = await request(app).get("/prodotti/pubblici?limit=101");

  assert.equal(response.status, 400);
  assert.equal(connectionRequested, false);
});

test("public shop profile includes only published products and excludes its email", async () => {
  jest.spyOn(pool, "getConnection").mockImplementation(async () => ({
    query: async (sql, params) => {
      if (sql.includes("FROM negozio")) {
        assert.deepEqual(params, [17]);
        return [{
          id_negozio: 17,
          nome: "Negozio test",
          email: "private@example.it",
          telefono: "0461000000",
          tipo: "permanente",
          stato_account: "attivo",
        }];
      }
      if (sql.includes("JOIN pos p")) return [];
      if (sql.includes("FROM prodotto")) {
        assert.match(sql, /pubblicato = TRUE/);
        assert.deepEqual(params, [17]);
        return [{
          id_prodotto: 4,
          fk_negozio: 17,
          nome: "Miele",
          categoria: "Dispensa",
          prezzo: "8.50",
          quantita: 10,
          allergeni: "",
          tag: '["miele"]',
          pubblicato: 1,
        }];
      }
      throw new Error(`Unexpected query: ${sql}`);
    },
    release() {},
  }));

  const response = await request(app).get("/negozi/17");
  const body = response.body;

  assert.equal(response.status, 200);
  assert.equal(body.nome, "Negozio test");
  assert.equal("email" in body, false);
  assert.equal(body.prodotti[0].id_prodotto, 4);
  assert.deepEqual(body.prodotti[0].tag, ["miele"]);
});
