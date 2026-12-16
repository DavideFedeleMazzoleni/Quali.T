# Piano di implementazione — US-02 Registrazione nuovo cittadino

> Spec di target della sessione TDD US-02 (AC-US02-01…05): **completata** — sessione TDD 2026-12-15, vedi "Stato di esecuzione" per commit e scostamenti.

| Campo | Valore |
| :--- | :--- |
| Specifica | `specs/accesso-autenticazione/us-02-registrazione-cittadino/spec.md` |
| Intent | `specs/accesso-autenticazione/intent.md` |
| User story | `US-02 — Collegamenti: RF1, RF4; UC-04` |
| Acceptance criteria | `AC-US02-01` … `AC-US02-05` |
| Branch di lavoro | `feature/us-02` |
| Riferimento estetico | `origin/frontend` (prototipo Vue, "Prototipo Frontend") |
| Stato | Completato — sessione TDD US-02 (2026-12-15), vedi "Stato di esecuzione" per commit e scostamenti |
| Data | 2026-12-09 |

> **Perimetro.** Backend, database, contratto OpenAPI, documentazione e una
> **app Flutter minima** (`mobile/`) per registrazione e verifica email.
> Login, JWT, cambio e recupero password restano in `US-01`.

---

## 1. Decisioni recepite

| ID | Decisione | Effetto sul piano |
| :--- | :--- | :--- |
| **Q1** | App Flutter minima in `mobile/`, estetica derivata da `origin/frontend`; backend e docs restano nel piano. | Fase 5 e `CH-ACC-13`. |
| **Q2** | Password allineata a **OWASP ASVS 5.0 Level 2 (V6)**, con basi normative GDPR art. 5/25/32 e NIS2 (UE) 2022/2555 art. 21 ove applicabile. | Nuova policy in §6.1, test S04 riscritti, `CH-ACC-07`. |
| **Q3** | Enum `in_attesa` / `attivo` / `sospeso`; password → `in_attesa`, Google → `attivo`; nessun flusso di sospensione. | Schema e precondizione login, `CH-ACC-09`. |
| **Q4** | Body API `password`, colonna DB `pw`; rimozione dei due `PATCH` pubblici con test di regressione `404`. | Task T-10, T-12, `CH-ACC-12`. |
| **Q5** | Outbox solo sviluppo, token in chiaro solo nel corpo email; mai loggato né restituito; deep link `qualit://verifica-email?token=…`; verifica via `POST`; nessun endpoint di debug. | Task T-08, T-13, `CH-ACC-10`. |
| **Q6** | `google-auth-library`, `GOOGLE_CLIENT_IDS` separati da virgola, verifica `iss`/`aud`/`exp`/`iat`/`email_verified`, `given_name` e `family_name` obbligatori; errori JWKS/rete → `503`, altri → `401`. | Task T-09. |
| **Q7** | Campo stabile `codice` accanto a `error` in tutte le risposte di errore, maiuscolo snake case; test su status + `codice`; OAS aggiornato. | Task T-02, T-07, T-15, `CH-ACC-11`. |
| **Q8** | `schema.sql` riscritto con `utente`, `token_verifica_email`, `email_outbox` e **tabella `negozio` minima**; `seed.sql` riscritto; nessuna migrazione. | Task T-04, T-05. |
| **Q9** | Jest + Supertest + `cross-env`; `NODE_OPTIONS=--experimental-vm-modules`; `test/setup.js` crea/ricrea `qualit_test` dal DDL; credenziali da `.env.test` con `DB_NAME_TEST`; `supertest(app)` senza `listen`. | Task T-03. |
| **Q10** | Solo cooldown reinvio su DB: token creato da meno di 60 s → `429 TROPPE_RICHIESTE`; email sconosciute/attive → `202`; nessun rate limit IP applicativo; finestra `REINVIO_ATTESA_SECONDI` (default 60). | Task T-08, T-13. |
| **Q11** | `backend/src/lib/` con moduli puri (`password.js`, `token.js`, `validazione.js`, `google.js`, `outbox.js`, `errori.js`); orchestrazione e transazioni nel router. | Task T-06…T-09. |
| **Q12** | Accettati i default non bloccanti `C-01`, `C-02`, `C-10`, `C-11`, `C-13`, `C-15`, `C-16`, `C-17`, `C-21`, `C-22`, `C-23`, `C-24`, `C-26`, `C-27`, `C-28`; decisioni registrate come `CH-ACC-07`…`CH-ACC-12`. | Task T-01, T-09, T-15. |

### 1.1 Policy password (dettaglio Q2)

Riferimento: OWASP ASVS 5.0, capitolo V6 "Authentication"; GDPR art. 32 come
base per la protezione delle credenziali; NIS2 art. 21 per gli obblighi di
sicurezza, se l'ente rientra nel campo di applicazione.

| Regola | Valore |
| :--- | :--- |
| Lunghezza minima | 8 caratteri (soglia ASVS 5.0 L2); 12 raccomandati lato client, con indicatore di robustezza non bloccante |
| Lunghezza massima | 128 caratteri (≥ 64 richiesto da ASVS) |
| Composizione | Nessun requisito di maiuscole, cifre o simboli |
| Password comuni/compromesse | Bloccate tramite un elenco locale (`backend/src/lib/password-comuni.js`, ≥ 1 000 voci) — nessuna chiamata di rete |
| Scadenza periodica | Nessuna |
| Caratteri ammessi | Unicode completo, spazi inclusi; nessun trim |
| Password uguale a email o nome | Rifiutata |
| Memorizzazione | `scrypt` con `N=16384, r=8, p=1, keylen=64, maxmem=64 MiB`, salt 16 byte |

> La specifica prescriveva "8–128 con almeno una lettera e una cifra": la
> regola di composizione viene **rimossa** perché controproducente secondo
> ASVS 5.0 V6, ed è sostituita dal blocco delle password comuni. Va recepito in
> `spec.md` §4.2, §6.1 e nello scenario `S04` (task T-01).

---

## 2. Strategia di implementazione

1. **Contratto e fondamenta prima del codice applicativo**: decisioni
   documentate, schema/seed, harness di test. Senza questi tre passi i test di
   integrazione non sono eseguibili (manca il DB di test e le tabelle `negozio`
   e `email_outbox`).
2. **Test-first reale**: ogni task applicativo elenca prima il file di test e i
   casi, poi il codice. I test di integrazione usano Supertest sull'app
   esportata, mai su un server in ascolto.
3. **Moduli puri, router sottile**: tutta la logica testabile senza DB
   (hash, token, validazione, verifica Google, composizione email, mappatura
   errori) vive in `backend/src/lib/`; il router orchestra transazioni.
4. **Nessuna dipendenza dal branch `origin/feture/us-06`**: i suoi pattern
   (`node:test`, `backend/src/auth/password.js`) sono solo riferimento; il
   formato hash richiesto da US-02 resta `scrypt$16384$8$1$…`.
5. **Mobile separato**: l'app Flutter non condivide codice col backend e non
   blocca il rilascio API; i suoi task sono eseguibili in parallelo dopo T-15.

### 2.1 Grafo delle dipendenze (sintesi)

```
T-01 docs/spec ─> T-03 harness ─> T-02 errori
                        │
                        └─> T-04 schema ─> T-06 lib base ─> T-05 seed
                                                  │
                                                  └─> T-07 POST /utenti
                                                          ├─> T-08 verifica+reinvio
                                                          ├─> T-09 Google
                                                          ├─> T-10 rimozione PATCH
                                                          └─> T-11 E2E backend
T-07/T-08/T-09 ─> T-15 OAS ─> T-16…T-20 Flutter (paralleli) ─> T-21 E2E mobile
Tutto ─> T-22 documentazione finale
```

---

## 3. Prerequisiti

| # | Prerequisito | Verifica | Se manca |
| :--- | :--- | :--- | :--- |
| P1 | Node.js ≥ 24 e npm | `node -v` | Installare Node 24 LTS |
| P2 | MariaDB ≥ 11 con servizio attivo | `mariadb --version` | Avviare il servizio |
| P3 | Utente DB con permesso `CREATE DATABASE` su `qualit_test` | `mariadb -u <user> -p -e "SHOW GRANTS"` | Chiedere le credenziali a chi gestisce l'ambiente; **nessun task backend è eseguibile senza** |
| P4 | Flutter SDK ≥ 3.24 e Dart ≥ 3.5 | `flutter --version` | Installare Flutter SDK stabile e aggiungerlo al PATH utente |
| P5 | Android SDK / emulatore o Chrome per il target web | `flutter devices` | Usare il target web per i widget test e la verifica manuale |
| P6 | Progetto Google Cloud con client ID Android/Web | Console Google | Solo per la verifica manuale di Google Sign-In; i test usano token firmati in locale |

### Stato ambiente sulla macchina di sviluppo (aggiornato 2026-12-09)

