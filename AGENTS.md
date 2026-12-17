# AGENTS.md — Contesto per le sessioni OpenCode

Questo file descrive il contesto operativo del progetto **Quali.T** per le sessioni
future. Va letto insieme a `README.md` e `docs/requirements.md`. Se un'informazione
qui riportata entra in conflitto con i requisiti, prevalgono i requisiti.

Questo file vive in root ed è canonico; `docs/AGENTS.md` è solo un rimando. Lo stato
del codice varia per branch: vedi §2 e §9 — non assumere che ciò che vale su un
branch valga sugli altri.

---

## 1. Cos'è Quali.T

Applicazione mobile per la scoperta dei migliori prodotti locali nella città di
Trento: permette di cercare prodotti, trovare chi li vende e prenotarli per il
ritiro in negozio. Il progetto include anche un'applicazione web "business" per i
negozianti e un pannello di moderazione per l'operatore del comune.

Il perimetro è volutamente locale (città di Trento) e il ritiro avviene
esclusivamente in negozio.

---

## 2. Stack e convenzioni

Stack dichiarato nel `README.md`:

| Ambito | Tecnologie |
| :--- | :--- |
| Backend | Node.js, Express, MariaDB, JWT, Docker, Docker Compose |
| Frontend mobile | Flutter |
| Frontend desktop/web | Vue.js |
| Test | Jest, Supertest |

Stato reale per branch (non assumere uniformità; verifica con `git ls-files` e
`git show <branch>:<path>`):

