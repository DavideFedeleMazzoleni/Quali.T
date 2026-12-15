import assert from "node:assert/strict";
import { expect, test } from "@jest/globals";
import { classificaProdotto } from "../src/negozi/catalogo.js";
import {
  validateImportazione,
  validateProdotto,
} from "../src/negozi/catalogo.validation.js";

test("validates and normalizes a product payload", () => {
  const result = validateProdotto({
    nome: "  Miele di castagno ",
    prezzo: "8.50",
    quantita: "12",
    allergeni: "nessuno",
    pubblicato: true,
  });

  assert.equal(result.error, null);
  assert.deepEqual(result.prodotto, {
    nome: "Miele di castagno",
    categoria: "Dispensa",
    prezzo: 8.5,
    quantita: 12,
    allergeni: "nessuno",
    tag: ["miele", "castagno"],
    pubblicato: true,
  });
});

test("rejects invalid price, stock and missing product name", () => {
  for (const payload of [
    { nome: "Miele", prezzo: -1, quantita: 1 },
    { nome: "Miele", prezzo: 2, quantita: -1 },
    { nome: "", prezzo: 2, quantita: 1 },
    { nome: "Miele", prezzo: 2, quantita: 1.5 },
  ]) {
    assert.ok(validateProdotto(payload).error);
  }
});

test("suggests a local category and editable tags without an external AI service", () => {
  assert.deepEqual(classificaProdotto({
    nome: "Mele biologiche locali",
    categoria: "",
  }), {
    categoria: "Ortofrutta",
    tag: ["mele", "biologiche", "locali"],
  });
});

test("allows the shop to override suggested category and tags", () => {
  const result = validateProdotto({
    nome: "Mele biologiche",
    categoria: "Prodotti locali",
    prezzo: 2,
    quantita: 3,
    tag: ["stagionale", "trentino"],
  });

  assert.equal(result.error, null);
  assert.equal(result.prodotto.categoria, "Prodotti locali");
  assert.deepEqual(result.prodotto.tag, ["stagionale", "trentino"]);
});

test("validates a 500-product batch within the five-second import budget", () => {
  const prodotti = Array.from({ length: 500 }, (_, index) => ({
    nome: `Prodotto ${index}`,
    prezzo: 1.25,
    quantita: 10,
  }));
  const startedAt = performance.now();
  const result = validateImportazione({ prodotti });
  const elapsedMs = performance.now() - startedAt;

  assert.equal(result.error, null);
  assert.equal(result.prodotti.length, 500);
  assert.ok(elapsedMs < 5000, `validation took ${elapsedMs}ms`);
});

test("returns valid import rows together with row-specific rejection details", () => {
  const result = validateImportazione({
    prodotti: [
      { nome: "Mele", prezzo: 2, quantita: 3 },
      { nome: "", prezzo: -1, quantita: 3 },
      { nome: "Pane", prezzo: 4, quantita: 2 },
    ],
  });

  assert.equal(result.error, null);
  assert.equal(result.prodotti.length, 2);
  assert.deepEqual(result.errori, [{
    riga: 2,
    error: "nome è obbligatorio (massimo 255 caratteri).",
  }]);
});

test("requires every editable field for full product replacement", () => {
  const result = validateProdotto(
    { nome: "Mele", prezzo: 2, quantita: 3 },
    { completo: true },
  );
  assert.match(result.error, /tutti i campi/);
});