- **P1 OK** — Node `v24.22.0`, npm `12.2.0`.
- **P2 OK** — MariaDB `13.0.2`, servizio `MariaDB` attivo (`Automatic`), porta 3306.
- **P3 RISOLTO** — creati gli utenti `qualit_test@127.0.0.1` e
  `qualit_test@localhost` con `ALL PRIVILEGES ON qualit_test.*` soltanto.
  Verifiche superate: login via `127.0.0.1`, `DROP/CREATE DATABASE qualit_test`,
  `CREATE/INSERT/DROP TABLE` dentro `qualit_test`, isolamento dagli altri DB
  (`USE banca` → errore 1044). La password (casuale) è solo nel password manager
  locale: va scritta in `backend/.env.test` (gitignored) durante T-03, mai in
  repo o in chat. Il database `qualit_test` esiste, vuoto; `test/setup.js` di
  T-03 lo distruggerà e ricreerà a ogni run, come previsto.
- **P4 OK** — Flutter `3.50.2` stable / Dart `3.14.2` in
  `C:\Users\yesal\flutter` (ZIP ufficiale, SHA256 verificato contro
  `releases_windows.json`); `bin\` è nel PATH utente (verificato da una shell
  nuova). Eseguiti `flutter config --enable-web` e `flutter precache --web`.
- **P5 OK sul target web** — `flutter devices` elenca `Edge (web)`; smoke test
  in una directory temporanea: `flutter create --platforms=web`,
  `flutter test` verde, `flutter build web --release` riuscito (artefatti
  temporanei rimossi). Chrome **non** è installato: il tentativo via winget è
  fallito (nessun installer user-scope; hash mismatch dell'installer
  machine-scope) — installazione manuale possibile ma non bloccante per il
  target web. Android SDK/emulatore sono assenti e rimandati (servirebbe un
  JDK 17 a fianco del JDK 25 presente); `flutter doctor` segnala anche
  l'assenza di Visual Studio, irrilevante per il target web.
- **P6 rimandato** — serve solo alla verifica manuale di Google Sign-In;
  i test usano JWKS firmate in locale.
- Docker non è disponibile sulla macchina e non è richiesto dai prerequisiti.

---

## 4. Mappa dei task

| ID | Task | Dipende da | AC coperti |
| :--- | :--- | :--- | :--- |
| T-01 | Allineare specifica e requisiti alle decisioni | — | tutti |
| T-02 | Modulo errori con campo `codice` + error handler JSON | T-03 | tutti |
| T-03 | Harness di test Jest/Supertest + DB `qualit_test` | — | tutti |
| T-04 | Riscrivere `schema.sql` (`utente`, token, outbox, `negozio`) | T-03 | 01–05 |
| T-05 | Riscrivere `seed.sql` con hash e dati di prova | T-04, T-06 | 01–05 |
| T-06 | Moduli puri: password, token, validazione | T-04 | 01, 02, 04 |
| T-07 | `POST /utenti` con transazione e outbox | T-05, T-06 | 01, 02, 04 |
| T-08 | `POST /utenti/verifica-email` e `/reinvio` | T-07 | 04 |
| T-09 | `POST /utenti/google` | T-07 | 03, 05 |
| T-10 | Rimuovere i `PATCH` pubblici + regressione `404` | T-07 | 02 |
| T-11 | Suite E2E backend e copertura AC | T-07…T-10 | tutti |
| T-15 | Aggiornare `docs/oas3.yaml` | T-07…T-10 | tutti |
| T-16 | Scaffold app Flutter + design token | T-15 | 01 |
| T-17 | Client API e modelli | T-16 | 01, 02, 04, 05 |
| T-18 | Schermata registrazione con password | T-17 | 01, 02 |
| T-19 | Schermate esito verifica e reinvio | T-17 | 04 |
| T-20 | Google Sign-In e deep link | T-17 | 05 |
| T-21 | Widget test, i18n, accessibilità, E2E mobile | T-18…T-20 | tutti |
| T-22 | Documentazione finale e changelog | T-11, T-15, T-21 | tutti |

---

## 5. Fase 1 — Contratto e fondamenta

### T-01 — Allineare specifica e requisiti alle decisioni

**Obiettivo.** Chiudere i concern con stato "Bloccante = sì" e rendere la
specifica eseguibile: nessun task successivo deve introdurre regole non
documentate.

**File da modificare**

| File | Intervento |
| :--- | :--- |
| `specs/accesso-autenticazione/us-02-registrazione-cittadino/spec.md` | Stato → "Approvata"; §4.2 policy password ASVS 5.0; §6.1 nuova tabella validazione; §6.2 invarianti hashing; `S04` riscritto (7 caratteri, 129 caratteri, password comune, password = email); §4.1 rimozione del "rate limiting" generico e citazione del solo cooldown; §4.x tutte le tabelle errori con colonna `codice`; §9 concern chiusi con esito |
| `docs/requirements.md` §8 | Aggiungere `CH-ACC-07` (password ASVS 5.0 + GDPR/NIS2), `CH-ACC-08` (cooldown reinvio 60 s), `CH-ACC-09` (stato account), `CH-ACC-10` (outbox + deep link + `POST`), `CH-ACC-11` (campo `codice`), `CH-ACC-12` (rimozione `PATCH` pubblici), `CH-ACC-13` (app Flutter `mobile/`); stato "Locale — DONE" |
| `AGENTS.md` | Correggere il riferimento stantio alla cartella `specs/`, elencare `mobile/` e `backend/src/lib/`, aggiornare le dipendenze introdotte |
| `docs/backlog.md` | `US-02` → "In corso"; nota che `US-01` dipende da T-07…T-10 |

**Test-first.** Non applicabile (solo documentazione). Verifica: `git diff`
mostra solo i file elencati; ogni concern chiuso ha una riga di esito; non
restano occorrenze di "almeno una lettera e una cifra" nella specifica.

**Done quando:** la specifica non contiene più alcuna decisione aperta
bloccante e `grep -n "C-0[3-9]\|C-1[4-9]\|C-2[05]" spec.md` mostra solo
decisioni chiuse.

---

### T-02 — Modulo errori e error handler JSON

**Obiettivo.** Ogni risposta di errore ha la forma
`{ "error": "<messaggio italiano>", "codice": "<CODICE_STABILE>" }`.

> **Prerequisito:** T-03 (harness di test). Il codice del modulo può essere
> scritto subito, ma i test vanno eseguiti dopo l'harness; in M1 l'ordine è
> T-01 → T-03 → T-02.

**File da creare**

| File | Contenuto |
| :--- | :--- |
| `backend/src/lib/errori.js` | Mappa `codice → { status, messaggio }`; funzioni `errore(codice, extra)` e `inviaErrore(res, codice)`; export dei codici usati da US-02 |
| `backend/test/lib/errori.test.js` | Test unitari |

**File da modificare**

| File | Intervento |
| :--- | :--- |
| `backend/src/app.js` | Error handler finale a 4 argomenti: JSON malformato (`entity.parse.failed`) → `400 RICHIESTA_NON_VALIDA`; payload troppo grande → `413`; altrimenti `500 ERRORE_INTERNO`; nessuno stack trace nella risposta |
| `backend/test/app.test.js` | Test dell'error handler (scritto dopo T-03, che fornisce l'harness) |

**Codici previsti**

| Codice | Status | Quando |
| :--- | :--- | :--- |
| `CAMPO_OBBLIGATORIO` | 400 | Campo mancante o vuoto |
| `EMAIL_NON_VALIDA` | 400 | Formato o lunghezza email |
| `NOME_NON_VALIDO` / `COGNOME_NON_VALIDO` | 400 | Anagrafica fuori regola |
| `PASSWORD_NON_VALIDA` | 400 | Policy password violata |
| `PASSWORD_COMUNE` | 400 | Password in elenco |
| `TOKEN_OBBLIGATORIO` | 400 | `token` assente/non stringa |
| `ID_TOKEN_OBBLIGATORIO` | 400 | `id_token` assente/non stringa |
| `RICHIESTA_NON_VALIDA` | 400 | JSON malformato |
| `IDENTITA_GOOGLE_NON_VALIDA` | 401 | Firma/iss/aud/exp/iat |
| `EMAIL_GOOGLE_NON_VERIFICATA` | 401 | `email_verified` falso |
| `DATI_GOOGLE_INSUFFICIENTI` | 401 | `given_name`/`family_name` assenti |
| `EMAIL_GIA_REGISTRATA` | 409 | Email già in `utente` |
| `ACCOUNT_GIA_ESISTENTE` | 409 | Google su email già presente |
| `LINK_NON_VALIDO` | 410 | Token sconosciuto/scaduto/usato |
| `TROPPE_RICHIESTE` | 429 | Cooldown reinvio |
| `ERRORE_INTERNO` | 500 | Imprevisto |
| `SERVIZIO_EMAIL_NON_DISPONIBILE` | 503 | Outbox non scrivibile |
| `SERVIZIO_GOOGLE_NON_DISPONIBILE` | 503 | JWKS/rete |

**Test-first (`backend/test/lib/errori.test.js`)**

1. `inviaErrore` con codice noto → status e corpo `{ error, codice }` attesi.
2. Codice sconosciuto → `500 ERRORE_INTERNO`, nessun dettaglio interno.
3. `extra` non sovrascrive `codice`.
4. Ogni codice della mappa ha messaggio non vuoto e non contiene segreti.

**Test-first (`backend/test/app.test.js`)**

5. `POST /utenti` con body JSON rotto (`{`) → `400` JSON con
   `codice = RICHIESTA_NON_VALIDA` e `Content-Type: application/json`.
6. Rotta inesistente → `404` JSON con `codice = NON_TROVATO`.

**AC:** tutti (formato trasversale), in particolare `AC-US02-02` e
`AC-US02-04` che dipendono da errori distinguibili.

---

### T-03 — Harness di test e database di test

**Obiettivo.** Rendere eseguibile `npm test` in modo deterministico, con DB
isolato e reset tra i test.

**Dipendenze da installare**

```
npm i -D jest supertest cross-env
```

**File da creare**

| File | Contenuto |
| :--- | :--- |
| `backend/.env.test` | `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME_TEST=qualit_test`, `REINVIO_ATTESA_SECONDI=60`, `GOOGLE_CLIENT_IDS=test-client-id`. **Non committare segreti reali**: il file contiene solo credenziali locali; aggiungere `backend/.env.test` a `.gitignore` se le credenziali non sono condivisibili, e versionare `backend/.env.test.example` |
| `backend/.env.test.example` | Modello del file precedente |
| `backend/test/setup.js` | `globalSetup` Jest: carica `.env.test`, fail-fast se `DB_NAME_TEST` o credenziali mancano; connessione senza `database`; `DROP DATABASE IF EXISTS` + `CREATE DATABASE`; applica `database/schema.sql`; espone `truncateAll()` |
| `backend/test/helpers/db.js` | `resetDatabase()` che trunca `email_outbox`, `token_verifica_email`, `utente`, `negozio` con `SET FOREIGN_KEY_CHECKS=0` |
| `backend/test/helpers/app.js` | Importa `app` da `src/app.js` e lo restituisce per Supertest (nessun `listen`) |
| `backend/test/helpers/token.js` | Genera token di verifica deterministici e inserisce righe con date controllate |
| `backend/test/helpers/config-test.js` | Valida in modo puro la configurazione di test (usata da `setup.js` e dal test #3) |
| `backend/test/setupAfterEnv.js` | `setupFilesAfterEnv`: registra `beforeEach(resetDatabase)` |
| `backend/src/db.js` | In `NODE_ENV=test` usa `DB_NAME_TEST` (fallback `DB_NAME`): senza questo, l'ordine di import del pool potrebbe agganciare il DB di sviluppo invece di `qualit_test` |
| `backend/jest.config.js` | `testEnvironment: "node"`, `globalSetup: "./test/setup.js"`, `setupFilesAfterEnv` per il reset, `testMatch` su `test/**/*.test.js`, nessun transform |

**File da modificare**

| File | Intervento |
| :--- | :--- |
| `backend/package.json` | `"test": "cross-env NODE_OPTIONS=--experimental-vm-modules jest --runInBand"`, `"test:watch"`; `jest` con `--runInBand` per evitare conflitti sul DB condiviso |
| `backend/.gitignore` (se assente) | `.env`, `.env.test`, `node_modules` |

**Test-first (`backend/test/setup.test.js`)**

1. Il DB `qualit_test` esiste dopo il setup ed è raggiungibile.
2. `resetDatabase()` è idempotente e non fallisce se una tabella non esiste
   ancora (scopre le tabelle da `information_schema` e trunca solo quelle
   presenti).
3. Senza `DB_NAME_TEST` il setup esce con messaggio esplicito (test del
   validatore di configurazione, eseguito su una funzione pura).
4. `supertest(app).get("/")` risponde `200 { status: "ok" }` senza aprire porte.

> T-03 non dipende dalla nuova `schema.sql`: applica il file così com'è e si
> limita a verificare che il database sia raggiungibile. Le asserzioni sulle
> quattro tabelle sono in T-04.

> **Accoppiamento CI.** Il commit che introduce lo script `test` in
> `backend/package.json` deve rimuovere `--if-present` dallo step `npm test`
> in `.github/workflows/ci.yml`, rendendo obbligatoria la suite in CI: la CI
> non deve poter passare a vuoto finché l'harness esiste.

**AC:** tutti (prerequisito trasversale).

---

### T-04 — Riscrivere `database/schema.sql`

**Obiettivo.** Modello dati completo e testabile, inclusa la tabella `negozio`
minima necessaria a `AC-US02-03`.

**File da modificare**

| File | Intervento |
| :--- | :--- |
| `database/schema.sql` | Riscrittura completa, idempotente (`DROP TABLE IF EXISTS` in ordine inverso alle FK, poi `CREATE`) |

**Struttura**

1. `negozio` minimale: `id_negozio INT AUTO_INCREMENT`, `nome VARCHAR(150) NOT NULL`, `email VARCHAR(255) NOT NULL`, `pw VARCHAR(255) NOT NULL`, `UNIQUE KEY uk_negozio_email (email)`. Serve solo a dimostrare l'indipendenza delle unicità; le colonne complete del prototipo restano a `US-06`.
2. `utente` come da specifica §5.1, con `UNIQUE uk_utente_email`, `UNIQUE uk_utente_google_sub`, `CHECK chk_utente_punti`, `CHECK chk_utente_credenziali`.
3. `token_verifica_email` come da specifica §5.2, FK `ON DELETE CASCADE`.
4. `email_outbox` come da specifica §5.3.
5. Collation esplicita `utf8mb4_unicode_ci` su tutte le tabelle, `ENGINE=InnoDB`.

**Attenzione MariaDB.** I `CHECK` con `ENUM` e `CURRENT_TIMESTAMP` sono
supportati da MariaDB ≥ 10.2; i nomi delle constraint devono essere univoci
nello schema (`uk_utente_email` vs `uk_negozio_email`).

**Test-first (`backend/test/schema.test.js`)**

1. Applicando lo schema due volte di seguito non si ottengono errori.
2. Dopo il setup esistono esattamente le 4 tabelle attese (`negozio`, `utente`,
   `token_verifica_email`, `email_outbox`).
2. `utente.email` duplicata → `ER_DUP_ENTRY` su `uk_utente_email`.
3. `google_sub` duplicato → `ER_DUP_ENTRY` su `uk_utente_google_sub`.
4. `utente` senza `pw` e senza `google_sub` → violazione `chk_utente_credenziali`.
5. `punti = -1` → violazione `chk_utente_punti`.
6. Stessa email in `negozio` e in `utente` → inserimento consentito
   (**copre la precondizione di `AC-US02-03`**).
7. Eliminando un `utente` i suoi token vengono eliminati (cascade).
8. `token_hash` duplicato → `ER_DUP_ENTRY`.

**AC:** `AC-US02-02` (unicità), `AC-US02-03` (indipendenza), `AC-US02-04`
(token), `AC-US02-05` (`google_sub`, `pw` NULL).

---

### T-05 — Riscrivere `database/seed.sql`

**Obiettivo.** Dati di prova coerenti con l'hashing e con gli stati, utilizzabili
anche dai test e dalla verifica manuale.

> **Prerequisito:** T-06, che fornisce `hashPassword` per generare gli hash da
> incollare. Il file `backend/scripts/genera-hash.mjs` usa quel modulo; lo script
> non è parte del runtime dell'app.

**File da modificare**

| File | Intervento |
| :--- | :--- |
| `database/seed.sql` | Riscrittura: 3 utenti e 1 negozio |

**Contenuto richiesto**

| Record | Email | Stato | Credenziale |
| :--- | :--- | :--- | :--- |
| Cittadino attivo | `mario.rossi@email.it` | `attivo` | hash `scrypt` di `Password123!`, `data_verifica_email` valorizzata |
| Cittadina in attesa | `giulia.bianchi@email.it` | `in_attesa` | hash `scrypt` di `Password123!`, `data_verifica_email` NULL |
| Cittadino Google | `luca.verdi@gmail.com` | `attivo` | `pw = NULL`, `google_sub = 'seed-google-luca'` |
| Negozio | `mario.rossi@email.it` | — | hash diverso (es. `Password456!`) per dimostrare l'indipendenza |

Gli hash vanno generati con lo stesso modulo di T-06 e **incollati come
costanti** (il seed non deve eseguire JavaScript). Aggiungere in testa un
commento con la password in chiaro usata, perché il seed è materiale di
sviluppo.

**Test-first (`backend/test/seed.test.js`)**

1. Dopo l'applicazione del seed esistono esattamente 3 righe in `utente` e 1 in
   `negozio`.
2. Nessuna riga di `utente.pw` o `negozio.pw` contiene `Password123!` o
   `Password456!` in chiaro.
3. L'hash dell'utente attivo verifica correttamente la password nota
   (`verifyPassword` di T-06).
4. L'utente Google ha `pw IS NULL` e `google_sub` valorizzato.
5. L'email condivisa esiste in entrambe le tabelle con hash diversi.

**AC:** `AC-US02-03`, `AC-US02-04`, `AC-US02-05` (dati di prova), indirettamente
`AC-US02-01`.

---

## 6. Fase 2 — Backend

### T-06 — Moduli puri: password, token, validazione

**File da creare**

| File | Contenuto |
| :--- | :--- |
| `backend/src/lib/password.js` | `hashPassword(pw)`, `verifyPassword(pw, hash)`, `validaPassword(pw, { email, nome, cognome })` |
| `backend/src/lib/password-comuni.js` | Array/lookup set di password comuni, ≥ 1 000 voci, lowercase, senza spazi iniziali/finali |
| `backend/src/lib/token.js` | `generaToken()` → `{ chiaro, hash }`; `hashToken(chiaro)`; `scadenzaToken(ora = new Date())`; `linkVerifica(token)` |
| `backend/src/lib/validazione.js` | `validaRegistrazione(body)`, `validaEmail(email)`, `validaAnagrafica(campo)`, `normalizzaEmail(email)` |

**Contratti**

- `hashPassword` produce `scrypt$16384$8$1$<salt_base64>$<hash_base64>` con
  salt di 16 byte e `keylen = 64`; `maxmem` esplicito a 64 MiB.
- `verifyPassword` restituisce `false` (mai eccezione) per hash malformati o
  algoritmo diverso; usa `timingSafeEqual` su buffer di pari lunghezza.
- `validaPassword` restituisce `null` oppure `{ codice, messaggio }`, con
  precedenza: lunghezza → comune → uguale a email/nome/cognome.
- `generaToken` usa `randomBytes(32).toString("base64url")`;
  `hashToken` usa `sha256` esadecimale minuscolo.
- `linkVerifica(token)` costruisce `qualit://verifica-email?token=<encoded>`;
  il token non viene mai loggato.
- `validaRegistrazione` restituisce `{ valori }` normalizzati oppure
  `{ errore }` sul **primo** campo nell'ordine `nome`, `cognome`, `email`,
  `password`; ignora campi sconosciuti (es. `conferma_password`).

**Test-first (`backend/test/lib/password.test.js`)**

1. Hash di `Password123!` → match regex `^scrypt\$16384\$8\$1\$[A-Za-z0-9+/=]+\$[A-Za-z0-9+/=]+$`.
2. Due hash della stessa password differiscono (salt casuale) e entrambi verificano.
3. `verifyPassword` con password errata → `false`.
4. `verifyPassword` con hash troncato, con algoritmo `bcrypt$…`, con stringa vuota → `false`, nessuna eccezione.
5. Policy: 7 caratteri → `PASSWORD_NON_VALIDA`; 129 → idem; 8 caratteri qualsiasi (anche solo lettere) → `null`; `" password "` (spazi) → valida e non trimmata.
6. `password123` (comune, case-insensitive) → `PASSWORD_COMUNE`.
7. Password uguale all'email o a `nome+cognome` → `PASSWORD_NON_VALIDA`.
8. Password di 64 e 128 caratteri Unicode → valida.

**AC:** `AC-US02-02` (policy), `AC-US02-01` (credenziale).

**Test-first (`backend/test/lib/token.test.js`)**

9. `generaToken` produce 43 caratteri base64url e due chiamate differiscono.
10. `hashToken(chiaro)` è 64 caratteri esadecimali e stabile.
11. `scadenzaToken(base)` = base + 24 h esatte (test con data fissa).
12. `linkVerifica("a+b/c")` produce deep link con token percent-encoded.

**AC:** `AC-US02-04`.

**Test-first (`backend/test/lib/validazione.test.js`)**

13. Caso valido con email `"  MARIO.ROSSI@EMAIL.IT  "` → normalizzata `mario.rossi@email.it`, nome/cognome trimmmed.
14. Mancanza di ciascun campo → codice `CAMPO_OBBLIGATORIO` e messaggio del campo giusto.
15. Nome di soli spazi, con cifre, con `@`, di 101 caratteri → `NOME_NON_VALIDO`; `O'Neil`, `Anna-Maria`, `José` → validi.
16. Email `mario`, `mario@`, `@email.it`, `mario@@email.it`, 256 caratteri → `EMAIL_NON_VALIDA`.
17. `conferma_password` diversa dalla password → **nessun errore** (ignorata).
18. Campo `pw` nel body → ignorato, si usa solo `password`.

**AC:** `AC-US02-01`, `AC-US02-02`.

---

### T-07 — `POST /utenti` (registrazione con password)

**File da modificare**

| File | Intervento |
| :--- | :--- |
| `backend/src/routes/utenti.js` | Sostituire l'implementazione attuale; orchestrare validazione, hash, transazione, outbox |

**File da creare**

| File | Contenuto |
| :--- | :--- |
| `backend/src/lib/outbox.js` | `accodaVerificaEmail(conn, { utente, token })`: `INSERT email_outbox` con oggetto e corpo contenente il deep link; nessun log |
| `backend/test/utenti.registrazione.test.js` | Test di integrazione |

**Flusso**

1. `validaRegistrazione(req.body)` → `400` con il codice del primo errore.
2. `hashPassword` **fuori** dalla transazione (CPU-bound, non tenere la
   connessione).
3. `conn.beginTransaction()`; `INSERT utente (…, stato='in_attesa')`.
4. `ER_DUP_ENTRY` su `uk_utente_email` → rollback + `409 EMAIL_GIA_REGISTRATA`;
   su `uk_utente_google_sub` → `409 EMAIL_GIA_REGISTRATA` (caso teorico).
5. Genera token, calcola hash e scadenza, invalida eventuali token attivi
   precedenti (`UPDATE … SET data_utilizzo = NOW() WHERE fk_utente = ? AND
   data_utilizzo IS NULL`), `INSERT token_verifica_email`, `accodaVerificaEmail`.
6. `COMMIT`; risposta `201` con `id_utente`, `nome`, `cognome`, `email`,
   `stato`. Nessun JWT, nessun token, nessun hash.
7. Qualsiasi errore in 4–5 → `ROLLBACK`; se l'errore riguarda l'outbox →
   `503 SERVIZIO_EMAIL_NON_DISPONIBILE`, altrimenti `500 ERRORE_INTERNO`.
8. `conn.release()` sempre, in `finally`.

**Test-first (`backend/test/utenti.registrazione.test.js`)**

| # | Caso | Atteso | AC |
| :--- | :--- | :--- | :--- |
| 1 | Payload valido | `201`, `stato = in_attesa`, email normalizzata | 01, 02, 04 |
| 2 | Dopo il `201`: riga `utente`, 1 token, 1 outbox | coerenti e concatenati (`fk_utente`, hash token, scadenza ~24 h) | 04 |
| 3 | `utente.pw` | inizia con `scrypt$16384$8$1$` e verifica la password inviata | 01 |
| 4 | Risposta | non contiene `pw`, `password`, `token`, `authorization` | 01 |
| 5 | Campo mancante (4 varianti) | `400` con `codice` del campo | 01, 02 |
| 6 | Email malformata (5 varianti) | `400 EMAIL_NON_VALIDA` | 02 |
| 7 | Password 7 caratteri / 129 / comune | `400` con codice specifico | 02 |
| 8 | Email già in `utente` (case diverso) | `409 EMAIL_GIA_REGISTRATA`, conteggi invariati, nessun nuovo token/outbox | 02 |
| 9 | Email presente solo in `negozio` | `201`, cittadino creato, negozio invariato | 03 |
| 10 | Email uguale a un negozio, poi normalizzazione | email salvata minuscola | 03 |
| 11 | Due `POST` concorrenti stessa email | un `201` e un `409`, una sola riga | 02 |
| 12 | Outbox resa non scrivibile (mock `accodaVerificaEmail` che lancia) | `503`, nessuna riga in `utente`/`token` (rollback) | 04 |
| 13 | `pool.getConnection` che lancia | `500 ERRORE_INTERNO`, nessun dettaglio | tutti |

**Nota di test.** Il caso 11 si esegue con `Promise.allSettled` su due chiamate
Supertest; il caso 12 con `jest.spyOn` sul modulo outbox (ESM: `jest.unstable_mockModule`
+ `import()` dinamico).

**Done quando:** tutti i casi passano in `npm test` con DB `qualit_test` e la
risposta `201` non contiene segreti.

---

### T-08 — Verifica email e reinvio

**File da modificare**

| File | Intervento |
| :--- | :--- |
| `backend/src/routes/utenti.js` | Aggiungere `POST /verifica-email` e `POST /verifica-email/reinvio` |

**File da creare**

| File | Contenuto |
| :--- | :--- |
| `backend/test/utenti.verifica.test.js` | Test di integrazione |

**Flusso verifica**

1. `token` assente o non stringa → `400 TOKEN_OBBLIGATORIO`.
2. `hashToken(token)`; `SELECT … FOR UPDATE` sul token.
3. Token inesistente, `data_utilizzo` valorizzata o `data_scadenza <= NOW()`
   → `410 LINK_NON_VALIDO` (stesso messaggio nei tre casi).
4. `UPDATE token SET data_utilizzo = NOW()`; `UPDATE utente SET stato='attivo',
   data_verifica_email=NOW()`; `COMMIT`; `200 { email, stato: "attivo" }`.
5. Se l'utente è già `attivo` con un token non consumato → consuma il token e
   risponde `200` (coerente con un doppio click ravvicinato); se il token è
   consumato → `410`.

**Flusso reinvio**

1. Email malformata → `400 EMAIL_NON_VALIDA`.
2. Cerca l'utente per email normalizzata.
3. Utente assente, `attivo`, o con `google_sub` e `pw NULL` → `202` generico,
   nessuna scrittura.
4. Utente `in_attesa` con token creato da meno di `REINVIO_ATTESA_SECONDI`
   (default 60, letta da env con fallback) → `429 TROPPE_RICHIESTE`.
5. Altrimenti transazione: invalida token attivi, nuovo token, outbox, `202`.
6. Errori DB/outbox → `500`/`503` come T-07, con rollback.

**Test-first (`backend/test/utenti.verifica.test.js`)**

| # | Caso | Atteso | AC |
| :--- | :--- | :--- | :--- |
| 1 | Token valido | `200`, utente `attivo`, `data_verifica_email` e `data_utilizzo` valorizzate | 04 |
| 2 | Stesso token due volte | secondo `410 LINK_NON_VALIDO`, stato invariato | 04 |
| 3 | Token creato 25 h fa | `410`, utente resta `in_attesa` | 04 |
| 4 | Token casuale / vuoto / assente | `410` / `400` / `400` con codice | 04 |
| 5 | Messaggio dei tre casi di `410` | identico byte per byte | 04 |
| 6 | Reinvio `in_attesa` oltre cooldown | `202`, vecchio token invalidato, nuovo token + outbox | 04 |
| 7 | Reinvio entro 60 s | `429 TROPPE_RICHIESTE`, nessuna nuova riga | 04 |
| 8 | Reinvio con `REINVIO_ATTESA_SECONDI=0` | `202` immediato | 04 |
| 9 | Reinvio email sconosciuta | `202`, nessuna riga in outbox | 04 |
| 10 | Reinvio utente già `attivo` | `202`, nessuna riga in outbox | 04 |
| 11 | Reinvio utente Google | `202`, nessuna riga in outbox | 05 |
| 12 | Dopo il reinvio il vecchio token | `410`, il nuovo `200` | 04 |
| 13 | `REINVIO_ATTESA_SECONDI` non numerico | fallback a 60, nessun crash | 04 |

**AC:** `AC-US02-04`.

---

### T-09 — `POST /utenti/google`

**Dipendenze**

```
npm i google-auth-library
```

**File da creare**

| File | Contenuto |
| :--- | :--- |
| `backend/src/lib/google.js` | `verificaIdToken(idToken, { clientIds })` → `{ sub, email, givenName, familyName }` oppure lancio di un errore tipizzato `{ tipo: "invalido" \| "non_disponibile" }`; `clientIds()` legge `GOOGLE_CLIENT_IDS` (split `,`, trim, scarta vuoti, fail-fast se assente) |
| `backend/test/lib/google.test.js` | Unit test con JWKS mockate |
| `backend/test/utenti.google.test.js` | Integrazione |

**Regole**

- `GoogleAuth`/`OAuth2Client.verifyIdToken({ idToken, audience })`.
- `audience` = array di tutti i client ID configurati.
- Controlli espliciti aggiuntivi: `iss ∈ {accounts.google.com, https://accounts.google.com}`, `exp > now`, `iat` non nel futuro oltre 5 minuti, `email_verified === true`, `email` presente.
- `given_name` e `family_name` **obbligatori**, nessun fallback sul claim `name`.
- Errori di rete/JWKS (`ERR_JWKS_*`, timeout, `ENOTFOUND`) → `503
  SERVIZIO_GOOGLE_NON_DISPONIBILE`; tutti gli altri → `401` con il codice
  specifico.
- Inserimento: `pw = NULL`, `google_sub = sub`, `stato = 'attivo'`,
  `data_verifica_email = NOW()`; **nessuna** email in outbox.
- `ER_DUP_ENTRY` su `uk_utente_email` o `uk_utente_google_sub` → `409
  ACCOUNT_GIA_ESISTENTE`.
- La verifica del token avviene **prima** di qualsiasi query.

**Test-first (`backend/test/lib/google.test.js`)**

1. Token firmato con JWKS di test, `aud` configurata, claim completi → payload mappato.
2. `aud` non configurata → errore `invalido`.
3. `iss` errato, `exp` passato, `iat` nel futuro, firma alterata → `invalido`.
4. `email_verified: false` o assente → `invalido` con codice `EMAIL_GOOGLE_NON_VERIFICATA` a livello di rotta.
5. Solo `name`, senza `given_name`/`family_name` → `invalido`/`DATI_GOOGLE_INSUFFICIENTI`.
6. JWKS non raggiungibile → errore `non_disponibile`.
7. `GOOGLE_CLIENT_IDS` con spazi e voci vuote → array pulito; variabile assente → fail-fast.

**Test-first (`backend/test/utenti.google.test.js`)**

| # | Caso | Atteso | AC |
| :--- | :--- | :--- | :--- |
| 1 | Token valido, email nuova | `201`, `attivo`, `pw NULL`, `google_sub`, `data_verifica_email`, 0 outbox | 05 |
| 2 | Email già in `utente` (locale) | `409 ACCOUNT_GIA_ESISTENTE`, account invariato | 05, 02 |
| 3 | Email già in `utente` (Google) | `409`, nessun secondo account | 05 |
| 4 | Email solo in `negozio` | `201`, negozio invariato | 03, 05 |
| 5 | `id_token` assente / non stringa | `400 ID_TOKEN_OBBLIGATORIO` | 05 |
| 6 | Token non valido | `401 IDENTITA_GOOGLE_NON_VALIDA` | 05 |
| 7 | `email_verified` falso | `401 EMAIL_GOOGLE_NON_VERIFICATA`, nessun account | 05 |
| 8 | Senza `given_name` | `401 DATI_GOOGLE_INSUFFICIENTI` | 05 |
| 9 | JWKS mockata non disponibile | `503 SERVIZIO_GOOGLE_NON_DISPONIBILE` | 05 |
| 10 | Registrazione con password dopo Google | `409`, nessun `pw` aggiunto | 05, 02 |

**AC:** `AC-US02-03`, `AC-US02-05`, `AC-US02-02`.

---

### T-10 — Rimuovere i `PATCH` pubblici

**File da modificare**

| File | Intervento |
| :--- | :--- |
| `backend/src/routes/utenti.js` | Eliminare `PATCH /` e `PATCH /:id_utente` |

**File da creare**

| File | Contenuto |
| :--- | :--- |
| `backend/test/utenti.patch-rimossi.test.js` | Regressione |

**Test-first**

1. `PATCH /utenti` → `404 NON_TROVATO`, nessuna riga modificata.
2. `PATCH /utenti/1` → `404 NON_TROVATO`.
3. Dopo i due tentativi, `utente.pw` dell'utente di seed resta l'hash originale.
4. `grep` sul router non trova più `UPDATE utente SET pw` con input utente.

**AC:** `AC-US02-02` (invariante "mai password in chiaro"), `AC-US02-04`.

---

### T-11 — Suite E2E backend

**Obiettivo.** Dimostrare ogni AC con almeno un test che attraversa l'intero
flusso reale, non solo endpoint isolati.

**File da creare**

| File | Contenuto |
| :--- | :--- |
| `backend/test/e2e.registrazione.test.js` | Flussi completi |

**Casi**

1. `POST /utenti` → estrazione token dall'outbox → `POST /verifica-email` →
   `200`; poi una seconda verifica → `410` (**AC-US02-01, 02, 04**).
2. `POST /utenti` → `reinvio` dopo cooldown → verifica con il **nuovo** token →
   `200`; vecchio token → `410` (**AC-US02-04**).
3. Seed con email condivisa: `POST /utenti` con l'email del negozio → `201`,
   poi `POST /utenti/google` su un'altra email di negozio → `201`
   (**AC-US02-03**).
4. Flusso Google completo con JWKS di test (**AC-US02-05**).
5. Scansione di tutte le risposte raccolte: nessuna contiene `scrypt$`,
   `password`, `id_token` o il token di verifica (**AC-US02-01, 04**).

**AC:** tutti.

---

## 7. Fase 3 — Contratto OpenAPI

### T-15 — Aggiornare `docs/oas3.yaml`

**File da modificare**

| File | Intervento |
| :--- | :--- |
| `docs/oas3.yaml` | Completare i 4 endpoint, schemi ed errori |

**Contenuto minimo**

1. `components.schemas.Errore`: `{ error: string, codice: string }`, `required`
   entrambi, `codice` con `enum` dei 18 codici di T-02.
2. `components.schemas.RegistrazioneRequest` / `RegistrazioneResponse` /
   `VerificaRequest` / `VerificaResponse` / `ReinvioRequest` /
   `ReinvioResponse` / `GoogleRequest` / `GoogleResponse`.
3. `password`: `minLength: 8`, `maxLength: 128`, `format: password`,
   descrizione esplicita "nessun requisito di composizione; password comuni
   rifiutate".
4. Ogni risposta di errore con `content.application/json.schema.$ref` a
   `Errore` e `example` con `codice`.
5. `400/409/410/429/500/503` documentati per endpoint, coerenti con la specifica.
6. Nota su `PATCH /utenti` rimossi (non più nel contratto) e su
   `409` come enumerazione accettata per `AC-US02-02`.
7. `servers` con `http://localhost:3000` per lo sviluppo.
8. Sicurezza: nessuna, con descrizione del perché (endpoint pubblici).

**Test-first.** Non è previsto un test automatico del documento; la verifica è
manuale: `npx @redocly/cli lint docs/oas3.yaml` (o Swagger Editor) senza
errori, e confronto riga per riga con le tabelle della specifica.

**AC:** tutti (contratto), in particolare `AC-US02-02` per il `409` e
`AC-US02-04` per `410`/`429`.

---

## 8. Fase 4 — App Flutter (`mobile/`)

> **Nota.** Flutter 3.50.2/Dart 3.14.2 è installato (P4 OK) e il target web è
> disponibile via Edge (P5 OK, §3): T-16…T-21 sono eseguibili su web; il
> target Android resta rimandato.
> L'app è "minima": solo registrazione, verifica, reinvio e Google. Nessun
> login, nessun profilo, nessuna persistenza di sessione. I task sono
> parallelizzabili dopo T-17.

### T-16 — Scaffold e design token

**Comandi**

```
flutter create --org it.qualit --project-name qualit_mobile mobile
```

**File da creare**

| File | Contenuto |
| :--- | :--- |
| `mobile/pubspec.yaml` | Dipendenze: `http`, `google_sign_in`, `app_links`, `flutter_localizations` (SDK), `intl`, `google_fonts`; dev: `flutter_test`, `flutter_lints`, `mocktail` |
| `mobile/lib/main.dart` | `runApp`, `QualitApp`, gestione deep link iniziale |
| `mobile/lib/src/theme/tokens.dart` | Palette da `origin/frontend:src/assets/base.css`: `verdeScuro #41513b`, `verde #61734f`, `verdeChiaro #7d8f5f`, `crema #f4ede7`, `arancio #d57853`; spaziature 4/8/16/24/32; raggi 8/16/24 |
| `mobile/lib/src/theme/theme.dart` | `ThemeData` con `useMaterial3`, `Fraunces` per titoli, `Inter` per testo, contrasto verificato |
| `mobile/lib/src/l10n/app_it.arb`, `app_en.arb`, `app_de.arb` | Tutte le stringhe: titoli, label, errori per `codice`, messaggi di esito |
| `mobile/l10n.yaml` | `arb-dir`, `template-arb-file: app_it.arb`, `output-localization-file` |
| `mobile/analysis_options.yaml` | `flutter_lints` + regole extra (`prefer_const_constructors`, `always_declare_return_types`) |

**Estetica.** Riprendere il prototipo Vue: sfondo crema, card bianche con
bordo tenue, titolo con parola evidenziata in corsivo/verde (pattern
`<h1>Crea la tua <span>vetrina</span></h1>` → "Crea il tuo **profilo**"),
pulsante primario verde scuro a pillola, link secondari verdi, messaggi di
errore in arancio `#d57853` con icona. Nessuna immagine: solo forme e testo.

**Test-first (`mobile/test/theme_test.dart`)**

1. `QualitApp` monta senza eccezioni.
2. `ColorScheme.primary` = `#41513b`; `scaffoldBackgroundColor` = `#f4ede7`.
3. Il titolo usa `Fraunces`, il body `Inter`.
4. Le tre localizzazioni caricano e `AppLocalizations.of(context)` non è null
   per `it`, `en`, `de`.

**AC:** `AC-US02-01` (interfaccia di registrazione presente), trasversale.

---

### T-17 — Client API e modelli

**File da creare**

| File | Contenuto |
| :--- | :--- |
| `mobile/lib/src/api/api_client.dart` | `ApiClient(baseUrl, http.Client)` con `registra`, `verificaEmail`, `reinvioVerifica`, `registraConGoogle`; timeout 15 s; decodifica `{ error, codice }` in `ApiException(codice, status)` |
| `mobile/lib/src/api/api_config.dart` | Base URL da `--dart-define=API_BASE_URL`, default `http://10.0.2.2:3000` su Android, `http://localhost:3000` altrove |
| `mobile/lib/src/models/registrazione.dart` | `RegistrazioneRequest/Response` con `fromJson`/`toJson` |
| `mobile/lib/src/models/esito.dart` | `EsitoVerifica`, `MessaggioReinvio` |
| `mobile/test/api/api_client_test.dart` | Test con `MockClient` di `package:http/testing` |

**Test-first (`mobile/test/api/api_client_test.dart`)**

1. `registra` invia `POST /utenti` con JSON corretto e `Content-Type`.
2. `201` → modello popolato (`idUtente`, `stato`), nessun campo segreto.
3. `409` con `codice = EMAIL_GIA_REGISTRATA` → `ApiException` con quel codice.
4. `410` con `LINK_NON_VALIDO` → `ApiException`.
5. `503` e `500` → codici corretti, nessun crash su body non JSON.
6. Timeout → `ApiException(codice: "TIMEOUT")`.
7. `verificaEmail` invia il token **nel body**, mai in query string.
8. `registraConGoogle` invia `id_token`.

**AC:** `AC-US02-01`, `02`, `04`, `05`.

---

### T-18 — Schermata registrazione con password

**File da creare**

| File | Contenuto |
| :--- | :--- |
| `mobile/lib/src/features/registrazione/registrazione_page.dart` | Form con `nome`, `cognome`, `email`, `password`, `conferma_password`; pulsante Google; link "Hai già un account?" disabilitato/fuori scope |
| `mobile/lib/src/features/registrazione/registrazione_controller.dart` | Stato (`idle`, `loading`, `successo`, `errore`), validazione locale, mapping `codice` → messaggio localizzato |
| `mobile/test/features/registrazione_page_test.dart` | Widget test |

**Regole UX**

- Validazione locale speculare al server: campi obbligatori, email, password
  8–128, conferma uguale (la conferma resta solo client).
- Errori di campo mostrati sotto il campo con `Semantics` e `liveRegion`.
- `409 EMAIL_GIA_REGISTRATA` → banner con invito al login/recupero (fuori scope:
  solo testo).
- Successo → schermata "Controlla la tua email" con l'indirizzo digitato e
  pulsante "Reinvia" (T-19).
- Nessun salvataggio della password, mai: nessun `SharedPreferences`, nessun
  log, `obscureText: true`, `autocorrect: false`, `enableSuggestions: false`.
- Pulsante disabilitato durante la richiesta; niente doppio invio.

**Test-first (`mobile/test/features/registrazione_page_test.dart`)**

| # | Caso | Atteso | AC |
| :--- | :--- | :--- | :--- |
| 1 | Campi vuoti, submit | 4 errori locali, nessuna chiamata HTTP | 01, 02 |
| 2 | Email `mario` | errore email | 02 |
| 3 | Password 7 caratteri | errore policy | 02 |
| 4 | Conferma diversa | errore conferma, nessuna chiamata | 02 |
| 5 | Payload valido | `POST` una volta, spinner, poi schermata di conferma | 01, 04 |
| 6 | `409` | banner email già registrata, form conservato | 02 |
| 7 | `400 PASSWORD_COMUNE` | messaggio localizzato, nessun crash | 02 |
| 8 | Doppio tap | una sola richiesta | 02 |
| 9 | Password | mai presente in `debugDumpApp`/logger | 01 |

**AC:** `AC-US02-01`, `AC-US02-02`, `AC-US02-04`.

---

### T-19 — Verifica email, reinvio e deep link

**File da creare**

| File | Contenuto |
| :--- | :--- |
| `mobile/lib/src/features/verifica/verifica_page.dart` | Stati: verifica in corso, successo, link non valido, errore di rete |
| `mobile/lib/src/features/verifica/reinvio_sheet.dart` | Form email + cooldown 60 s lato UI con countdown, messaggio generico |
| `mobile/lib/src/deeplink/deep_link_handler.dart` | `app_links`: schema `qualit`, host `verifica-email`, parametro `token`; valida forma prima di chiamare l'API |
| `mobile/lib/src/features/verifica/verifica_controller.dart` | Chiama `verificaEmail` con il token, gestisce `410` |
| `mobile/test/features/verifica_page_test.dart` | Widget test |
| `mobile/test/deeplink/deep_link_handler_test.dart` | Unit test |

**Regole**

- `POST /utenti/verifica-email` con token nel body; il token non viene scritto
  in log, né mostrato, né conservato dopo l'uso.
- `410 LINK_NON_VALIDO` → schermata con pulsante "Richiedi un nuovo link".
- `429 TROPPE_RICHIESTE` → countdown e pulsante disabilitato.
- Deep link con token malformato → schermata di errore senza chiamata HTTP.
- Cold start e app in background gestiti entrambi.

**Test-first**

`mobile/test/features/verifica_page_test.dart`
1. Token valido → `200`, schermata di successo.
2. `410` → schermata link non valido + azione reinvio.
3. Errore di rete → messaggio con "Riprova", nessuna perdita di stato.
4. Reinvio → messaggio generico sempre identico per email nota e sconosciuta.
5. `429` → countdown visibile e pulsante disabilitato.

`mobile/test/deeplink/deep_link_handler_test.dart`
6. `qualit://verifica-email?token=abc` → token `abc`.
7. Token con caratteri percent-encoded → decodificato una sola volta.
8. Schema o host errato, token vuoto, token > 200 caratteri → rifiutato.
9. Nessuna chiamata API per link rifiutati.

**AC:** `AC-US02-04`.

---

### T-20 — Google Sign-In

**File da creare**

| File | Contenuto |
| :--- | :--- |
| `mobile/lib/src/features/google/google_sign_in_service.dart` | Wrapper di `google_sign_in` (v7: `GoogleSignIn.instance`), restituisce `idToken` o `null` se annullato |
| `mobile/lib/src/features/google/google_button.dart` | Pulsante Google con logo testuale/icona, label localizzata |
| `mobile/test/features/google_sign_in_test.dart` | Widget/unit test con servizio mockato |

**Regole**

- Se l'utente annulla, nessun errore visibile.
- `id_token` assente dal provider → messaggio localizzato "impossibile
  completare", nessuna chiamata.
- `201` → schermata di successo con stato `attivo` e invito al login (fuori
  scope: solo testo).
- `409 ACCOUNT_GIA_ESISTENTE` → invito al login.
- `401`/`503` → messaggi distinti.

**Test-first**

1. Annullamento → nessuna chiamata, nessun messaggio.
2. Token presente → `POST /utenti/google`, `201`, schermata attivo.
3. `409` → messaggio account esistente.
4. `503` → messaggio servizio non disponibile con "Riprova".
5. `id_token` null → messaggio generico, nessuna chiamata.

**AC:** `AC-US02-05`.

---

### T-21 — Accessibilità, i18n e verifica E2E mobile

**Obiettivo.** Chiudere la DoD frontend della specifica.

**File da creare/modificare**

| File | Intervento |
| :--- | :--- |
| `mobile/test/accessibilita_test.dart` | Test con `meetsGuideline(androidTapTargetGuideline)`, `textContrastGuideline`, `labeledTapTargetGuideline` |
| `mobile/test/i18n_test.dart` | Ogni chiave presente in `app_it.arb` esiste in `en` e `de`; nessuna stringa hardcoded nelle pagine |
| `mobile/test/features/flusso_completo_test.dart` | Registrazione → conferma → reinvio con `MockClient` |
| `mobile/integration_test/registrazione_test.dart` | E2E opzionale contro backend locale (tag `e2e`, escluso da `flutter test`) |
| `mobile/README.md` | Avvio, `--dart-define`, credenziali di seed, limiti |

**Test-first**

1. Contrasto testo/sfondo ≥ 4.5:1 su tutte le schermate; target ≥ 48 dp.
2. Ogni campo ha `labelText` o `Semantics(label:)`; ogni errore è annunciato.
3. `it`, `en`, `de` coprono tutte le chiavi; nessuna stringa italiana hardcoded.
4. Il flusso completo produce 3 richieste HTTP nell'ordine atteso.
5. Tema scuro non richiesto: l'app forza `ThemeMode.light` (coerente col
   prototipo) e lo dichiara.

