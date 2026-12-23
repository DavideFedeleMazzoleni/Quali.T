import { ref } from 'vue'

const STORAGE_KEY = 'qualit-products'

const demoProducts = () => [
  { id: 1, name: 'Miele di castagno', category: 'Miele e confetture', price: 8.5, quantity: 15, allergens: '', tags: ['Miele', 'Artigianale'], published: true, promotion: false, image: '' },
  { id: 2, name: 'Olio extravergine d’oliva', category: 'Olio e condimenti', price: 12.9, quantity: 20, allergens: '', tags: ['Olio', 'Locale'], published: true, promotion: false, image: '' },
  { id: 3, name: 'Confettura di fragole', category: 'Marmellate', price: 5.5, quantity: 0, allergens: '', tags: ['Confettura'], published: true, promotion: false, image: '' },
  { id: 4, name: 'Formaggio stagionato', category: 'Latticini', price: 14, quantity: 8, allergens: 'Latte', tags: ['Formaggio'], published: true, promotion: false, image: '' },
  { id: 5, name: 'Pasta artigianale', category: 'Pasta e farine', price: 4.2, quantity: 30, allergens: 'Glutine', tags: ['Pasta'], published: true, promotion: false, image: '' },
  { id: 6, name: 'Biscotti alle mandorle', category: 'Dolci', price: 6, quantity: 12, allergens: 'Glutine, mandorle, uova', tags: ['Dolci'], published: true, promotion: false, image: '' },
]

function read() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY)
    if (raw === null) return null
    const parsed = JSON.parse(raw)
    return Array.isArray(parsed) ? parsed : null
  } catch {
    return null
  }
}

// Stato condiviso tra Catalogo e Inserimento prodotti.
const products = ref(read() ?? demoProducts())
let storageWarning = ''

function persist() {
  try {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(products.value))
    storageWarning = ''
    return true
  } catch {
    // Tipicamente quota piena a causa delle immagini.
    storageWarning = 'quota'
    return false
  }
}

if (read() === null) persist()

export function buildTags(category, name) {
  const words = (name || '')
    .toLowerCase()
    .split(/\s+/)
    .filter((word) => word.length > 4)
  return [...new Set([category, ...words].filter(Boolean))]
}

export function normalizeQuantity(value) {
  const number = Math.floor(Number(value))
  return Number.isFinite(number) && number > 0 ? number : 0
}

/** Ridimensiona l'immagine e la restituisce come data URL, per non saturare il localStorage. */
export function readImage(file, maxSize = 640) {
  return new Promise((resolve, reject) => {
    if (!file || !file.type.startsWith('image/')) return reject(new Error('not-an-image'))
    const reader = new FileReader()
    reader.onerror = () => reject(new Error('read'))
    reader.onload = () => {
      const image = new Image()
      image.onerror = () => reject(new Error('decode'))
      image.onload = () => {
        const ratio = Math.min(1, maxSize / Math.max(image.width, image.height))
        const canvas = document.createElement('canvas')
        canvas.width = Math.round(image.width * ratio)
        canvas.height = Math.round(image.height * ratio)
        canvas.getContext('2d').drawImage(image, 0, 0, canvas.width, canvas.height)
        resolve(canvas.toDataURL('image/jpeg', 0.82))
      }
      image.src = reader.result
    }
    reader.readAsDataURL(file)
  })
}

function detectDelimiter(headerLine) {
  return headerLine.includes(';') ? ';' : ','
}

export function parseCSV(text) {
  const lines = text.replace(/^\uFEFF/, '').trim().split(/\r?\n/).filter(Boolean)
  if (lines.length < 2) throw new Error('empty')

  const delimiter = detectDelimiter(lines[0])
  const headers = lines.shift().split(delimiter).map((header) => header.trim().toLowerCase())

  return lines.map((line) => {
    const values = line.split(delimiter)
    return Object.fromEntries(headers.map((header, index) => [header, values[index]?.trim() || '']))
  })
}

/** Legge un file CSV/JSON e restituisce righe normalizzate (da validare con isValidRow). */
export async function parseProductFile(file) {
  const raw = await file.text()
  const rows = file.name.toLowerCase().endsWith('.json') ? JSON.parse(raw) : parseCSV(raw)
  if (!Array.isArray(rows)) throw new Error('not-list')
  if (!rows.length) throw new Error('empty')

  return rows.map((row, index) => ({
    name: String(row.name || row.nome || '').trim(),
    category: String(row.category || row.categoria || '').trim(),
    price: Number(String(row.price ?? row.prezzo ?? '').replace(',', '.')),
    quantity: normalizeQuantity(row.quantity ?? row.quantita ?? row.quantità ?? row.stock ?? 0),
    allergens: String(row.allergens || row.allergeni || '').trim(),
    published: true,
    _row: index + 1,
  }))
}

export const isValidRow = (row) => Boolean(row.name) && Number.isFinite(row.price) && row.price >= 0

export function useProducts() {
  function add(data) {
    const product = {
      id: Date.now() + Math.floor(Math.random() * 1000),
      name: data.name.trim(),
      category: (data.category || '').trim(),
      price: Number(data.price),
      quantity: normalizeQuantity(data.quantity),
      allergens: (data.allergens || '').trim(),
      tags: data.tags?.length ? data.tags : buildTags(data.category, data.name),
      published: data.published ?? true,
      promotion: Boolean(data.promotion),
      image: data.image || '',
    }
    products.value = [...products.value, product]
    return persist()
  }

  function addMany(items) {
    products.value = [
      ...products.value,
      ...items.map((item, index) => ({
        id: Date.now() + index,
        promotion: false,
        image: '',
        ...item,
        quantity: normalizeQuantity(item.quantity),
        tags: buildTags(item.category, item.name),
      })),
    ]
    return persist()
  }

  function update(id, data) {
    products.value = products.value.map((product) =>
      product.id === id
        ? {
            ...product,
            ...data,
            name: data.name.trim(),
            price: Number(data.price),
            quantity: normalizeQuantity(data.quantity),
            tags: buildTags(data.category, data.name),
          }
        : product,
    )
    return persist()
  }

  /** Aggiunge (o toglie, con delta negativo) unità senza scendere sotto zero. */
  function adjustQuantity(id, delta) {
    products.value = products.value.map((product) =>
      product.id === id
        ? { ...product, quantity: Math.max(0, normalizeQuantity(product.quantity) + delta) }
        : product,
    )
    return persist()
  }

  function remove(id) {
    products.value = products.value.filter((product) => product.id !== id)
    return persist()
  }

  return {
    products,
    add,
    addMany,
    update,
    adjustQuantity,
    remove,
    hasStorageWarning: () => storageWarning === 'quota',
  }
}
