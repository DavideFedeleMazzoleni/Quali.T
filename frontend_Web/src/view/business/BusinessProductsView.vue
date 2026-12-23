<script setup>
import { computed, onBeforeUnmount, reactive, ref } from 'vue'
import { useRouter } from 'vue-router'

import { intlLocale, t } from '../../i18n'
import { isValidRow, parseProductFile, readImage, useProducts } from '../../composables/useProducts'

const router = useRouter()
const { products, add, addMany, hasStorageWarning } = useProducts()

const emptyForm = () => ({ name: '', category: '', price: '', quantity: '', allergens: '', image: '' })
const form = reactive(emptyForm())
const feedback = ref('')
const imported = ref([])
let feedbackTimer = null

const categories = computed(() => [...new Set(products.value.map((product) => product.category).filter(Boolean))].sort())

function say(message) {
  feedback.value = message
  clearTimeout(feedbackTimer)
  feedbackTimer = setTimeout(() => (feedback.value = ''), 6000)
}

const formatPrice = (value) =>
  Number.isFinite(value) ? value.toLocaleString(intlLocale(), { style: 'currency', currency: 'EUR' }) : t('catalog.toFix')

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

function addProduct() {
  const name = form.name.trim()
  const ok = add({ ...form })
  say(ok || !hasStorageWarning() ? t('catalog.added', { name }) : t('catalog.storageFull'))
  Object.assign(form, emptyForm())
}

const IMPORT_ERRORS = { empty: 'catalog.importEmpty', 'not-list': 'catalog.importNotList' }

async function importFile(event) {
  const file = event.target.files?.[0]
  if (!file) return
  try {
    imported.value = await parseProductFile(file)
    const invalid = imported.value.filter((row) => !isValidRow(row)).length
    say(invalid ? t('catalog.importPreviewInvalid', { n: invalid }) : t('catalog.importPreviewOk', { n: imported.value.length }))
  } catch (error) {
    imported.value = []
    say(t('catalog.importFailed', { reason: t(IMPORT_ERRORS[error.message] || 'catalog.importUnreadable') }))
  }
  event.target.value = ''
}

function confirmImport() {
  const good = imported.value.filter(isValidRow).map(({ _row, ...row }) => row)
  addMany(good)
  say(t('catalog.importedTags', { n: good.length }))
  imported.value = []
}

onBeforeUnmount(() => clearTimeout(feedbackTimer))
</script>

<template>
  <main class="page-shell">
    <header class="dashboard-topbar">
      <div class="dashboard-breadcrumb">
        <span>{{ t('nav.businessArea') }}</span>
        <span class="breadcrumb-separator">/</span>
        <strong>{{ t('nav.addProducts') }}</strong>
      </div>
    </header>

    <div class="business-page-header page-heading">
      <div>
        <h1>{{ t('products.title') }}</h1>
        <p>{{ t('products.lead') }}</p>
      </div>
    </div>

    <div class="panel-grid">
      <section class="panel">
        <h2>{{ t('products.manual') }}</h2>

        <form class="form-grid" @submit.prevent="addProduct">
          <div class="field full">
            <label for="name">{{ t('catalog.name') }} *</label>
            <input id="name" v-model="form.name" required :placeholder="t('catalog.namePlaceholder')" />
          </div>

          <div class="field">
            <label for="category">{{ t('catalog.category') }}</label>
            <input id="category" v-model="form.category" list="product-categories" :placeholder="t('catalog.categoryPlaceholder')" />
            <datalist id="product-categories">
              <option v-for="category in categories" :key="category" :value="category" />
            </datalist>
          </div>

          <div class="field">
            <label for="price">{{ t('catalog.price') }} *</label>
            <input id="price" v-model="form.price" type="number" min="0" step="0.01" inputmode="decimal" required />
          </div>

          <div class="field">
            <label for="quantity">{{ t('catalog.quantity') }}</label>
            <input id="quantity" v-model="form.quantity" type="number" min="0" step="1" inputmode="numeric" />
          </div>

          <div class="field">
            <label for="allergens">{{ t('catalog.allergens') }}</label>
            <input id="allergens" v-model="form.allergens" :placeholder="t('catalog.allergensPlaceholder')" />
          </div>

          <div class="field full">
            <label for="image">{{ t('catalog.image') }}</label>
            <input id="image" type="file" accept="image/*" @change="onImage" />
            <img v-if="form.image" class="products-preview" :src="form.image" :alt="t('catalog.imagePreview')" />
          </div>

          <div class="field full">
            <button type="submit" class="button-small">{{ t('catalog.addToCatalog') }}</button>
          </div>
        </form>
      </section>

      <section class="panel">
        <h2>{{ t('catalog.importTitle') }}</h2>
        <p>{{ t('products.importHelp') }}</p>

        <div class="field">
          <label for="file">{{ t('products.file') }}</label>
          <input id="file" type="file" accept=".csv,.json,text/csv,application/json" @change="importFile" />
        </div>

        <div v-if="imported.length" class="table-wrap import-preview">
          <table class="data-table">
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
                <td>{{ formatPrice(row.price) }}</td>
                <td>{{ row.quantity }}</td>
              </tr>
            </tbody>
          </table>
        </div>

        <div class="actions">
          <button v-if="imported.length" type="button" class="button-small" @click="confirmImport">{{ t('catalog.confirmImport') }}</button>
          <button type="button" class="button-secondary" @click="router.push('/business/catalogo')">{{ t('products.goCatalog') }}</button>
        </div>
      </section>
    </div>

    <p v-if="feedback" class="feedback" role="status">{{ feedback }}</p>
  </main>
</template>

<style scoped>
.products-preview {
  width: 84px;
  height: 84px;
  border: 1px solid var(--border);
  border-radius: 10px;
  object-fit: cover;
}

.invalid td {
  background: var(--terracotta-pale);
}

.button-small {
  border: 0;
  cursor: pointer;
}

.button-secondary {
  cursor: pointer;
}
</style>
