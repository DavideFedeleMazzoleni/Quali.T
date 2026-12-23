// Esporta dati demo e traduzioni dall'app web/PWA (cartella "mobile") in /tmp/gen.json.
// Uso (dalla root della PWA):  node ../quali_t/tool/export_web_data.mjs > /tmp/gen.json
// Poi:                         python3 tool/gen_dart.py /tmp/gen.json
import * as seed from '/percorso/della/pwa/src/data/seed.js'
import it from '/percorso/della/pwa/src/i18n/locales/it.js'
import en from '/percorso/della/pwa/src/i18n/locales/en.js'
import de from '/percorso/della/pwa/src/i18n/locales/de.js'

const flat = (o, p = '', out = {}) => {
  for (const [k, v] of Object.entries(o)) {
    const q = p ? `${p}.${k}` : k
    if (v && typeof v === 'object') flat(v, q, out)
    else out[q] = v
  }
  return out
}
console.log(JSON.stringify({
  seed: { SHOPS: seed.SHOPS, PRODUCTS: seed.PRODUCTS, PROMOTIONS: seed.PROMOTIONS, REVIEWS: seed.REVIEWS, PLACES: seed.PLACES, CATEGORIES: seed.CATEGORIES, ALLERGENS: seed.ALLERGENS },
  msgs: { it: flat(it), en: flat(en), de: flat(de) },
}))
