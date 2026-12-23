<script setup>
import '../../assets/css/business/catalog.css'
import { computed, nextTick, onBeforeUnmount, onMounted, reactive, ref } from 'vue'

import { intlLocale, t } from '../../i18n'
import { isValidRow, parseProductFile, readImage, useProducts } from '../../composables/useProducts'

const { products, add, addMany, update, adjustQuantity, remove, hasStorageWarning } = useProducts()

const QUICK_STEPS = [1, 5, 10, 25]

const emptyForm = () => ({
  name: '',
  category: '',
  price: '',
  quantity: '',
  allergens: '',
  image: '',
  published: true,
  promotion: false,
})

const form = reactive(emptyForm())
const editingId = ref(null)
const showForm = ref(false)
const editorRef = ref(null)
const feedback = ref('')
const imported = ref([])
const search = ref('')
const activeFilter = ref('all')
let feedbackTimer = null

const filters = [
  { key: 'all', label: 'catalog.filterAll' },
  { key: 'published', label: 'catalog.filterPublished' },
  { key: 'soldout', label: 'catalog.filterSoldOut' },
  { key: 'promo', label: 'catalog.filterPromo' },
]

const isSoldOut = (product) => Number(product.quantity) <= 0
const isLive = (product) => product.published && !isSoldOut(product)

const categories = computed(() => [...new Set(products.value.map((product) => product.category).filter(Boolean))].sort())
const totalProducts = computed(() => products.value.length)
const publishedProducts = computed(() => products.value.filter(isLive).length)
const soldOutProducts = computed(() => products.value.filter(isSoldOut).length)

const filteredProducts = computed(() => {
  const query = search.value.trim().toLowerCase()
  return products.value.filter((product) => {
    const matchesSearch =
      !query || `${product.name} ${product.category || ''}`.toLowerCase().includes(query)
    const matchesFilter =
      activeFilter.value === 'all' ||
      (activeFilter.value === 'published' && isLive(product)) ||
      (activeFilter.value === 'soldout' && isSoldOut(product)) ||
      (activeFilter.value === 'promo' && product.promotion)
    return matchesSearch && matchesFilter
  })
})

function say(message) {
  feedback.value = message
  clearTimeout(feedbackTimer)
  feedbackTimer = setTimeout(() => (feedback.value = ''), 5000)
}

function formatPrice(value) {
  return Number(value).toLocaleString(intlLocale(), { style: 'currency', currency: 'EUR' })
}

function stockLabel(quantity) {
  return t(Number(quantity) === 1 ? 'catalog.availableOne' : 'catalog.available', { n: quantity })
}

function persistNotice(ok) {
  if (!ok && hasStorageWarning()) say(t('catalog.storageFull'))
}

/* ---------- Form: aggiunta e modifica ---------- */

async function openEditor() {
  showForm.value = true
  await nextTick()
  editorRef.value?.scrollIntoView({ behavior: 'smooth', block: 'start' })
  editorRef.value?.querySelector('input')?.focus({ preventScroll: true })
}

function openAdd() {
  editingId.value = null
  Object.assign(form, emptyForm())
  imported.value = []
  openEditor()
}

function openEdit(product) {
  editingId.value = product.id
  Object.assign(form, {
    name: product.name,
    category: product.category || '',
    price: product.price,
    quantity: product.quantity,
    allergens: product.allergens || '',
    image: product.image || '',
    published: product.published !== false,
    promotion: Boolean(product.promotion),
  })
  imported.value = []
  openEditor()
}

function closeForm() {
  showForm.value = false
  editingId.value = null
  imported.value = []
}

function addToForm(step) {
  form.quantity = Math.max(0, Number(form.quantity || 0) + step)
}

async function onImage(event) {
  const file = event.target.files?.[0]
  if (!file) return
  try {
    form.image = await readImage(file)
  } catch {
    say(t('catalog.imageInvalid'))
  }
  event.target.value = ''
}

