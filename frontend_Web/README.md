# Quali.T — Frontend

Frontend Vue 3 + Vite con landing page statica e area riservata per negozianti e operatori comunali.

## Avvio
```bash
npm install
npm run dev
```
Aprire l'indirizzo indicato da Vite. La root `/` mostra la landing page.

## Build
```bash
npm run build
npm run preview
```

## Navigazione
- `index.html` (`#/`): landing page pubblica.
- `app.html#/business/login`: accesso negoziante.
- `app.html#/business/registrazione`: registrazione attività.
- `app.html#/operatori/login`: accesso operatore comunale.
- Dashboard e pagine interne sono protette da controllo ruolo lato frontend.

## Ambito funzionale
- Negoziante: profilo/registrazione, dashboard, catalogo, inserimento manuale, import CSV/JSON, tag suggeriti, promozioni, prenotazioni e conferma ritiro.
- Operatore: dashboard, segnalazioni utenti, segnalazioni negozi, esame e gestione delle segnalazioni.
- Le viste sono prototipi frontend: autenticazione reale, persistenza condivisa, geolocalizzazione, elaborazione server-side e azioni di moderazione devono essere collegate alle API del backend prima della messa in produzione.

## Tracciabilità D1
RF1–RF2 (ruoli e accesso), RF5 (profilo negozio), RF7 (prenotazioni), RF10–RF12 (catalogo/tag/promozioni), RF14–RF15 (valutazioni, segnalazioni e operatore); UC-07–UC-10; US-06–US-10. Le schermate seguono MU-Fig.15–25, con landing, registrazione, dashboard negoziante, catalogo, prenotazioni, dashboard operatore e moderazione.

## Convenzioni di sviluppo frontend

Il frontend è una Single Page Application basata su Vue 3, Vite e Vue Router.
La struttura esistente viene mantenuta per separare responsabilità e ambiti funzionali:

- `src/components/`: componenti condivisi e riutilizzabili.
- `src/view/`: viste organizzate per area pubblica, negoziante e operatore.
- `src/router/`: definizione delle rotte e guardie di navigazione.
- `src/states/`: stato condiviso basato sulla Reactivity API di Vue.
- `src/assets/`: fogli di stile, font e risorse importate dai componenti.
- `public/`: risorse statiche servite direttamente da Vite.

### Regole di qualità

- Usare Composition API e `<script setup>` per i componenti Vue.
- Preferire nomi descrittivi e funzioni con una singola responsabilità.
- Separare gli import di libreria da quelli locali.
- Usare elementi HTML semantici e associare le label ai rispettivi campi.
- Specificare `type` sui pulsanti e testi alternativi significativi sulle immagini.
- Mantenere gli stili per area funzionale in `src/assets/css/` e gli stili locali nei componenti quando strettamente circoscritti.
- Evitare dipendenze da percorsi locali verso `public/`: le risorse pubbliche si referenziano dalla root (ad esempio `/logo.svg`).
- Non introdurre modifiche al comportamento di business durante le attività di sola formattazione e refactoring.


## Dashboard refresh

The authenticated workspace now uses a responsive left navigation and a redesigned business overview. The dashboard reuses the existing Quali.t color variables and the Fraunces/Inter font families; no brand palette or font files were changed. Navigation destinations and existing business routes remain intact.


## Traduzioni (IT / EN / DE)
- I testi stanno in `src/i18n/locales/{it,en,de}.js`; nei componenti si usa `t('chiave')` (da `src/i18n`) o `$t('chiave')` nei template.
- La lingua si cambia dal selettore (navbar, pagine di accesso, pagina Account) e viene ricordata in `localStorage`; al primo accesso si usa la lingua del browser.
- Per aggiungere una lingua: nuovo file in `locales/`, import e voce in `LANGUAGES` in `src/i18n/index.js`.

## Accesso e registrazione con Google
- Copia `.env.example` in `.env` e imposta `VITE_GOOGLE_CLIENT_ID` (OAuth Client ID "Web application", con l'origine del sito tra le "Authorized JavaScript origins").
- Senza Client ID il pulsante resta visibile e spiega cosa configurare.
- Il token Google viene solo decodificato per precompilare nome ed e-mail: **va verificato dal backend** prima di considerare l'utente autenticato.

## Account, orari e catalogo
- `/account`: modifica dati attività, orari, e-mail, password, collegamento Google e lingua.
- Gli orari sono strutturati (7 giorni, chiuso/aperto, fino a 2 fasce con pausa) e validati; vedi `src/utils/hours.js` e `OpeningHours.vue`.
- Catalogo: modifica prodotto (✎ sulla scheda) e quantità rapida (−1/+1/+5/+10 o valore diretto) sulle schede.
- Profilo e prodotti sono salvati in `localStorage` (prototipo): vanno collegati alle API del backend.

## Ritiro parziale e attività itineranti
- Prenotazioni: ogni prodotto ha una spunta; «Conferma ritiro» consegna solo quelli selezionati (stato in memoria, da collegare al backend).
- Registrazione e Account: con «Attività itinerante» ogni giorno di apertura richiede una tappa (`hours[i].place`, testo libero; le coordinate vanno ricavate dal backend).