| Branch | Backend | Frontend web | Database, spec, contratto |
| :--- | :--- | :--- | :--- |
| `main` | Stub `backend/index.js` (Express + dotenv, solo `GET /`) | Assente | Nessuno `database/*.sql`, nessuna `specs/`, nessun `oas3.yaml`; `requirements.md` breve/storico |
| `develop` | `backend/src/` completo (US-02+US-06 mergiate con PR #9/#11): `lib/` (`password.js` parametrico D2, `token.js`, `validazione.js`, `google.js`, `outbox.js`, `errori.js` con `codice`), `routes/utenti.js` (4 POST US-02), `routes/negozi.js` (JWT negoziante, geocoding obbligatoria `CH-ACC-14`, ricerca geografica) e `routes/prodotti.js` (CRUD/import CSV); `src/auth/` resta solo per il JWT (`authenticate.js`), hash negozi unificato D2 in `lib/` (D14); Express 5 ESM + `mariadb` + `google-auth-library` + `jsonwebtoken` + `csv-parse`/`multer`; Jest/Supertest (`npm test`, `npm run test:integration`, DB `qualit_test`); app Flutter minima in `mobile/` (registrazione/verifica/Google, target web D8); `Dockerfile` singolo + `docker-compose.yml` locale (A3 chiusa). JWT solo negoziante (US-01) | `frontend/` Vue con design system da PR #8 (`DESIGN.md`, `frontend/design/`, `npm run design:check`); route business/operatore prevalentemente mock: login negoziante reale (`POST /negozi/login`, token in `localStorage`, D15) e form registrazione collegati (`frontend/src/api/business.js`, proxy Vite in dev); login operatore dimostrativo via `localStorage` | `database/schema.sql`/`seed.sql` unificati (`utente` + `token_verifica_email` + `email_outbox` + `negozio`/`pos`/`pos_neg`/`orario_gior`/`prodotto`; hash D2 per utenti e negozi, D14) + `database/migrations/`; `specs/accesso-autenticazione/` con intent + spec/plan US-02 e US-06; `docs/oas3.yaml` copre `/utenti*`, `/negozi*`, `/prodotti*` e `/health*`. CI: backend `npm test` + `test:integration` con servizio MariaDB 11, frontend `design:check` + build; job mobile Flutter (`flutter test` + `flutter analyze`, D8); job `compose` con validazione `docker compose config` |
| `feature/us-02` (mergiato con PR #9, branch eliminato) | **US-02 completata**: contenuti ora in `develop` (vedi riga sopra); a suo tempo: `backend/src/` con `lib/` (`password.js` scrypt parametrizzati, `password-comuni.js`, `token.js`, `validazione.js`, `google.js`, `outbox.js`, `errori.js` con `codice`), `routes/utenti.js` con i soli 4 `POST` US-02 (PATCH rimossi); Express 5 ESM + `mariadb` + `google-auth-library`; test Jest/Supertest (`npm test`, DB `qualit_test`); app Flutter minima in `mobile/` (registrazione/verifica/Google, target web D8); `Dockerfile` singolo, **nessun compose**. JWT: assente (US-01) | Mock non collegato, design framework presente (come `develop` pre-merge) | `database/schema.sql`/`seed.sql` riscritti: `utente` + `token_verifica_email` + `email_outbox` + `negozio` minimale, hash scrypt nel seed; `specs/accesso-autenticazione/` con intent + spec/plan US-02 implementati (log di esecuzione nel plan); `docs/oas3.yaml` allineato all'implementazione (T-15) |
| `feature/us-06` (mergiato con PR #11, branch eliminato) | **US-06 implementata**: contenuti ora in `develop` (vedi riga sopra); a suo tempo: `backend/src/` con `routes/negozi.js` + `routes/prodotti.js`, `src/auth/` (hash `scrypt$salt$key` **senza parametri codificati** (divergenza D2, chiusa dal D14); JWT negoziante con `jsonwebtoken`: registrazione/login/`me`/cambio password), `src/negozi/` (validazione, geocoding obbligatoria `CH-ACC-14`, ricerca geografica, catalogo), `src/middleware/rate-limit.js`; dipendenze `csv-parse`, `multer`; test Jest/Supertest (`npm test` + `npm run test:integration`, adeguamento D1 già fatto) | Allineato al design system di `develop` (merge 2026-12-16: `DESIGN.md`, `frontend/design/`, `npm run design:check`); il form di registrazione negozio è collegato all'API (`frontend/src/api/business.js`, `VITE_API_BASE_URL`) | `database/schema.sql` **unificato** (`utente` + `negozio`/`pos`/`pos_neg`/`orario_gior`; `pos` con `via`/`civico`/`comune`/`cap`/`latitudine`/`longitudine`, unicità sui quattro campi, `CH-ACC-14`) + `database/migrations/` (`2026-12-10-public-pilot.sql`, `2026-12-13-merchant-hardening.sql`); `docs/oas3.yaml` copre `/utenti*` (US-02) **e** `/negozi*` (`/negozi/login`, `/negozi/me`, `/negozi/me/password`, `/negozi/ricerca`, `/negozi/{id}`); `specs/.../us-06-registrazione-negozio/` implementata + spec/plan US-02 (canoniche, ora in `develop`); `docs/requirements.md` §8 con `CH-ACC-14`; backlog: US-02 e US-06 entrambe Completate in `develop`. App Flutter presente in `develop` (da US-02) |
| `origin/frontend` | Assente (layout root pre-integrazione) | Prototipo Vite/Vue storico, storia git non correlata | Solo riferimento estetico: mai base di lavoro, mai merge diretto |

`docker-compose.yml` esiste solo su `develop` (chiusura A3): su `main` resta
assente. I branch `feature/us-02`/`feature/us-06` sono stati mergiati in
`develop` ed eliminati. App Flutter (`mobile/`),
Jest/Supertest backend e schema unificato esistono su `develop`; su `main`
restano target dichiarati (D1, `CH-ACC-13`). Non assumere file, configurazioni
o dipendenze che non esistono sul branch attivo.

`main` è uno scheletro storico: la sua documentazione (`README.md`,
`docs/AGENTS.md`) non è il contesto canonico e non va usata per le sessioni; il
contesto aggiornato vive su `develop`.

Convenzioni osservabili nel codice delle feature (`backend/src/`; su
`main`/`develop` il backend è lo stub `backend/index.js` con solo `GET /`):

- Backend organizzato per risorsa: un router per risorsa in `src/routes/`
  (es. `src/routes/utenti.js`), montato in `src/app.js` con `app.use("/<risorsa>", router)`.
- `src/index.js` è l'entrypoint: carica `dotenv/config` e avvia il server sulla
  porta `PORT` (default `3000`).
- `src/db.js` espone un pool MariaDB condiviso; le credenziali arrivano dalle
  variabili d'ambiente `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`
  (default: `127.0.0.1`, `3306`, `root`, vuota, `qualit`).
- Query parametrizzate (`?`) tramite `pool.getConnection()` con `release()` nel
  `finally`.
- Risposte ed errori in JSON; sulle feature con contratto US-02/US-06 la forma
  dell'errore è `{ "error": "...", "codice": "..." }` con `codice` stabile in
  maiuscolo snake case (`CH-ACC-11`); status code espliciti (`201`, `400`,
  `404`, `409`, `500`).
- Commenti e messaggi in italiano; i commenti nel codice citano gli
  identificatori dei requisiti (es. `// US-02 / RF4 / UC-04: ...`).

Non introdurre nuove convenzioni architetturali (livelli, pattern, librerie,
strutture di cartelle) senza una decisione esplicita: questo file documenta solo
ciò che esiste o che è già richiesto.

---

## 3. Vincoli espliciti

Vincoli ricavati da `docs/requirements.md`. Sono requisiti, non suggerimenti.

### Ruoli e account
- Tre tipologie di account: **cittadino**, **negozio**, **operatore**.
- Nessun vincolo di unicità reciproca tra account cittadino e negozio: la stessa
  e-mail può essere associata a entrambi i profili.
- L'account operatore è **unico e condiviso** tra gli addetti del comune.
- L'indirizzo di un negozio (via + civico) deve essere univoco.

### Funzionalità
- Gli utenti non registrati accedono a una versione limitata: lista della spesa
  locale, consultazione negozi e prodotti.
- La lista della spesa è salvata sul dispositivo e consultabile **offline in sola
  lettura**; le operazioni che richiedono il server devono segnalare la limitazione.
- Le prenotazioni riservano temporaneamente la quantità disponibile; il ritiro
  viene confermato dal negoziante; le prenotazioni concluse/scadute restano
  consultabili nello storico.
- Il negoziante può inserire prodotti manualmente o importarli da CSV/JSON, con
  validazione e segnalazione degli errori (fino a 500 prodotti in meno di 5 s).
- Le categorie/tag dei prodotti sono assegnati automaticamente, con possibilità
  di rettifica manuale.
- Le promozioni hanno tipologia, valore (percentuale o prezzo promozionale),
  date di validità ed eventuali condizioni.
- Valutazioni reciproche tra cittadini e negozi, con segnalazione di criticità;
  gli utenti sotto una soglia di rating possono essere bloccati dalla prenotazione.
- L'operatore gestisce le segnalazioni in forma anonimizzata.

### Sicurezza, privacy e accessibilità
- Comunicazioni client-server solo su HTTPS/TLS 1.3; dati personali e credenziali
  conformi al GDPR.
- La posizione GPS non va memorizzata in modo persistente: è elaborata solo in
  memoria per il tempo della richiesta e poi scartata.
- Nessuna profilazione commerciale non autorizzata; nessuno storico persistente
  dei tracciamenti GPS; segnalazioni trattate in forma anonimizzata.
- UI mobile e web conforme a WCAG 2.1 livello AA.
- Lingua italiana predefinita, con inglese e tedesco per l'app mobile e cambio
  lingua immediato.
- App mobile cittadino: Android 10+ e iOS 15+.
- L'interfaccia negoziante deve essere utilizzabile da Chrome, Firefox, Safari ed
  Edge, con le operazioni frequenti a non più di 3 clic dalla dashboard.
- Nessuna sponsorizzazione a pagamento nel posizionamento di negozi e risultati.

### Prestazioni
- Ricerca prodotti/negozi: risposta < 2 s nel 95% delle richieste su 4G/5G.
- Backend: fino a 2.500 utenti contemporanei e almeno 50 transazioni di
  prenotazione/ritiro al minuto, con risposta < 3 s.
- Disponibilità del servizio: 99,5% su base mensile, con manutenzioni programmate
  comunicate con almeno 24 ore di preavviso e di durata massima di un'ora.
- Percorso di ricerca e prenotazione completabile in massimo 4 tocchi/passaggi,
  con SUS >= 75/100.

---

## 4. Dove trovare requisiti e artefatti

| Cosa | Dove |
| :--- | :--- |
| Requisiti funzionali e non funzionali, use case, user story, acceptance criteria, mockup, matrice di tracciabilità | `docs/requirements.md` |
| Documento sorgente D1 | Nessun PDF versionato nel repository: la fonte in repo è `docs/requirements.md` (estratto D1, Rev. 1.0) |
| Documenti sorgente locali (D1, D2, PDF SDD) | `info/` — non versionata (`.gitignore`), solo copia locale; la fonte normativa in repo resta `docs/requirements.md` |
| Contesto per agenti (canonico) | `AGENTS.md` in root (`docs/AGENTS.md` è solo un rimando) |
| Schema del database (su `develop`; assente su `main`) | `database/schema.sql` — vedi `database/README.md` |
| Dati di esempio (su `develop`; password di prova, solo sviluppo) | `database/seed.sql` |
| Migration per database esistenti (introdotte dalla sessione US-06, ora in `develop`) | `database/migrations/*.sql` — da applicare in ordine cronologico su DB già creati; le installazioni nuove usano `database/schema.sql` |
| Snapshot legacy (crea il DB `Prototipo`: **non eseguire** come schema `qualit`) | `database/Prototipo_Finale_20261007.sql` |
| Guida ai file SQL (assente su `main`, dove manca `database/`) | `database/README.md` |
| Specifiche per area funzionale | `specs/<area>/` (es. `specs/accesso-autenticazione/`; su `develop` presenti `intent.md` e le spec/plan delle US mergiate) |
| Specifica di una singola user story (stato dichiarato in testa a spec/plan) | `specs/<area>/<us-slug>/` (es. `specs/accesso-autenticazione/us-02-registrazione-cittadino/`; US-02 e US-06 completate e mergiate in `develop`) |
| Specifica OpenAPI 3 delle API (su `develop`; copre `/utenti*` US-02, `/negozi*` US-06, `/prodotti*` e `/health*`) | `docs/oas3.yaml` |
| Backlog delle US con stati (su `develop`; gli stati sono per-branch) | `docs/backlog.md` |
| Definition of Done di progetto (canonica; da verificare prima di chiudere issue/PR) | `.github/pull_request_template.md` (sezione "Definition of Done") |
| Diagrammi dei componenti e delle classi (aggiornati a fine sprint) | `docs/diagrams/` (indice: `docs/diagrams/README.md`) |
| Contesto generico e stack | `README.md` |
| Codice backend | `backend/src/` su `develop`; `backend/index.js` (stub) su `main` |
| Design system (contratto, token, catalogo, mockup) | `DESIGN.md` in root; `frontend/design/tokens.css`, `library.css`, `library.html`, `mockup.html`, `MOCKUP-REVIEW.md`; screenshot in `frontend/design/verifica/` |
| Controllo deterministico del design | `frontend/scripts/check-design.mjs` (`cd frontend; npm run design:check`) |
| Pipeline AI-native OpenCode (agenti, comandi, gate, permessi, check CI) | `.opencode/opencode.jsonc`, `.opencode/agents/`, `.opencode/commands/`, `.github/workflows/opencode-review.yml`; documentazione in `docs/opencode-agents.md` (decisioni `D16`, `D17`) |

Contenuti di `docs/requirements.md`:

1. Descrizione del progetto (problema, soluzione, vantaggi, limiti).
2. Requisiti funzionali `RF1`–`RF15`.
3. Requisiti non funzionali `RNF1`–`RNF12`.
4. Use case `UC-01`–`UC-10` con diagrammi.
5. User story `US-01`–`US-14` con acceptance criteria.
6. Design front-end: mockup `MU-Fig.1a`–`MU-Fig.25`.
7. Traceability matrix RF/RNF → UC → US → AC → Mockup.
8. Gestione delle modifiche post-baseline (`CH-*`).

Il D1 è un **living artifact** dopo la baseline: le modifiche significative vanno
tracciate in GitHub come issue/PR e riportate nella sezione 8 di
`docs/requirements.md`, con impact analysis sugli artefatti successivi (codice e
test solo se già esistenti).

---

## 5. Come citare gli identificatori

Usa sempre gli identificatori esatti e non rinumerarli. Non inventare ID nuovi:
se serve un requisito non presente, va prima discusso e aggiunto ai requisiti con
la procedura di change.

| Tipo | Formato | Esempi |
| :--- | :--- | :--- |
| Requisito funzionale | `RF<n>` senza zeri iniziali | `RF1`, `RF6`, `RF15` |
| Requisito non funzionale | `RNF<n>` | `RNF1`, `RNF11` |
| Use case | `UC-<due cifre>` | `UC-01`, `UC-10` |
| User story | `US-<due cifre>` | `US-01`, `US-14` |
| Acceptance criterion | `AC-US<cifre US>-<due cifre>` | `AC-US01-01`, `AC-US14-02` |
| Mockup | `MU-Fig.<n>` con eventuale lettera | `MU-Fig.1a`, `MU-Fig.15` |
| Change post-baseline | `CH-<sigla>-<n>` | `CH-EASY-01` |

Regole pratiche:

- Un AC appartiene sempre a una US: `AC-US07-03` è il terzo criterio di `US-07`.
  Non usare forme come `AC-07-03` o `US7`.
- Quando colleghi una US ai requisiti, riporta sia RF/RNF sia UC come nella
  sezione 5 dei requisiti, es. `US-02 — Collegamenti: RF1, RF4; UC-04`.
- Nei commenti del codice e nelle specifiche cita gli identificatori in testa alla
  parte interessata, seguendo lo stile già presente:
  `// US-02 / RF4 / UC-04: creazione account cittadino`.
- Nei messaggi di commit, nelle PR e nelle spec indica gli ID impattati
  (es. `feat(utenti): PATCH profilo cittadino [RF4, US-02, AC-US02-01]`).
- Se un requisito non ha artefatti collegati, non inventarne: la matrice di
  tracciabilità ammette collegamenti mancanti solo se non applicabili o motivati.
- Le modifiche a requisiti/UC/US/AC/mockup vanno registrate come change nella
  sezione 8, non applicate silenziosamente.

---

## 6. Template per gli `intent.md`

Ogni area funzionale (epica) in `specs/<area>/` deve avere un file `intent.md`
che descrive il problema e il risultato atteso prima della stesura delle user
story. Usare il seguente template, sostituendo i segnaposto e mantenendo l'ordine
delle sezioni. Nella sezione "Vincoli" va indicata anche l'eventuale Definition
of Done specifica dell'epica, da intendersi come estensione della DoD di
progetto (`.github/pull_request_template.md`), non come sua sostituzione.

```markdown
# Intent: <titolo dell'epica o dell'area funzionale>
Autore: <autore>. Stato: <bozza | in revisione | approvato>.

## Problema
Descrivere la situazione attuale: il bisogno non coperto, le funzionalità o le
user story già esistenti e la lacuna che l'epica deve colmare.

## Risultato atteso
Descrivere il comportamento osservabile al completamento dell'epica: cosa deve
poter fare l'attore, quale stato deve raggiungere il sistema e quali effetti
sono attesi.

## Attori
Elencare gli attori coinvolti indicando per ciascuno il ruolo (principale o
secondario) e la relazione con il sistema.

## Riferimenti
Elencare gli identificatori esistenti coinvolti (RF, RNF, UC, US, AC, mockup)
senza ripeterne il contenuto e senza crearne di nuovi.

## Vincoli
Riportare i limiti che la soluzione deve rispettare: requisiti non funzionali,
regole di dominio, dipendenze da componenti già realizzati ed elementi
esplicitamente fuori scope.

## Domande aperte
Elencare i punti non ancora decisi e, per ciascuno, l'impatto sulla
progettazione o l'artefatto da cui dipende la risposta.
```

---

## 7. Regole operative per la sessione

- Prima di implementare, individua gli identificatori coinvolti e verifica la
  riga corrispondente nella traceability matrix.
- Prima di dichiarare chiuso un issue o una PR, verifica la Definition of Done
  di progetto (`.github/pull_request_template.md`, sezione "Definition of Done")
  voce per voce e riporta l'esito nella tabella AC ↔ verifica della PR; le voci
  non applicabili vanno marcate N/A con motivazione. Le DoD di epica o di user
  story (intent, spec, plan) sono aggiuntive, non sostitutive.
- Nella tabella AC ↔ verifica ogni voce deve citare evidenza riproducibile
  (file di test e caso, comando eseguito con esito, oppure esempio
  richiesta/risposta per una verifica manuale): un'attestazione generica senza
  riscontro non è una verifica.
- Per gli RNF pertinenti documenta metodo, esito e limiti della verifica. Gli
  RNF di misura (prestazioni, scalabilità, accessibilità/SUS) sono di
  competenza delle US-11…US-14: per le altre US vanno marcati N/A con rimando
  a tali US, non spuntati come verificati in locale.
- Se `gh` è installato e autenticato (`gh auth status` positivo), l'agente può
  aprire la PR verso `develop` con il template compilato e verificare gli
  esiti CI (la CI gira anche sui push `feature/**`); l'approvazione resta di
  un altro membro. Il login di `gh` è un atto interattivo dell'utente: non
  inserire mai credenziali in repository, chat o script.
- Non aggiungere dipendenze o scelte architetturali non presenti nello stack o
  non richieste esplicitamente.
- Mantieni italiano per documentazione, commenti, messaggi utente e nomi dei
  campi già esistenti (es. `id_utente`, `pw`, `punti`); non rinominare campi o
  endpoint esistenti senza richiesta esplicita.
- Aggiorna la documentazione quando il comportamento cambia; non duplicare
  i requisiti in altri file. Ogni spec dichiara l'`Impatto documentale`, ogni plan
  contiene un task finale `T-DOCS` eseguito da `spec-writer`, la review ha una sezione
  obbligatoria di coerenza documentale e `/pr` non apre la PR senza evidenza di chiusura
  o `N/A` motivati. Sono bloccanti le affermazioni fattualmente false su setup, stato US,
  architettura, contratti, variabili/comandi o procedure; i file normativi restano
  soggetti ad `ask`/gate (decisione D18).
- Considera `specs/` come punto di partenza per nuove specifiche, una cartella per
  area e una per user story, citando gli ID interessati.
- La specifica OpenAPI 3 vive in `docs/oas3.yaml` (presente su `develop`).
  All'avvio di una sessione TDD descrive il **target** della US derivato dalla
  spec — non leggerla come documentazione delle rotte esistenti a inizio
  sessione; durante la sessione va aggiornata per ogni endpoint nuovo o
  modificato e, a chiusura, allineata all'implementazione reale (come il task
  T-15 per US-02).
- Segnala esplicitamente le lacune su questo branch: parti dello stack dichiarate ma
  assenti, gap spec↔codice, harness di test mancanti o non ancora configurati.

---

## 8. Comandi utili

Comandi esistenti, per area (Node >= 24 richiesto dal backend; verifica sempre gli
script in `backend/package.json` / `frontend/package.json` del branch attivo):

```powershell
# Backend su develop (entrypoint backend/src/index.js; su main resta lo stub backend/index.js)
cd backend
npm ci
npm start
```

Alternativa con Docker Compose dalla root (prerequisito: `backend/.env`):

```powershell
docker compose up --build   # MariaDB + backend, init schema/seed al primo avvio
docker compose down -v      # ferma lo stack e azzera il volume dati locale
```

Variabili d'ambiente backend (con default indicati in `src/db.js` e
`src/index.js` su `develop`; `backend/index.js` su `main`):
`PORT`, `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`,
`GOOGLE_CLIENT_IDS`, `REINVIO_ATTESA_SECONDI`, `JWT_SECRET` e
`GOOGLE_MAPS_API_KEY` — vedi `backend/.env.example`.

Test backend su `develop`: `npm test` (Jest + Supertest su DB `qualit_test`,
configurazione in `backend/.env.test`, vedi `.env.test.example`) e
`npm run test:integration`. Su `main` non esiste alcuno script `test`:
non inventarli senza richiesta esplicita. Mobile US-02:
`flutter test` + `flutter analyze` in `mobile/`.

Frontend web (presente su `develop`):

```powershell
cd frontend
npm ci
npm run dev          # Vite in sviluppo (mock non collegato, salvo form registrazione e login negoziante che usano src/api/business.js)
npm run design:check # gate design deterministico
npm run build        # build statica: è il gate CI del frontend
```

Database: vedi `database/README.md` (su `main` non esistono script SQL).

Design system (dalla root, senza nuove dipendenze):

```powershell
npx --yes @google/design.md@0.5.0 lint DESIGN.md   # struttura e token di DESIGN.md
cd frontend
npm run design:check                              # colori grezzi, alt, catalogo, token
npm run dev                                       # poi /design/library.html e /design/mockup.html
# screenshot con agent-browser a 1280x720 e 390x844 in frontend/design/verifica/
```

Pipeline AI-native OpenCode (dalla root; dettagli e gate in `docs/opencode-agents.md`):

```text
/us-start US-NN       # branch feature/us-NN-slug da develop (sequenziale, niente worktree)
/refine US-NN         # refinement + AC + GAP/CLAR (bozza) → /gate <refinement.md>
/spec US-NN           # intent/spec.md + estensione docs/oas3.yaml (bozza) → /gate <spec.md>
/plan US-NN           # plan.md con task TDD (bozza) → /gate <plan.md>
/implement US-NN      # TDD task per task + T-DOCS finale di spec-writer
/review US-NN         # AC ↔ verifica, coerenza documentale, DoD, verdetto in review.md
/pr US-NN             # push + gh pr create --base develop (solo umano fa approvazione e merge)
```

Verifica locale di agenti e configurazione: `opencode debug agents`,
`opencode debug config`, `opencode models`.

---

## 9. Mappa dei branch e avvio di una sessione

| Branch | Ruolo |
| :--- | :--- |
| `main` | Storico/scheletro. Nessuna sessione parte da qui |
| `develop` | Base per le nuove US (dopo l'allineamento: questo `AGENTS.md`, README e `.gitignore` canonici in root; CI v5 con gate `design:check`; design system PR #8). Target delle PR |
| `feature/us-02`, `feature/us-06` | Branch storici delle sessioni TDD US-02 e US-06: entrambi **mergiati in `develop`** (PR #9 e PR #11) ed eliminati dai remote. Spec/plan/OAS canonici sono ora in `develop`; stato per branch in §2 |
| `origin/frontend` | Riferimento estetico congelato (storia non correlata). Mai base di lavoro, mai merge diretto |

Ogni sessione per singola US parte da un branch `feature/us-NN-slug` aggiornato
(merge di `develop`, mai rebase/force-push di branch condivisi) e lavora **una sola
US**. In caso di conflitti CI/frontend in merge: vince `develop` (CI v5 senza
`hashFiles()` negli `if:` di job; gate design `design:check`; fix frontend),
codice e spec della feature restano; la documentazione della feature va
riallineata allo schema reale risultante (questo file §2).

Regola per il merge futuro in `develop` (solo annotata qui, non eseguita): la prima
US mergiata porta con sé requirements/OAS/AGENTS aggiornati; la seconda scarta i
commit docs duplicati (stesso contenuto, hash diversi) e mergia solo il suo
codice/spec.

---

## 10. Protocollo per singola sessione TDD

Ogni sessione realizza **una** US su **un** branch, con ciclo TDD per singolo AC
(test rosso riproducibile → implementazione minima → verde → refactor). Prima di
scrivere codice:

1. Dichiara nel report: branch, base SHA, US e AC in scope (`AC-USNN-YY` elencati),
   file di input letti (intent/spec/plan della US, sezioni di `docs/oas3.yaml`,
   righe di `docs/requirements.md` e traceability).
2. Rispetta la whitelist di scope derivata da spec/plan della US. Fuori scope di
   default: altre US, dipendenze non in spec/plan, rinomine di campi legacy
   (`pw`, `punti`, `id_utente`), modifiche normative a requisiti/UC/US/AC senza
   registrazione `CH-*` in `docs/requirements.md` §8.
3. Per ogni AC: evidenza riproducibile in tabella AC ↔ verifica (file+caso di test,
   oppure comando con esito, oppure esempio richiesta/risposta per verifica
   manuale), come da DoD in `.github/pull_request_template.md`.
4. Fermati e segnala — senza improvvisare — su: conflitti spec↔requisiti,
   decisioni di §11 non ratificate che impattano l'AC, prerequisiti ambiente mancanti
   (MariaDB, Flutter SDK, credenziali Google).
5. Chiudi con: `git diff --stat` coerente con la whitelist dichiarata, test verdi
   (o N/A motivati), `docs/oas3.yaml` aggiornato per gli endpoint toccati, task finale
   `T-DOCS` eseguito con report documento per documento (o `N/A` motivati nella spec),
   sezione di coerenza documentale esplicitata in review e backlog **non** marcato Done
   senza merge e DoD completa. Prima del merge, la documentazione descrive lo stato reale
   del branch/PR, non dichiara la US completata in `develop`.

---

## 11. Decisioni di progetto e stato

Le divergenze A1, A2 e A3 sono chiuse: A1/A2 dalle decisioni ratificate D1 e D2;
A3 con il `docker-compose.yml` locale e il relativo smoke test (2026-12-16).
Le decisioni ratificate valgono come default per le sessioni TDD successive; una
modifica richiede una nuova decisione registrata qui o come `CH-*` in
`docs/requirements.md` §8.

| ID | Divergenza | Dove risulta | Stato / default |
| :--- | :--- | :--- | :--- |
| A1 | Harness test backend: Jest + Supertest (pianificato) vs `node:test` (usato su `feature/us-06`) | Plan US-02 Q9/T-03; `backend/package.json` di `feature/us-06`; DoD intent epica | **Chiusa da D1 e attuata**: Jest + Supertest su `feature/us-02` e su `feature/us-06` (riscrittura `fb0f24e`); `node:test` non è più usato su `feature/us-06` |
| A2 | Formato hash password: `scrypt$16384$8$1$salt$key` (parametri codificati) vs `scrypt$salt$key` (default Node impliciti) | Plan US-02 Q2/T-06; `backend/src/auth/password.js` su `feature/us-06` | **Chiusa da D2**: formato con parametri codificati; attuato su `feature/us-02` e, con la riscrittura secca D14, anche per i negozi in `develop`: `src/auth/password.js` eliminato, seed demo rigenerato, nessun fallback legacy (nessun dato reale da migrare) |
| A3 | `docker-compose.yml` dichiarato in stack ma assente su tutti i branch | `README.md` (stack target) | **Chiusa (2026-12-16)**: `docker-compose.yml` in root (MariaDB 11 + backend, init schema/seed su volume vuoto), validato in CI con `docker compose config`; smoke test locale eseguito il 2026-12-16 (`docker compose up --build`: `GET /health/ready` 200 e login demo negozio OK, poi `docker compose down`; Docker 29.10.2 / Compose v5.8.1) |

### Esiti ratificati (sessione di riallineamento SDD, 2026-12-15)

Decisioni assunte dal team in sede di approvazione del piano di riallineamento.
Valgono come default per le sessioni TDD successive; una modifica richiede una
nuova decisione registrata qui o come `CH-*` in `docs/requirements.md` §8.

| ID | Decisione ratificata |
| :--- | :--- |
| D1 (= A1) | Harness test backend **Jest + Supertest** per tutte le US. `feature/us-06`, che usava `node:test`, si è adeguata nella sua sessione TDD (`fb0f24e`); resta da allineare il branch a `develop`/US-02. |
| D2 (= A2) | Formato hash password `scrypt$16384$8$1$<salt>$<hash>` con parametri codificati (plan US-02 Q2/T-06). Attuato su `feature/us-02` e anche per i negozi con la riscrittura secca D14 (modulo unico `lib/password.js`; policy CH-ACC-07 allineata anche a registrazione e cambio password negozio). |
| D3 | L'agente può eseguire commit e aprire la PR verso `develop` con `gh` (se installato e autenticato); **il merge resta sempre umano**, con approvazione di un altro membro (§7). |
| D4 | Sprint Backlog in doppia forma leggera: milestone GitHub «Sprint 1» come indice delle Issue dello sprint + `docs/backlog.md` come documento di progetto (D2). |
| D5 | GitFlow ridotto: le PR si chiudono su `develop`; `main` resta ramo storico senza deploy finché non viene aperto uno sprint dedicato. La variante è dichiarata nel `README.md` §6 (Git Workflow) e va riportata nel D2. |
| D6 | Naming dei nuovi branch: `feature/us-NN-slug` (allineato al template PR). I branch esistenti `feature/us-02` e `feature/us-06` non vengono rinominati. |
| D7 | Google per `AC-US02-05`: la verifica automatizzata usa JWKS firmate in locale e `GOOGLE_CLIENT_IDS=test-client-id`; non serve un progetto Google Cloud per `npm test`. I client ID reali servono solo alla verifica manuale di Google Sign-In e restano rimandati. |
| D8 | Flutter per US-02: target di verifica = `flutter test` più il target web (Edge). Android SDK/emulatore restano rimandati (richiedono JDK 17 accanto al JDK 25 presente) e non bloccano alcun AC; Chrome non è richiesto, `flutter test` non apre device. |
| D9 | CI backend: il job usa un servizio `mariadb:11` con database `qualit_test` e credenziali di test passate come variabili d'ambiente, non da `backend/.env.test` (che resta gitignored e solo locale). |
| D10 | Design system con metodo "prima si decide, poi si genera": `DESIGN.md` (contratto) e `frontend/design/tokens.css` (valori) come fonte unica; `frontend/design/library.html` catalogo dei componenti; `frontend/design/mockup.html` e `MOCKUP-REVIEW.md` per la revisione umana. I mockup MU-Fig.15–25 restano normativi: ogni scostamento va approvato in `MOCKUP-REVIEW.md` o registrato come `CH-*` in `docs/requirements.md` §8. |
| D11 | Perimetro iniziale del design framework: solo prototipo web business/operatore e landing; app mobile Flutter rimandata. Identità visiva esistente (verde/crema/terracotta, Fraunces/Inter) mantenuta e corretta sui contrasti (WCAG 2.1 AA, RNF7); nessun tema scuro. |
| D12 | Tooling design via `npx`/CLI (`@google/design.md@0.5.0`, `agent-browser`), nessuna dipendenza nuova in `package.json`; il gate deterministico `npm run design:check` e il lint `DESIGN.md` girano in CI. |
| D13 | Migrazione incrementale: token, base e componenti condivisi subito nel ramo design; il resto del prototipo e le nuove schermate si allineano per slice/US, rimuovendo i CSS per-pagina vuoti e gli alias legacy solo a migrazione completata. |
| D14 | Password negozio unificata a D2 con **riscrittura secca** (2026-12-16): un solo modulo `backend/src/lib/password.js` (hash e policy ASVS CH-ACC-07) per utenti e negozi, `src/auth/password*.js` eliminati, nessun fallback per gli hash legacy `scrypt$salt$key`. Impatto solo su DB locali/seed, rigenerati; nessun dato reale da migrare. |
| D15 | Login negoziante web reale con JWT in `localStorage` (chiave `qualit-token`, già letta da `src/api/business.js`) (2026-12-16): la guardia router richiede ruolo+token (sola presenza lato client, autorità server); in dev chiamate API via proxy Vite same-origin (niente CORS né nuove dipendenze backend), altrove serve `VITE_API_BASE_URL`. Rischio residuo accettato per il prototipo: token in localStorage, scadenza non verificata lato client; cookie httpOnly rimandato a decisione dedicata. Login operatore resta dimostrativo e dichiarato in UI (US-01/US-10). |
| D16 | Pipeline AI-native OpenCode (2026-12-17), derivata da SDD pp. 77–82 (documento locale non versionato): 7 agenti in `.opencode/agents/` con effort per variante (`provider/model#variant`), `trade-coordinator` come `default_agent` e unico primary orchestratore, specialisti `requirements-engineer`, `spec-writer`, `plan-writer`, `backend-developer`, `frontend-developer` come subagent, `reviewer` (`mode: all`) read-only; 8 comandi in `.opencode/commands/` (`/us-start`, `/refine`, `/gate`, `/spec`, `/plan`, `/implement`, `/review`, `/pr`). Vincoli: ambiente sequenziale (una US alla volta, nessun worktree), nessun agente separato per i test (TDD eseguito dagli sviluppatori), domande aperte come gate bloccante (l'artefatto resta `bozza` finché non sono chiuse e solo l'umano approva con `/gate`), merge/approvazione PR/rebase/force-push negati agli agenti dai permessi globali, modifica di `docs/requirements.md`, `AGENTS.md` e `.github/pull_request_template.md` soggetta ad `ask`. Check CI `ai-review (reviewer)` in `.github/workflows/opencode-review.yml` (`opencode run --agent reviewer`, esito bloccante se il verdetto non è `VERDETTO: APPROVATO`). Dettagli e limiti in `docs/opencode-agents.md`. |
| D17 | Pipeline OpenCode su **Google Vertex AI** (2026-12-17), progetto `cdg-2026-disi-ingsoftware-allo`, location `global`, in sostituzione dei modelli gratuiti `opencode/*-free` (limiti non sufficienti). Suddivisione scelta dopo il cross-check Artificial Analysis/Vertex: `muse-ember-1.1` per 6 agenti con effort `low` (coordinator), `medium` (plan-writer), `high` (requirements-engineer, spec-writer, backend-developer, frontend-developer); `deepseek-ai/deepseek-v4.1-flash-1017-maas` solo per `reviewer` (toggle reasoning, nessun effort), una chiamata per PR per avere un modello indipendente. Evidenza: AA cost/task $0,0773 Ember 1.1 (max) vs $0,86 DeepSeek 1214 (max) a parità di Intelligence Index 41; Haiku 5.5 $1,87 e Gemini 3.8 Flash $3,02, quindi scartati. Prezzi Vertex: Ember $0,07/$0,35/$0,002 per 1M; DeepSeek 1017 $0,30/$1,20/$0,006. CI `ai-review`: autenticazione con Workload Identity Federation (`google-github-actions/auth`, `id-token: write`), variabili di repository `GCP_WIF_PROVIDER` e `GCP_SERVICE_ACCOUNT`, rimozione di `OPENCODE_API_KEY`, blocco esplicito delle PR da fork prima dell'autenticazione. Rischi annotati: modelli `beta`, AA ha misurato DeepSeek 1214 vs Vertex 1017, AA non pubblica dati per effort Ember sotto `max`; monitorare budget GCP e primo smoke test. Dettagli in `docs/opencode-agents.md` §2, §5–§7. |
| D18 | Chiusura documentale obbligatoria della pipeline (2026-12-17): ogni spec contiene `Impatto documentale`, ogni piano un task finale `T-DOCS` eseguito da `spec-writer` dopo i task funzionali, il coordinatore ne audita report e diff prima della review, `reviewer` produce una sezione `Coerenza documentale` e `/pr` è bloccato da incoerenze fattuali o assenza di evidenza/`N/A` motivati. Matrice manuale trigger→documenti, nessun nuovo script in questa fase. `spec-writer` può aggiornare README, backlog, diagrammi, OAS e README di area nei percorsi consentiti; requisiti, `AGENTS.md` e template PR restano soggetti ad `ask`/gate umano. Evidenza del problema: README non aggiornato alla chiusura US-01, corretto solo su segnalazione umana prima del merge. Dettagli in `docs/opencode-agents.md` §3–§4. |

### Prerequisiti US-02 verificati (2026-12-15)

Stato ambiente ricontrollato dopo il riallineamento documentale (verifica
puntuale dell'ambiente locale del 2026-12-15, non stato dei branch); i dettagli
restano nel plan US-02 §3, questa tabella è solo l'esito sintetico.

| # | Esito | Evidenza |
| :--- | :--- | :--- |
| P1 Node/npm | OK | `node -v` → `v24.22.0`, `npm -v` → `12.2.0` |
| P2 MariaDB | OK | Servizio `MariaDB` attivo, versione `13.0.2`, porta 3306 |
| P3 DB/usente `qualit_test` | OK (verificato 2026-12-15) | Login di `qualit_test` su `127.0.0.1:3306`; `DROP`/`CREATE DATABASE qualit_test`; `CREATE`/`INSERT`/`SELECT`/`DROP` su tabella; isolamento dagli altri DB (`USE banca` negato). Password solo in `backend/.env.test` (gitignored), mai in repo o chat |
| P4 Flutter/Dart | OK | `flutter --version` → `3.50.2` stable |
| P5 target verifica | OK (web) | `flutter devices` elenca `Edge (web)`; Android SDK assente e rimandato (D8) |
| P6 Google | Chiuso da D7 | Nessun progetto Google Cloud richiesto dai test |

---

## 12. Interfaccia e design system

Il design segue la metodologia "prima si decide, poi si genera": il contratto
sta in `DESIGN.md`, i valori in `frontend/design/tokens.css`, i componenti in
`frontend/design/library.html` + `library.css`, la revisione in
`frontend/design/MOCKUP-REVIEW.md`. Dettaglio delle decisioni in §11 (D10–D13).

### Flusso per una nuova schermata o modifica UI

1. **Decisione e inventario:** individua la US/mockup normativo (MU-Fig.*) e
   aggiorna wireframe ASCII e sei domande in `MOCKUP-REVIEW.md` prima di
   scrivere HTML/CSS.
2. **Contratto:** se serve un valore o un componente nuovo, aggiungilo prima a
   `DESIGN.md` e `tokens.css`/`library.css`, poi esegui
   `npx --yes @google/design.md@0.5.0 lint DESIGN.md`.
3. **Mockup:** aggiorna `frontend/design/mockup.html` per la slice e ottieni
   approvazione umana su `MOCKUP-REVIEW.md`; gli scostamenti dai mockup
   normativi vanno elencati o registrati come `CH-*`.
4. **Implementazione:** usa classi della library e token (`var(--...)`). Niente
   colori grezzi, niente `<style scoped>` con valori hardcoded, niente stili
   inline cromatici. Le pagine Vue usano `<main>` una sola volta (il wrapper in
   `App.vue` è un `div`).
5. **Verifica locale:** `npm run design:check`, `npm run build`, screenshot a
   1280×720 e 390×844 senza overflow orizzontale, controllo `agent-browser a11y`
   e aggiornamento di `frontend/design/verifica/`.

### Gate design (bloccante per PR che toccano `frontend/`)

- `npx --yes @google/design.md@0.5.0 lint DESIGN.md` → 0 errori, 0 warning.
- `cd frontend; npm run design:check` → esito OK.
- `cd frontend; npm run build` → esito OK.
- Nessuna regressione WCAG 2.1 AA locale: contrasto ≥ 4.5:1 per il testo,
  `:focus-visible` visibile, label esplicite, `alt` su tutte le immagini,
  landmark unici. La verifica completa resta di US-14 (`AC-US14-01/02`).
- Screenshot 1280/390 in `frontend/design/verifica/` e `MOCKUP-REVIEW.md`
  aggiornati; approvazione umana del mockup dove cambia la UI.
- `docs/requirements.md`, `docs/oas3.yaml` e `docs/backlog.md` non si modificano
  per il solo design framework; ogni cambio normativo richiede `CH-*`.
