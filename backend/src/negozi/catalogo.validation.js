import { classificaProdotto } from "./catalogo.js";

function numeroValido(value) {
  return value !== "" && value !== null && value !== undefined &&
    Number.isFinite(Number(value));
}

export function validateProdotto(body, { completo = false } = {}) {
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    return { error: "Il prodotto deve essere un oggetto JSON." };
  }
  if (
    completo &&
    ["nome", "categoria", "prezzo", "quantita", "allergeni", "tag", "pubblicato"]
      .some((campo) => body[campo] === undefined)
  ) {
    return { error: "Per sostituire un prodotto devi inviare tutti i campi." };
  }

  if (typeof body.nome !== "string" || !body.nome.trim() || body.nome.trim().length > 255) {
    return { error: "nome è obbligatorio (massimo 255 caratteri)." };
  }

  if (
    !numeroValido(body.prezzo) ||
    Number(body.prezzo) < 0 ||
    Number(body.prezzo) > 99999999.99
  ) {
    return { error: "prezzo deve essere un numero maggiore o uguale a zero." };
  }

  if (
    !numeroValido(body.quantita) ||
    !Number.isSafeInteger(Number(body.quantita)) ||
    Number(body.quantita) < 0 ||
    Number(body.quantita) > 2147483647
  ) {
    return { error: "quantita deve essere un intero maggiore o uguale a zero." };
  }

  if (
    body.categoria !== undefined &&
    (typeof body.categoria !== "string" || body.categoria.trim().length > 100)
  ) {
    return { error: "categoria deve contenere al massimo 100 caratteri." };
  }

  if (
    body.allergeni !== undefined &&
    body.allergeni !== null &&
    (typeof body.allergeni !== "string" || body.allergeni.length > 1000)
  ) {
    return { error: "allergeni deve contenere al massimo 1000 caratteri." };
  }

  if (body.pubblicato !== undefined && typeof body.pubblicato !== "boolean") {
    return { error: "pubblicato deve essere un valore booleano." };
  }
  if (
    body.tag !== undefined &&
    (!Array.isArray(body.tag) ||
      body.tag.length > 20 ||
      body.tag.some((tag) => typeof tag !== "string" || !tag.trim() || tag.length > 50))
  ) {
    return { error: "tag deve essere una lista di massimo 20 etichette valide." };
  }

  const nome = body.nome.trim();
  const { categoria, tag: tagAutomatici } = classificaProdotto({
    nome,
    categoria: body.categoria,
  });
  const tag = body.tag === undefined
    ? tagAutomatici
    : [...new Set(body.tag.map((valore) => valore.trim()))];

  return {
    error: null,
    prodotto: {
      nome,
      categoria,
      prezzo: Number(Number(body.prezzo).toFixed(2)),
      quantita: Number(body.quantita),
      allergeni: body.allergeni?.trim() ?? "",
      tag,
      pubblicato: body.pubblicato ?? true,
    },
  };
}

export function validateImportazione(body) {
  if (!body || !Array.isArray(body.prodotti)) {
    return { error: "prodotti deve essere una lista." };
  }

  if (body.prodotti.length === 0 || body.prodotti.length > 500) {
    return { error: "L'importazione deve contenere da 1 a 500 prodotti." };
  }

  const prodotti = [];
  const errori = [];
  body.prodotti.forEach((prodotto, indice) => {
    const risultato = validateProdotto(prodotto);
    if (risultato.error) {
      errori.push({ riga: indice + 1, error: risultato.error });
    } else {
      prodotti.push(risultato.prodotto);
    }
  });

  if (errori.length && prodotti.length === 0) {
    return { error: "Uno o più prodotti non sono validi.", errori };
  }

  return { error: null, prodotti, errori };
}