**AC:** tutti, con enfasi su `AC-US02-01` (WCAG) e `AC-US02-04` (reinvio).

---

## 9. Fase 5 — Chiusura

### T-22 — Documentazione e changelog

**File da modificare**

| File | Intervento |
| :--- | :--- |
| `docs/backlog.md` | `US-02` → "Completata"; note per `US-01` (precondizione `stato = attivo`, rimozione `PATCH`) |
| `docs/requirements.md` §8 | Confermare `CH-ACC-07`…`CH-ACC-13`; aggiungere `CH-ACC-13` (app Flutter) se non creato in T-01 |
| `backend/.env.example` | Aggiungere `GOOGLE_CLIENT_IDS`, `REINVIO_ATTESA_SECONDI` |
| `README.md` | Sezione "Avvio backend", "Test", "App mobile", database `qualit_test` |
| `specs/accesso-autenticazione/us-02-registrazione-cittadino/plan.md` | Spuntare i task completati e annotare gli scostamenti |

**Verifica finale (checklist)**

- [ ] `npm test` verde con DB `qualit_test`, nessun test saltato.
- [ ] `npm test` non richiede un server in ascolto né una connessione Internet (Google mockato).
- [ ] `flutter test` verde; `flutter analyze` senza warning.
- [ ] `schema.sql` applicabile da zero e due volte di fila.
- [ ] `seed.sql` senza password in chiaro.
- [ ] Nessuna occorrenza di `scrypt$` o `password:` nei log generati dai test.
- [ ] `docs/oas3.yaml` valido e coerente con i test.
- [ ] `git grep -n "PATCH /utenti"` non trova più implementazioni.

