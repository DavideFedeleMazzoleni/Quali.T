# Quali.T

[![CI](https://github.com/DavideFedeleMazzoleni/Quali.T/actions/workflows/ci.yml/badge.svg)](https://github.com/DavideFedeleMazzoleni/Quali.T/actions/workflows/ci.yml)

Quali.T è un'applicazione mobile per la scoperta dei migliori prodotti locali nella
città di Trento. Permette di cercare prodotti, trovare chi li vende e prenotarli per
il ritiro in negozio. Completano il sistema un web "business" per i negozianti e un
pannello di moderazione per l'operatore del comune.

## 1. Panoramica del progetto

Il progetto Quali.T nasce dal problema di connessione tra attività locali
(trentine) che offrono prodotti di qualità e cittadini che li cercano: manca un
punto unico per scoprire prodotti genuini vicino a sé, conoscere chi li vende e
prenotarli per il ritiro in negozio. Sistema e requisiti sono descritti in
[`docs/requirements.md`](docs/requirements.md) (problema, soluzione, vantaggi e
limiti nella §1; requisiti `RF1`–`RF15`/`RNF1`–`RNF12`, use case `UC-01`–`UC-10`,
user story `US-01`–`US-14` con criteri di accettazione, mockup e matrice di
tracciabilità nelle §2–7). Il perimetro è volutamente locale (città di Trento) e il
ritiro avviene esclusivamente in negozio.

### Team

Account GitHub con contributi nella storia del repository: `Alex-Loca`,
`DavideFedeleMazzoleni`, `Ruby190` (prototipo frontend). Composizione completa del team e ruoli (Product Owner /
Scrum Master a rotazione): da registrare a cura del team;
`AGENTS.md` §11 riporta le decisioni di metodo già ratificate.

## 2. Metodologia di sviluppo (Spec-Driven Development)

Ogni user story viene realizzata in **una sessione separata**, su **un branch
separato** (`feature/us-NN-slug` per le nuove US; i branch esistenti
`feature/us-02` e `feature/us-06` non vengono rinominati, decisione D6 in
`AGENTS.md` §11), con ciclo TDD per singolo acceptance criterion:
test rosso riproducibile → implementazione minima → verde → refactor.

Il flusso per US segue la pipeline SDD documentata in
[`docs/opencode-agents.md`](docs/opencode-agents.md): avvio sul branch
`feature/us-NN-slug` → refinement (AC, scenari Given-When-Then, GAP/CLAR) →
`intent.md` di epica e `spec.md` della US con `docs/oas3.yaml` →
`plan.md` (task con dipendenze, test prima del codice) → implementazione
task per task → review read-only con tabella AC ↔ verifica e checklist DoD →
PR verso `develop`. Gli artefatti chiave passano dai gate umani della
pipeline prima del passo successivo.
Ogni artefatto è versionato nel repo accanto al codice, perché il contesto deve
stare nei file, non nelle sessioni. Il contesto completo per agenti/committenti —
stack reale per branch, mappa dei branch, protocollo di sessione, Definition of
Done — è in [`AGENTS.md`](AGENTS.md); i requisiti normativi sono in
[`docs/requirements.md`](docs/requirements.md): le modifiche significative sono
registrate come `CH-*` nella sua §8, mai applicate in silenzio.

Per l'interfaccia il flusso aggiunge il gate di design descritto in `AGENTS.md` §12: prima le decisioni (`DESIGN.md`, `frontend/design/tokens.css`), poi il catalogo componenti (`frontend/design/library.html`), poi il mockup con wireframe, sei domande e approvazione umana in `frontend/design/MOCKUP-REVIEW.md`, infine l'implementazione con verifica locale (lint, `npm run design:check`, screenshot 1280/390 px, WCAG 2.1 AA). I mockup normativi `MU-Fig.15–25` restano in `docs/requirements.md`: gli scostamenti si approvano in `MOCKUP-REVIEW.md` o si registrano come `CH-*`.

## 3. Architettura e modelli

Lo stack dichiarato a progetto è: backend Node.js/Express/MariaDB/JWT/Docker,
mobile Flutter, web Vue.js, test Jest/Supertest. **Non tutto è già presente, e lo
stato cambia per branch** (dettaglio per branch in `AGENTS.md` §2):

| Ambito | Presente oggi | Solo target (ancora assente) |
| :--- | :--- | :--- |
| Backend | Node ≥ 24 (ESM), Express 5, `dotenv`, `mariadb`, JWT per cittadino/negoziante/operatore con invalidazione tramite `token_version` (`jsonwebtoken`), Google, `csv-parse`/`multer` in `backend/src/`; router per `utenti`, `negozi`, `operatori` e `prodotti`; `Dockerfile` singolo + `docker-compose.yml` locale (MariaDB+backend) | Refresh token, 2FA e invio SMTP reale (fuori scope US-01) |
| Frontend mobile | App Flutter in `mobile/` con registrazione/verifica email, login email/password e Google, registrazione Google con password locale, reset/cambio password e profilo cittadino `MU-Fig.4` | Verifica su device Android/iOS (target di verifica della sessione: web, D8) |
| Frontend web | Vue 3 + Vite in `frontend/`; design system in `DESIGN.md` + `frontend/design/` (token, library, mockup, verifica). Superfici di accesso separate per negoziante e operatore e flussi di login, reset e cambio password collegati alle API (`frontend/src/api/business.js`; proxy Vite in dev, `VITE_API_BASE_URL` negli altri ambienti) | Integrazione completa di dashboard, catalogo e pannello di moderazione oltre i flussi di accesso (US-07/US-10) |
| Test | Jest+Supertest su `develop` (`backend/test`, DB `qualit_test`; script separato `test:integration`, incluso nel job CI backend); Flutter test in `mobile/test` con job CI mobile (`flutter test` + `flutter analyze`) | — |

Struttura principale: `backend/src/` (`app.js`, `db.js`, `index.js`; router
`utenti`, `negozi`, `operatori` e `prodotti` in `routes/`; logica condivisa in
`lib/` e middleware di ruolo in `auth/`), `database/` (`schema.sql`,
`seed.sql`, `migrations/`; guida in `database/README.md`), `frontend/` (Vue;
flussi di accesso collegati alle API e restanti viste in gran parte mock;
design system in `DESIGN.md` + `frontend/design/`), `mobile/` (Flutter:
registrazione, verifica, accesso, Google, reset/cambio password e profilo).
Diagrammi dei componenti e delle classi: regole in
[`docs/diagrams/README.md`](docs/diagrams/README.md); bozze aggiornate in
[`docs/diagrams/componenti.md`](docs/diagrams/componenti.md) e
[`docs/diagrams/classi.md`](docs/diagrams/classi.md), da validare con spunta
umana in review.

## 4. Product backlog e user story

Il backlog completo (priorità, stime in SP, riferimenti RF/UC, dipendenze, sprint)
è in [`docs/backlog.md`](docs/backlog.md); i testi delle US e i criteri di
accettazione (`AC-USNN-YY`) sono normativi in `docs/requirements.md` §5. Sprint 1
(epica accesso-autenticazione) in sintesi:

| ID | User story | SP | Issue | Stato |
| :--- | :--- | :--- | :--- | :--- |
| US-01 | Accesso e autenticazione utenti, negozianti e operatore | 5 | #10 | Implementata — PR #21 in review (completata in `develop` solo dopo merge) |
| US-02 | Registrazione nuovo cittadino | 5 | #1 (milestone Sprint 1) | Completata in `develop` (PR #9 mergiata) |
| US-06 | Registrazione e gestione del profilo negozio | 5 | #2 (milestone Sprint 1) | Completata in `develop` (PR #11 mergiata) |

Una US è «done» solo secondo la Definition of Done canonica in
[`.github/pull_request_template.md`](.github/pull_request_template.md) (test per
ogni AC con evidenza riproducibile, PR approvata da un altro membro, OAS e
backlog aggiornati; ai gate di sprint anche diagrammi e retrospettiva).

## 5. Diario delle iterazioni (Sprint Log)

### Sprint 1 — Epica accesso e autenticazione (in corso)

- **Obiettivo:** completare l'epica `specs/accesso-autenticazione/` (US-01, US-02,
  US-06): registrazione e accesso separati per ruolo (cittadino, negozio,
  operatore), come definito in `specs/accesso-autenticazione/intent.md`.
- **User story:** US-01 (5 SP, implementata nella PR #21 in review; dipendenze
  US-02/US-06 soddisfatte), US-02 (5 SP, completata in `develop` con PR #9,
  Issue #1), US-06 (5 SP, completata in `develop` con PR #11, Issue #2).
  Capacità e velocity: da ricalcolare a chiusura dello sprint.
- **Test e qualità, AI tooling log (prompt e correzioni), retrospettiva:** in
  compilazione a chiusura sprint, secondo il formato del D2.

## 6. Git workflow e convenzioni

- `develop` è la base delle nuove US e il target delle PR; `main` è uno scheletro
  storico senza sessioni (variante GitFlow ridotta, decisione D5 in `AGENTS.md`
  §11; nessun deploy finché non viene aperto uno sprint dedicato).
  `origin/frontend` è solo riferimento estetico: mai base di lavoro, mai merge.
- Branch per US: `feature/us-NN-slug` (nuove US); si lavora **una sola US** per
  sessione e si integra `develop` con merge, mai rebase/force-push di branch
  condivisi (`AGENTS.md` §9).
- Commit in stile convenzionale con ID tracciati, es.
  `feat(utenti): PATCH profilo cittadino [RF4, US-02, AC-US02-01]`; nei commenti
  del codice gli identificatori vanno citati in testa
  (`// US-02 / RF4 / UC-04: ...`, formato in `AGENTS.md` §5).
- PR verso `develop` con il template di repo (tabella AC ↔ verifica con evidenza
  riproducibile); approvazione di un altro membro e merge umano — l'agente può
  aprire la PR con `gh`, mai mergiare (decisione D3).

## 7. Installazione, configurazione ed esecuzione

Prerequisiti: Node.js ≥ 24 (da `engines` in `backend/package.json`) e npm;
MariaDB per il backend su `develop` (vedi `database/README.md`; su `main`
non esistono script SQL).

Backend (entrypoint `backend/src/index.js`; porta `PORT`, default 3000).
Le variabili `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`,
`GOOGLE_CLIENT_IDS`, `REINVIO_ATTESA_SECONDI`, `JWT_SECRET`,
`GOOGLE_MAPS_API_KEY` e `FRONTEND_BASE_URL` vanno impostate in un `.env`
locale copiato da `backend/.env.example` (nel repo stanno solo i nomi, mai
valori reali). `FRONTEND_BASE_URL` è la base pubblica `http(s)` del frontend
usata per costruire i link email assoluti di reset web; in sviluppo il
default `.env.example` è `http://localhost:5173`, coerente con la porta
predefinita di Vite:

```powershell
cd backend
npm ci
npm start
```

Con Docker Compose (alternativa allo stack locale sopra; prerequisito
`backend/.env` copiato da `.env.example` con valori allineati ai default
`qualit`/`qualit`):

```powershell
docker compose up --build
```

MariaDB e backend si avviano insieme; `database/schema.sql` e `seed.sql`
sono applicati solo al primo avvio su volume vuoto. Per azzerare i dati
locali: `docker compose down -v`.

Database di sviluppo: applicare `database/schema.sql` e poi
`database/seed.sql` (guida in `database/README.md`).

Test backend (suite Jest su `develop`): copiare
`backend/.env.test.example` in `backend/.env.test` con le credenziali
dell'utente di test, poi `npm test`. La suite distrugge e ricrea il database
`qualit_test` a ogni run: non puntarla mai al DB di sviluppo.

App mobile (`mobile/`):

```powershell
cd mobile
flutter pub get
flutter test
flutter analyze
flutter run -d edge --dart-define=API_BASE_URL=http://localhost:3000
```

Frontend web (presente su `develop` e sulle feature):

```powershell
cd frontend
npm ci
npm run dev          # sviluppo
npm run design:check # gate design deterministico (colori, alt, token, catalogo)
npm run build        # build statica (gate CI)
```

Design system (dalla root, senza aggiungere dipendenze):

```powershell
npx --yes @google/design.md@0.5.0 lint DESIGN.md
cd frontend
npm run dev   # catalogo: /design/library.html · mockup: /design/mockup.html
```

Con il server di sviluppo attivo, verifiche manuali e screenshot a 1280×720 e
390×844 con `agent-browser` (output in `frontend/design/verifica/`).

## 8. Riferimenti

- Requisiti normativi: [`docs/requirements.md`](docs/requirements.md)
  (RF/RNF/UC/US/AC, mockup, traceability, §8 change `CH-*`).
- Contesto sessioni e decisioni: [`AGENTS.md`](AGENTS.md).
- Design system: [`DESIGN.md`](DESIGN.md); token, library, mockup e revisione in `frontend/design/` (vedi `frontend/design/MOCKUP-REVIEW.md`).
- Backlog: [`docs/backlog.md`](docs/backlog.md) (su `develop`; stati per-branch); contratto API:
  `docs/oas3.yaml` (su `develop`); specifiche: `specs/<area>/<us-slug>/`.
- Repository di riferimento del corso (anno precedente, fonte metodologica non
  bloccante): <https://github.com/unitn-software-engineering/EasyLib>