function submitForm() {
  const name = form.name.trim()
  if (!name || !Number.isFinite(Number(form.price)) || Number(form.price) < 0) return

  if (editingId.value !== null) {
    persistNotice(update(editingId.value, { ...form }))
    say(t('catalog.updated', { name }))
  } else {
    persistNotice(add({ ...form }))
    say(t('catalog.added', { name }))
  }
  closeForm()
}

function deleteProduct(product) {
  if (!confirm(t('catalog.confirmDelete', { name: product.name }))) return
  persistNotice(remove(product.id))
  if (editingId.value === product.id) closeForm()
  say(t('catalog.deleted'))
}

/* ---------- Quantità rapida sulla scheda ---------- */

function quickAdjust(product, delta) {
  if (delta < 0 && Number(product.quantity) <= 0) return
  persistNotice(adjustQuantity(product.id, delta))
  const updated = products.value.find((item) => item.id === product.id)
  say(`${product.name}: ${stockLabel(updated.quantity)}`)
}

function setQuantity(product, event) {
  const next = Math.max(0, Math.floor(Number(event.target.value)) || 0)
  persistNotice(adjustQuantity(product.id, next - Number(product.quantity)))
  event.target.value = next
  say(`${product.name}: ${stockLabel(next)}`)
}

/* ---------- Importazione CSV / JSON ---------- */

const IMPORT_ERRORS = { empty: 'catalog.importEmpty', 'not-list': 'catalog.importNotList' }

async function importFile(event) {
  const file = event.target.files?.[0]
  if (!file) return
  try {
    imported.value = await parseProductFile(file)
    const invalid = imported.value.filter((row) => !isValidRow(row)).length
    say(
      invalid
        ? t('catalog.importPreviewInvalid', { n: invalid })
        : t('catalog.importPreviewOk', { n: imported.value.length }),
    )
  } catch (error) {
    imported.value = []
    say(t('catalog.importFailed', { reason: t(IMPORT_ERRORS[error.message] || 'catalog.importUnreadable') }))
  }
  event.target.value = ''
}

function confirmImport() {
  const good = imported.value.filter(isValidRow).map(({ _row, ...row }) => row)
  persistNotice(addMany(good))
  say(t('catalog.imported', { n: good.length }))
  imported.value = []
  showForm.value = false
}

function onKeydown(event) {
  if (event.key === 'Escape' && showForm.value) closeForm()
}

onMounted(() => window.addEventListener('keydown', onKeydown))
onBeforeUnmount(() => {
  window.removeEventListener('keydown', onKeydown)
  clearTimeout(feedbackTimer)
})
</script>