**AC:** tutti.

---

## 10. Ordine di esecuzione e milestone

| Milestone | Task | Esito verificabile |
| :--- | :--- | :--- |
| **M1 — Fondamenta** | T-01 → T-03 → T-02 → T-04 → T-06 → T-05 | `npm test` esegue setup, schema e seed test; documenti allineati |
| **M2 — Registrazione** | T-07 | `POST /utenti` completo, transazionale, testato |
| **M3 — Verifica** | T-08 | Conferma e reinvio con cooldown e token monouso |
| **M4 — Google** | T-09 | Registrazione Google con verifica robusta |
| **M5 — Chiusura backend** | T-10 → T-11 → T-15 | `PATCH` rimossi, suite E2E, OAS definitivo |
| **M6 — Mobile** | T-16 → T-17 → (T-18 ∥ T-19 ∥ T-20) → T-21 | App minima completa e accessibile |
| **M7 — Rilascio** | T-22 | DoD soddisfatta, backlog aggiornato |

**Parallelizzazione**

- T-02 e T-04 possono procedere in parallelo dopo T-01 solo se T-03 esiste già;
  in pratica T-03 non dipende da T-02, quindi la sequenza M1 è
  T-01 → T-03 → T-02 → T-04 → T-06 → T-05.
- T-09 e T-08 sono indipendenti tra loro (entrambi dipendono da T-07) e possono
  essere sviluppati in parallelo da due persone.
