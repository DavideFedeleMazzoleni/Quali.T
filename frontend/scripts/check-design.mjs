// Controllo deterministico del design system Quali.T (nessuna dipendenza esterna).
// Eseguire da frontend/: `npm run design:check`.
import { readFileSync, existsSync, readdirSync, statSync } from 'node:fs'
import { join, relative } from 'node:path'

const root = process.cwd()
const projectRoot = join(root, '..')
const errors = []

function fail(message) {
  errors.push(message)
}

function walk(dir, extensions) {
  const files = []
  for (const entry of readdirSync(dir)) {
    if (entry === 'node_modules' || entry === 'dist') continue
    const full = join(dir, entry)
    if (statSync(full).isDirectory()) files.push(...walk(full, extensions))
    else if (extensions.some((ext) => entry.endsWith(ext))) files.push(full)
  }
  return files
}

const required = [
  join(projectRoot, 'DESIGN.md'),
  join(root, 'design', 'tokens.css'),
  join(root, 'design', 'library.css'),
  join(root, 'design', 'library.html'),
  join(root, 'design', 'mockup.html'),
  join(root, 'design', 'MOCKUP-REVIEW.md'),
]
for (const file of required) {
  if (!existsSync(file)) fail(`File di design mancante: ${relative(projectRoot, file)}`)
}

// 1. Nessun colore grezzo fuori da tokens.css.
const rawColor = /#[0-9a-fA-F]{3,8}\b|rgba?\(|hsla?\(/g
const colorFiles = [
  ...walk(join(root, 'src'), ['.css', '.vue', '.html']),
  ...walk(join(root, 'design'), ['.css', '.html']),
  join(root, 'home.html'),
  join(root, 'index.html'),
]
for (const file of colorFiles) {
  if (!existsSync(file)) continue
  if (file.endsWith(`tokens.css`)) continue
  const content = readFileSync(file, 'utf8')
  const lines = content.split(/\r?\n/)
  lines.forEach((line, index) => {
    const match = line.match(rawColor)
    if (match) fail(`Colore grezzo in ${relative(root, file)}:${index + 1}: ${match[0]}`)
  })
}

// 2. Nessun CSS scoped o stile inline con colori nei componenti Vue.
for (const file of walk(join(root, 'src'), ['.vue'])) {
  const content = readFileSync(file, 'utf8')
  if (/<style\b/.test(content)) fail(`Componente Vue con blocco <style>: ${relative(root, file)}`)
}

// 3. Ogni immagine ha un attributo alt.
const imageFiles = [
  ...walk(join(root, 'src'), ['.vue', '.html']),
  join(root, 'home.html'),
  join(root, 'index.html'),
  ...walk(join(root, 'design'), ['.html']),
]
for (const file of imageFiles) {
  if (!existsSync(file)) continue
  const content = readFileSync(file, 'utf8')
  const tags = content.match(/<img\b[^>]*>/g) ?? []
  for (const tag of tags) {
    if (!/\balt\s*=/.test(tag)) fail(`Immagine senza alt in ${relative(root, file)}: ${tag.slice(0, 80)}`)
  }
}

// 4. Token principali presenti in tokens.css.
const tokens = readFileSync(join(root, 'design', 'tokens.css'), 'utf8')
const requiredTokens = [
  '--color-bg', '--color-surface', '--color-surface-raised', '--color-text',
  '--color-text-muted', '--color-primary', '--color-accent', '--color-success',
  '--color-warning', '--color-danger', '--color-focus', '--font-display',
  '--font-body', '--space-md', '--radius-lg', '--shadow-sm',
]
for (const token of requiredTokens) {
  if (!tokens.includes(`${token}:`)) fail(`Token mancante in tokens.css: ${token}`)
}

// 5. Sezioni del catalogo citate in DESIGN.md presenti in library.html.
const library = readFileSync(join(root, 'design', 'library.html'), 'utf8')
for (const id of ['buttons', 'forms', 'status', 'panels', 'tables', 'navigation', 'reports', 'tokens']) {
  if (!library.includes(`id="${id}"`)) fail(`Sezione mancante in library.html: #${id}`)
}

// 6. library.css usa solo var(--...) per i valori cromatici.
const libraryCss = readFileSync(join(root, 'design', 'library.css'), 'utf8')
if (libraryCss.match(rawColor)) fail('library.css contiene colori grezzi')

if (errors.length > 0) {
  console.error(`design:check FALLITO (${errors.length})`)
  for (const error of errors) console.error(`- ${error}`)
  process.exit(1)
}

console.log(`design:check OK — ${colorFiles.length} file controllati, nessun colore grezzo, alt presenti, catalogo completo.`)