<template>
  <main class="page-shell">
    <header class="dashboard-topbar">
      <div class="dashboard-breadcrumb">
        <span>{{ t('nav.businessArea') }}</span>
        <span class="breadcrumb-separator">/</span>
        <strong>{{ t('nav.catalog') }}</strong>
      </div>
    </header>

    <div class="business-page-header products-heading">
      <div>
        <h1>{{ t('catalog.title') }}</h1>
        <p>{{ t('catalog.lead') }}</p>
      </div>
    </div>

    <section class="toolbar">
      <div class="toolbar-left">
        <div class="search-box">
          <span class="search-icon" aria-hidden="true">⌕</span>
          <input v-model="search" type="search" :placeholder="t('catalog.search')" :aria-label="t('catalog.search')" />
        </div>

        <div class="filter-list" role="group" :aria-label="t('catalog.filters')">
          <button
            v-for="filter in filters"
            :key="filter.key"
            type="button"
            :class="{ active: activeFilter === filter.key }"
            :aria-pressed="activeFilter === filter.key"
            @click="activeFilter = filter.key"
          >
            {{ t(filter.label) }}
          </button>
        </div>
      </div>

      <button type="button" class="add-button" @click="openAdd">+ {{ t('catalog.add') }}</button>
    </section>

    <!-- Aggiunta / modifica -->
    <section v-if="showForm" ref="editorRef" class="editor-panel" aria-labelledby="editor-title">
      <div class="editor-header">
        <div>
          <span class="eyebrow">{{ editingId !== null ? t('catalog.editEyebrow') : t('catalog.newEyebrow') }}</span>
          <h2 id="editor-title">{{ editingId !== null ? t('catalog.editTitle') : t('catalog.newTitle') }}</h2>
          <p>{{ editingId !== null ? t('catalog.editLead') : t('catalog.newLead') }}</p>
        </div>
        <button type="button" class="close-button" :aria-label="t('common.close')" @click="closeForm">✕</button>
      </div>

      <form class="form-grid" @submit.prevent="submitForm">
        <div class="field full">
          <label for="p-name">{{ t('catalog.name') }} *</label>
          <input id="p-name" v-model="form.name" required :placeholder="t('catalog.namePlaceholder')" />
        </div>

        <div class="field">
          <label for="p-category">{{ t('catalog.category') }}</label>
          <input id="p-category" v-model="form.category" list="p-categories" :placeholder="t('catalog.categoryPlaceholder')" />
          <datalist id="p-categories">
            <option v-for="category in categories" :key="category" :value="category" />
          </datalist>
        </div>

        <div class="field">
          <label for="p-price">{{ t('catalog.price') }} *</label>
          <input id="p-price" v-model="form.price" type="number" min="0" step="0.01" inputmode="decimal" required placeholder="0,00" />
        </div>

        <div class="field">
          <label for="p-quantity">{{ t('catalog.quantity') }}</label>
          <input id="p-quantity" v-model="form.quantity" type="number" min="0" step="1" inputmode="numeric" :placeholder="t('catalog.quantityPlaceholder')" />
          <div class="quick-steps" role="group" :aria-label="t('catalog.quickAdd')">
            <span>{{ t('catalog.quickAdd') }}</span>
            <button v-for="step in QUICK_STEPS" :key="step" type="button" @click="addToForm(step)">+{{ step }}</button>
          </div>
        </div>

        <div class="field">
          <label for="p-allergens">{{ t('catalog.allergens') }}</label>
          <input id="p-allergens" v-model="form.allergens" :placeholder="t('catalog.allergensPlaceholder')" />
        </div>

        <div class="field full">
          <label for="p-image">{{ t('catalog.image') }}</label>
          <div class="image-field">
            <img v-if="form.image" :src="form.image" :alt="t('catalog.imagePreview')" />
            <div class="image-field__controls">
              <input id="p-image" type="file" accept="image/*" @change="onImage" />
              <button v-if="form.image" type="button" class="secondary-button" @click="form.image = ''">
                {{ t('catalog.imageRemove') }}
              </button>
            </div>
          </div>
        </div>

        <div class="field full toggles">
          <label class="check"><input v-model="form.published" type="checkbox" /> {{ t('catalog.published') }}</label>
          <label class="check"><input v-model="form.promotion" type="checkbox" /> {{ t('catalog.promotion') }}</label>
        </div>

        <div class="form-actions full">
          <button type="button" class="secondary-button" @click="closeForm">{{ t('common.cancel') }}</button>
          <button type="submit" class="add-button">
            {{ editingId !== null ? t('catalog.saveChanges') : t('catalog.addToCatalog') }}
          </button>
        </div>
      </form>

      <div v-if="editingId === null" class="import-section">
        <h3>{{ t('catalog.importTitle') }}</h3>
        <p>{{ t('catalog.importHelp') }}</p>
        <input type="file" accept=".csv,.json,text/csv,application/json" :aria-label="t('catalog.importTitle')" @change="importFile" />

        <div v-if="imported.length" class="table-wrap">
          <table>
            <thead>
              <tr>
                <th>{{ t('catalog.product') }}</th>
                <th>{{ t('catalog.category') }}</th>
                <th>{{ t('catalog.price') }}</th>
                <th>{{ t('catalog.quantity') }}</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="row in imported" :key="row._row" :class="{ invalid: !isValidRow(row) }">
                <td>{{ row.name || t('catalog.toFix') }}</td>
                <td>{{ row.category || t('catalog.uncategorized') }}</td>
                <td>{{ Number.isFinite(row.price) ? formatPrice(row.price) : t('catalog.toFix') }}</td>
                <td>{{ row.quantity }}</td>
              </tr>
            </tbody>
          </table>
          <button type="button" class="add-button" @click="confirmImport">{{ t('catalog.confirmImport') }}</button>
        </div>
      </div>
    </section>

    <section class="product-grid">
      <article v-for="product in filteredProducts" :key="product.id" class="product-card" :class="{ 'is-editing': editingId === product.id }">
        <div class="product-image">
          <img v-if="product.image" :src="product.image" :alt="product.name" />
          <div v-else class="image-placeholder" aria-hidden="true"><span>✳</span></div>

          <span v-if="isSoldOut(product)" class="stock-badge">{{ t('catalog.soldOut') }}</span>
          <span v-else-if="product.promotion" class="stock-badge stock-badge--promo">{{ t('catalog.promoBadge') }}</span>
          <span v-if="!product.published" class="stock-badge stock-badge--hidden">{{ t('catalog.hidden') }}</span>

          <div class="card-tools">
            <button type="button" class="tool-button" :title="t('catalog.edit')" :aria-label="`${t('catalog.edit')}: ${product.name}`" @click="openEdit(product)">✎</button>
            <button type="button" class="tool-button tool-button--danger" :title="t('catalog.delete')" :aria-label="`${t('catalog.delete')}: ${product.name}`" @click="deleteProduct(product)">×</button>
          </div>
        </div>

        <div class="product-info">
          <h3 :title="product.name">{{ product.name }}</h3>
          <p class="product-category">{{ product.category || t('catalog.defaultCategory') }}</p>

          <div class="product-bottom">
            <strong>{{ formatPrice(product.price) }}</strong>
            <span class="stock-info" :class="{ 'is-out': isSoldOut(product) }">
              {{ isSoldOut(product) ? t('catalog.soldOut') : stockLabel(product.quantity) }}
            </span>
          </div>

          <div class="quick-qty" role="group" :aria-label="`${t('catalog.quantity')}: ${product.name}`">
            <button type="button" :disabled="isSoldOut(product)" :aria-label="t('catalog.removeOne')" @click="quickAdjust(product, -1)">−</button>
            <input
              type="number"
              min="0"
              step="1"
              inputmode="numeric"
              :value="product.quantity"
              :aria-label="`${t('catalog.quantity')}: ${product.name}`"
              @change="setQuantity(product, $event)"
            />
            <button type="button" :aria-label="t('catalog.addOne')" @click="quickAdjust(product, 1)">+</button>
            <button type="button" class="chip" @click="quickAdjust(product, 5)">+5</button>
            <button type="button" class="chip" @click="quickAdjust(product, 10)">+10</button>
          </div>
        </div>
      </article>

      <div v-if="filteredProducts.length === 0" class="empty-state">
        <span aria-hidden="true">✳</span>
        <h3>{{ t('catalog.emptyTitle') }}</h3>
        <p>{{ t('catalog.emptyText') }}</p>
        <button type="button" class="add-button" @click="openAdd">+ {{ t('catalog.add') }}</button>
      </div>
    </section>

    <footer class="catalog-footer">
      {{ t('catalog.footer', { total: totalProducts, live: publishedProducts, out: soldOutProducts }) }}
    </footer>

    <p class="feedback" :class="{ 'is-empty': !feedback }" role="status" aria-live="polite">{{ feedback }}</p>
  </main>
</template>