- T-18, T-19, T-20 sono indipendenti dopo T-17.
- T-15 richiede solo il contratto finale: può iniziare quando T-07 è stabile e
  chiudersi dopo T-09.

**Stima indicativa** (una persona, senza blocchi infrastrutturali):
M1 1–1,5 giorni; M2 1,5; M3 1; M4 1; M5 0,5; M6 3–4; M7 0,5. Totale ≈ 9–10
giorni-uomo. Flutter è installato dal 2026-12-09 (§3), quindi M6 non è più
condizionata da P4/P5 sul target web.

---

## 11. Matrice test → acceptance criteria

| AC | Test backend | Test mobile | Scenari |
| :--- | :--- | :--- | :--- |
| `AC-US02-01` | `utenti.registrazione.test.js` #1, #3, #4; `validazione.test.js` #13; `e2e` #1, #5 | `registrazione_page_test` #1, #5, #9; `theme_test` | S01, S02, S21 |
| `AC-US02-02` | `utenti.registrazione.test.js` #2, #5–#8, #11; `validazione.test.js`; `schema.test.js` #2, #6; `utenti.patch-rimossi` | `registrazione_page_test` #1–#8; `api_client_test` #3 | S02–S08, S18, S20, S21 |
| `AC-US02-03` | `schema.test.js` #6; `utenti.registrazione.test.js` #9, #10; `utenti.google.test.js` #4; `e2e` #3 | — (nessun caso d'uso mobile distinto) | S06, S07, S19 |
| `AC-US02-04` | `token.test.js`; `utenti.verifica.test.js` #1–#13; `utenti.registrazione.test.js` #2, #12; `e2e` #1, #2 | `verifica_page_test` #1–#5; `deep_link_handler_test` #6–#9; `flusso_completo_test` | S01, S09–S15, S21, S22 |
| `AC-US02-05` | `google.test.js`; `utenti.google.test.js` #1–#10; `e2e` #4 | `google_sign_in_test` #1–#5 | S16–S20 |

