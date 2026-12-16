# Quali.T — Frontend

Frontend Vue 3 + Vite con landing page statica e area riservata per negozianti e operatori comunali.
Su `develop` e `feature/us-02` le viste sono un mock **non collegato** a nessuna API (autenticazione finta via `localStorage`): sulla branch `feature/us-06` (PR #11 in review) il form di registrazione negozio chiama già il backend (`src/api/business.js`).

## Avvio
```bash
npm ci
npm run dev
```
Aprire l'indirizzo indicato da Vite. Gli input di build sono `index.html` e `home.html` (landing statiche, stessa pagina) e `app.html` (applicazione Vue).

## Build e gate design
```bash
npm run build
npm run preview
npm run design:check   # gate deterministico: colori grezzi, alt, token, catalogo
```
Prima di modificare la UI leggere `DESIGN.md` (root) e `frontend/design/MOCKUP-REVIEW.md` e seguire il flusso in `AGENTS.md` §12 (decisioni in `DESIGN.md` + `frontend/design/tokens.css`, catalogo in `frontend/design/library.html`, mockup in `frontend/design/mockup.html`, screenshot 1280×720 e 390×844 in `frontend/design/verifica/`).

## Navigazione
- `home.html` / `index.html`: landing page iniziale (token e library del design system, nessuna `styles.css`).
- `app.html#/business/login`: accesso negoziante.
- `app.html#/business/registrazione`: registrazione attività.
- `app.html#/operatori/login`: accesso operatore comunale.
- Dashboard e pagine interne sono protette da controllo ruolo lato frontend (hash router in `src/router/index.js`, ruolo in `localStorage`).

## Ambito funzionale
- Negoziante: profilo/registrazione, dashboard, catalogo, inserimento manuale, import CSV/JSON, tag suggeriti, promozioni, prenotazioni e conferma ritiro.
- Operatore: dashboard, segnalazioni utenti, segnalazioni negozi, esame e gestione delle segnalazioni.
- Le viste sono prototipi frontend: autenticazione reale, persistenza condivisa, geolocalizzazione, elaborazione server-side e azioni di moderazione devono essere collegate alle API del backend prima della messa in produzione (eccezione parziale sulla branch `feature/us-06`, PR #11: form registrazione negozio collegato).

## Tracciabilità D1
RF1–RF2 (ruoli e accesso), RF5 (profilo negozio), RF7 (prenotazioni), RF10–RF12 (catalogo/tag/promozioni), RF14–RF15 (valutazioni, segnalazioni e operatore); UC-07–UC-10; US-06–US-10. Le schermate seguono MU-Fig.15–25, con landing, registrazione, dashboard negoziante, catalogo, prenotazioni, dashboard operatore e moderazione. Gli scostamenti dai mockup normativi si approvano in `frontend/design/MOCKUP-REVIEW.md` o si registrano come `CH-*` in `docs/requirements.md` §8.
