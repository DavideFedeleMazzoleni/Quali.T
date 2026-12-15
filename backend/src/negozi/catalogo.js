const regoleCategorie = [
  ["Ortofrutta", /\b(mela|mele|pera|pere|pomodoro|pomodori|insalata|verdura|frutta|patata|patate|carota|carote|zucchina|zucchine)\b/i],
  ["Panetteria", /\b(pane|panino|focaccia|grissini|lievito|forno)\b/i],
  ["Latticini", /\b(latte|formaggio|formaggi|yogurt|burro|ricotta)\b/i],
  ["Carne", /\b(carne|manzo|pollo|maiale|salame|prosciutto|salsiccia)\b/i],
  ["Pesce", /\b(pesce|trota|salmone|tonno|gamberi)\b/i],
  ["Dispensa", /\b(pasta|riso|miele|confettura|marmellata|olio|farina|legumi)\b/i],
];

const paroleDaIgnorare = new Set([
  "con", "del", "della", "di", "da", "fatto", "fresca", "fresco", "il",
  "la", "locale", "naturale", "naturali", "per", "prodotto",
]);

function creaTag(nome) {
  return [...new Set(
    nome.toLocaleLowerCase("it")
      .normalize("NFC")
      .split(/[^\p{L}\p{N}]+/u)
      .filter((parola) => parola.length > 2 && !paroleDaIgnorare.has(parola)),
  )].slice(0, 10);
}

// Sostituire questo classificatore locale con un adapter AI solo se viene scelto
// un provider: in questa versione nessun dato di prodotto lascia il backend.
export function classificaProdotto({ nome, categoria = "" }) {
  const categoriaManuale = typeof categoria === "string" ? categoria.trim() : "";
  const categoriaAutomatica = regoleCategorie.find(([, regola]) => regola.test(nome))?.[0];

  return {
    categoria: categoriaManuale || categoriaAutomatica || "Altro",
    tag: creaTag(nome),
  };
}

export function serializzaProdotto(row) {
  return {
    ...row,
    id_prodotto: Number(row.id_prodotto),
    fk_negozio: Number(row.fk_negozio),
    prezzo: Number(row.prezzo),
    quantita: Number(row.quantita),
    tag: JSON.parse(row.tag),
    pubblicato: Boolean(row.pubblicato),
  };
}