**Regola di copertura.** Nessun AC è considerato coperto solo da test unitari:
serve almeno un test di integrazione che tocchi il database reale e la rotta
HTTP, più il test mobile corrispondente dove l'AC ha una componente UI.

---

## 12. Rischi e mitigazioni

| # | Rischio | Probabilità | Impatto | Mitigazione |
| :--- | :--- | :--- | :--- | :--- |
| R1 | Credenziali MariaDB non disponibili per `qualit_test` | Risolta 2026-12-09 (§3) | Blocca M1–M5 | Utente dedicato `qualit_test` creato e verificato; password solo nel password manager locale, da scrivere in `backend/.env.test` in T-03. **Non** usare `qualit` di sviluppo: i test truncano le tabelle |
| R2 | Flutter assente sulla macchina | Risolta 2026-12-09 (§3) | Blocca M6 | SDK 3.50.2 installato, target web via Edge verificato; un eventuale target Android richiederà Android SDK + JDK 17 |
| R3 | `google-auth-library` cambia API tra versioni | Media | M4 | Fissare la major in `package.json`; isolare tutto in `lib/google.js` così il cambio tocca un solo file |
| R4 | Test concorrenti sullo stesso DB | Media | Flakiness | `--runInBand`, `resetDatabase()` in `beforeEach`, transazioni brevi |
| R5 | `CHECK` non applicati da versioni vecchie di MariaDB | Bassa | Schema diverso in CI | Verificare `SELECT VERSION()`; documentare il minimo (≥ 10.2) |
| R6 | Collation accent-insensitive confonde email diverse | Bassa | `409` inatteso | Documentato (`C-15`); test esplicito su `josé` vs `jose` marcato come comportamento noto |
| R7 | Outbox contiene segreti in chiaro | Certa in sviluppo | Fuga se deployata | Tabella creata solo da `schema.sql`; nota nel README; nessun endpoint che la legge; verifica in code review che non esista in produzione |
| R8 | Doppio invio mobile durante latenza | Media | Duplicati | Pulsante disabilitato in `loading`, test #8 di T-18 |
| R9 | Deep link non registrato su iOS/Android | Media | `AC-US02-04` non usabile su device | Configurare `AndroidManifest.xml` (`intent-filter` schema `qualit`) e `Info.plist` (`CFBundleURLTypes`) in T-19; test manuale su entrambe le piattaforme |
| R10 | Policy password più permissiva del previsto per gli stakeholder | Media | Rifacimento UI/test | T-01 registra la decisione in `requirements.md` prima di scrivere codice |

---

## 13. Definition of Done (specifica US-02)

Questa sezione estende, non sostituisce, la Definition of Done di progetto
(`.github/pull_request_template.md`): prima di chiudere l'issue vanno
verificate entrambe.

**Backend**

1. I quattro endpoint rispondono come da specifica, con `codice` stabile.
2. Ogni AC ha almeno un test di integrazione verde su DB reale.
3. `PATCH /utenti` e `PATCH /utenti/:id_utente` restituiscono `404`.
4. Nessun percorso scrive password in chiaro; nessun log contiene segreti.
5. Transazioni: nessuno stato parziale in caso di errore (test #12/#13 di T-07).
6. `docs/oas3.yaml` valido e allineato.

**Mobile**

7. Registrazione con password e Google, verifica e reinvio funzionanti su
   Android e web (iOS se disponibile).
8. `flutter test` e `flutter analyze` verdi, accessibilità verificata.
9. i18n `it`/`en`/`de` completa.
10. Nessuna password o token persistito o loggato.

**Documentazione**

11. `requirements.md` contiene `CH-ACC-07`…`CH-ACC-13`.
12. `backlog.md`, `AGENTS.md` e `README.md` aggiornati.
13. Questo piano riporta lo stato finale dei task.

---

## 14. Punti aperti residui (non bloccanti)

| Punto | Effetto | Dove si chiude |
| :--- | :--- | :--- |
| Invio email reale, template e provider | Solo outbox di sviluppo | Epica notifiche / produzione |
| Login e JWT | `US-01` deve leggere `stato` e `pw` hash | `US-01` |
| Cambio password per account solo Google (`pw NULL`) | Non specificato | `US-01` |
| Sospensione account | Solo enum, nessun flusso | `US-10` |
| Rate limiting per IP e TLS | Infrastruttura | Deployment (`C-27`) |
| Unicità cross-tabella `negozio`/`utente` | Volutamente assente | `US-06` deve confermarlo |
| Riconciliazione con `origin/feture/us-06` | Formato hash e framework di test diversi | Merge di `US-06` |

---

## Stato di esecuzione (sessione TDD US-02, 2026-12-15)

Esecuzione task per task su `feature/us-02`, con `npm test` / `flutter test`
dopo ogni task, lettura del diff e commit dedicato. Base `42577b1`.

| Task | Esito | Commit |
| :--- | :--- | :--- |
| T-01 | ✅ solo i residuali (codici nelle tabelle errori §4, rimozione `429` da `POST /utenti`, esiti §9.2): il resto era gia' recepito nel riallineamento (`CH-ACC-07`…`13`, spec approvata, backlog) | `9074e28` |
| T-03 | ✅ harness Jest/Supertest, `qualit_test`, CI senza `--if-present` | `072e086` |
| T-02 | ✅ `lib/errori.js` + handler JSON (`400/404/413/500`) | `fa9e85c` |
| T-04 | ✅ `schema.sql` a 4 tabelle (utente/token/outbox/negozio) | `75ce8de` |
| T-06 | ✅ `lib/password.js`, `password-comuni.js` (8 438 voci), `token.js`, `validazione.js` | `766f497` |
| T-05 | ✅ `seed.sql` con hash + `scripts/genera-hash.mjs` | `d238ebf` |
| T-07 | ✅ `POST /utenti` transazionale + `lib/outbox.js` | `bfaf9b8` |
| T-08 | ✅ verifica monouso + reinvio con cooldown da env | `242331f` |
| T-09 | ✅ `POST /utenti/google` con JWKS locali firmate (D7) | `7303c7c` |
| T-10 | ✅ `PATCH` pubblici rimossi, regressione `404` | `8d0d4c5` |
| T-11 | ✅ suite E2E backend (5 flussi) | `e6e9d0c` |
| T-15 | ✅ `docs/oas3.yaml` riscritto e validato con Redocly (2 warning attesi) | `64d4d84` |
| T-16 | ✅ scaffold Flutter `mobile/`, tema, ARB it/en/de | `b10bfa9` |
| T-17 | ✅ `ApiClient` + modelli | `14b95a7` |
| T-18 | ✅ schermata registrazione + controller | `46435a5` |
| T-19 | ✅ verifica/reinvio/deep link + intent-filter Android | `61b781a` |
| T-20 | ✅ Google Sign-In mobile (servizio iniettabile) | `a83c713` |
| T-21 | ✅ accessibilita' AA, i18n, flusso completo, `integration_test/` taggato `e2e` | `45b6808` |
| T-22 | ✅ questa sezione + backlog/README/AGENTS | (questo commit) |

**Scostamenti registrati**

1. T-03: aggiunti `src/db.js` (preferenza `DB_NAME_TEST` in `NODE_ENV=test`),
   `test/helpers/config-test.js` e `test/setupAfterEnv.js` rispetto alla lista
   file originale; `token.js` helper creato senza dipendere da `lib/token.js`.
2. T-07 caso 12: outbox non scrivibile simulata con `DROP TABLE email_outbox`
   (e ripristino schema) invece del mock del modulo ESM — stesso atteso
   `503` + rollback, integrazione piu' reale.
3. T-09: `GOOGLE_CLIENT_IDS` assente → `503 SERVIZIO_GOOGLE_NON_DISPONIBILE`
   (fail-fast del validatore resta testato in unit); verifica JWKS locale via
   stub di `getFederatedSignonCertsAsync` con firma RS256 reale (v11.4.1).
4. T-15: enum `codice` = 21 valori (la mappa include anche `NON_TROVATO` e
   `RICHIESTA_TROPPO_GRANDE`, assenti dall'elenco "18" del plan); nomi schema
   `RegistrazioneRequest/Response`, `VerificaRequest/Response`, ecc.
5. Flutter: `google_fonts` v9 restituisce `TextTheme` di `material_ui`
   (incompatibile) — il tema parte da `ThemeData.light()`; la depreca SDK
   `flutter/material → material_ui` e' soppressa in `analysis_options.yaml`
   (tocca anche il codice generato). Target verifica web (D8): Android/iOS su
   device non eseguiti, `integration_test/` resta opzionale non lanciato
   nella sessione.
6. Scenario S15 (login negato prima della conferma): endpoint di US-01,
   in US-02 e' verificata solo la precondizione (`stato = in_attesa`, nessun
   JWT emesso); la matrice AC e' coperta comunque da test di integrazione
   reali su ogni AC-US02-xx.

---

## 15. Riferimenti

- `specs/accesso-autenticazione/us-02-registrazione-cittadino/spec.md` — requisiti e scenari.
- `specs/accesso-autenticazione/intent.md` — vincoli dell'epica.
- `docs/requirements.md` §2, §4 (`UC-04`), §5, §8 — tracciabilità e change.
- `AGENTS.md` — convenzioni di codice e struttura.
- `database/schema.sql`, `database/seed.sql` — modello dati.
- `backend/src/routes/utenti.js`, `backend/src/app.js`, `backend/src/db.js` — codice esistente.
- `origin/frontend:src/assets/base.css` — palette e font di riferimento.
- OWASP ASVS 5.0, V6 "Authentication"; OWASP Password Storage Cheat Sheet; GDPR art. 5, 25, 32; NIS2 (UE) 2022/2555 art. 21.
