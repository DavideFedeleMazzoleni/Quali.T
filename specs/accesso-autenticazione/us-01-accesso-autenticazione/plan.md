# Plan — US-01 Accesso e autenticazione utenti, negozianti e operatore

| Campo | Valore |
| :--- | :--- |
| Area | Accesso e autenticazione (`specs/accesso-autenticazione/intent.md`, `Stato: approvato`, nota di aggiornamento 2026-12-17 in testa) |
| Specifica di riferimento | `specs/accesso-autenticazione/us-01-accesso-autenticazione/spec.md` — `Stato: approvato`, §11 «Domande aperte: Nessuna», concern C-01…C-06 chiuse con decisione stakeholder 2026-12-17 (§10) |
| Refinement di riferimento | `specs/accesso-autenticazione/us-01-accesso-autenticazione/refinement.md` (`Stato: approvato`; scenari S01–S24/SP01–SP04, proposte `CH-ACC-15`…`CH-ACC-23`) |
| User story | `US-01` — Accesso e autenticazione utenti, negozianti e operatore; collegamenti `RF1`, `RF2`, `RF4`; `UC-03` |
| Acceptance criteria | `AC-US01-01` … `AC-US01-07` (registrati in `docs/requirements.md` §5); nuovi AC del profilo cittadino **provvisori** `AC-US01-08` … `AC-US01-11` — numerazione definitiva ratificata al gate con registrazione formale `CH-ACC-21` (FU-03, §3-bis); finché non ratificati non vanno trattati come ID normativi già registrati |
| Mockup | `MU-Fig.3` (login mobile), `MU-Fig.4` (profilo cittadino), `MU-Fig.25` (login business/operatore; scostamento per superficie operatore separata, spec §8.3) |
| Branch | `feature/us-01-accesso-autenticazione` |
| Base | `ecc3afa` («docs: approva spec US-01») su `develop @ d9b4c9f` + commit docs della US-01; nessun cambio branch, nessun commit in questa fase |
| Stato | approvato |
| Data | 2026-12-17 |
| Autore | `plan-writer` |

> Questo piano non autorizza modifiche a codice, test, `docs/oas3.yaml`,
> `docs/requirements.md` o `spec.md`. L'implementazione segue il protocollo TDD
> di `AGENTS.md` §10: per ogni AC, test rosso riproducibile → implementazione
> minima → verde → refactor, con evidenza riproducibile in tabella AC ↔ verifica.

---

## 1. Decisioni recepite dalla spec (sintesi vincolante per i task)

| # | Decisione | Fonte spec |
| :--- | :--- | :--- |
| D-A | Invalidazione JWT con `token_version` intero per account/ruolo e claim `tv` (scadenza 1 h invariata); incremento atomico a cambio riuscito e a reset confermato; login/collegamento Google/registrazione non lo modificano; a cambio riuscito nuova `SessioneResponse`, a reset nessun JWT | §2.3, §6 |
| D-B | Token legacy negoziante senza `tv`: `tv` assente ⇒ `0` (default migrazione), valido fino a scadenza naturale finché l'account non ruota; token forgiati dai test US-06 su righe `token_version = 0` continuano a funzionare | §2.4, scenario S25 |
| D-C | Middleware comune parametrico per ruolo (`authenticateRuolo(...)`/`requireRuolo(...)`, forma esatta al plan — fissata in T-02/T-03): assente/malformato/scaduto ⇒ `401 NON_AUTENTICATO`; ruolo fuori insieme ammesso ⇒ `403 RUOLO_NON_AUTORIZZATO` con precedenza sulla verifica `tv`; `tv` stantio/account inesistente ⇒ `401`; `JWT_SECRET` assente ⇒ `500` senza bypass | §2.2 |
| D-D | Ruolo dalla superficie/endpoint, mai da parametro utente: `/utenti/login|google/login` ⇒ `cittadino`, `/negozi/login` ⇒ `negoziante`, `/operatori/login` ⇒ `operatore`; stessa email ammessa tra cittadino e negozio con sessioni/`token_version` indipendenti | §2.1, §4, S04/S12 |
| D-E | Errori generici per default (`401 CREDENZIALI_NON_VALIDE`, campi login assenti ricondotti allo stesso `401`); eccezioni distinte **solo dopo** credenziali corrette (`403 EMAIL_NON_CONFERMATA` per cittadino `in_attesa`, `403 ACCOUNT_SOSPESO` per qualsiasi ruolo sospeso); password errata su account non attivo resta `401` generico | §3, S05/S06/S06b/S06c/S06d |
| D-F | Superficie operatore separata: `POST /operatori/login`, tabella `operatore` singleton (`id_operatore = 1`), seed demo versionato `operatore@qualit.local`, provisioning manuale in produzione, **nessun endpoint di creazione** e nessun `GET /operatori/me` | §4.4, §5.2, §8.3 |
| D-G | Reset password per tutti i ruoli: risposta **`202` uniforme sempre** (account attivo, email sconosciuta, non attivo, in cooldown — nessun `429`/`Retry-After`), ammessa solo per account attivo, token monouso 1 h solo hash SHA-256, cooldown 60 s, **primo link valido durante il cooldown** finché una richiesta ammessa successiva non lo sostituisce, conferma senza auto-login (`200 {message}`), `410 LINK_NON_VALIDO` identico per sconosciuto/usato/sostituito/scaduto, policy KO non consuma il token | §6, S16–S20 |
| D-H | Login Google cittadino nuovo (`POST /utenti/google/login`) distinto dalla registrazione US-02; ordine esiti §4.3: già collegato ⇒ login; email verificata coincidente con cittadino solo-password **attivo** ⇒ collegamento condizionato in transazione; `in_attesa`/`sospeso` ⇒ `403` distinto senza collegamento; `google_sub` diverso ⇒ `401`; account inesistente ⇒ `403 REGISTRAZIONE_NECESSARIA`, creazione **mai** dal login | §4.1, §4.3, S07/S07b/S08/S09/S09b |
| D-I | Registrazione Google con password locale obbligatoria (`POST /utenti/google` + `password` in policy `CH-ACC-07`, ordine §9.1); nuovi account con `pw` impostata; legacy `pw IS NULL`: login Google ammesso, cambio con «attuale» negato `401` finché assente, reset da link crea la password; seed demo rigenerato con `pw` anche sulla riga Google di prova | §4.3/§5.4/§9.1, S07c |
| D-J | Profilo cittadino esteso a `MU-Fig.4`: `GET/PATCH /utenti/me`; colonne `telefono VARCHAR(20) NULL`, `indirizzo VARCHAR(255) NULL`, `foto VARCHAR(255) NULL` **solo riferimento** (URL assoluto `http(s)` o percorso relativo, mai binario/`data:`), `notifiche_offerte`/`notifiche_email DEFAULT TRUE`, `notifiche_sms DEFAULT FALSE`; email fissa ⇒ `400 EMAIL_NON_MODIFICABILE` **atomica**; `PATCH` atomici anche per gli altri errori di validazione (`CAMPO_NON_VALIDO`/`NOME_NON_VALIDO`/`COGNOME_NON_VALIDO`/`CAMPO_OBBLIGATORIO`); campi esclusi mai esposti (`pw`, `google_sub`, `punti`, `stato`, `data_verifica_email`, `token_version`) e campi sconosciuti ignorati | §5.1, §7.6, SP01–SP04, provv. `AC-US01-08`…`11` |
| D-K | Breaking accettati: `password` obbligatoria su `POST /utenti/google` (ordine presenza ⇒ verifica ⇒ policy ⇒ insert, duplicato `409` senza collegamento); `POST /negozi/me/password` da `204` a `200` con nuova sessione; `POST /negozi/login` + claim `tv`/`ruolo` ed errori `{error, codice}` | §9.1, §9.2 |
| D-L | `email_outbox` + `fk_operatore` (proprietario esclusivo applicativo), tipo `reimpostazione_password` riutilizzato per tutti i ruoli; link reset: deep link `qualit://reimposta-password?token=…` per il cittadino, percorso web con token per negozio/operatore, token sempre POSTato nel body e mai loggato | §5.3, §5.5, §8 |
| D-M | Codici nuovi stabili (§4.5): `CREDENZIALI_NON_VALIDE`, `EMAIL_NON_CONFERMATA`, `ACCOUNT_SOSPESO`, `REGISTRAZIONE_NECESSARIA`, `NON_AUTENTICATO`, `RUOLO_NON_AUTORIZZATO`, `EMAIL_NON_MODIFICABILE`, `CAMPO_NON_VALIDO`; comuni `RICHIESTA_NON_VALIDA`/`RICHIESTA_TROPPO_GRANDE`/`ERRORE_INTERNO`/`SERVIZIO_EMAIL_NON_DISPONIBILE`/`SERVIZIO_GOOGLE_NON_DISPONIBILE`; `TROPPE_RICHIESTE` resta solo per endpoint preesistenti fuori US-01 | §4.5 |

Fuori scope (non pianificato): Google per negozi/operatore (FU-02), SMTP reale,
refresh token, 2FA, logout lato server, creazione self-service operatore,
modifica email cittadina, sospensione/riattivazione (US-10), upload binario foto,
nuovi stati account, RNF di misura completi (US-11…US-14; qui N/A motivati in DoD).

---

## 2. Whitelist di scope (da spec §1 e §9; nessuna estensione)

- **Backend**: `backend/src/lib/` (`errori.js`, `token.js`, `outbox.js`, e — se il
  task lo richiede — nuovo modulo di sessione/reset condiviso), `backend/src/auth/`
  (`authenticate.js`), `backend/src/routes/` (`utenti.js`, `negozi.js`, nuovo
  `operatori.js`, `prodotti.js` solo per la protezione ruolo/`tv` esistente),
  `backend/src/app.js` (mount `/operatori`).
- **Dati**: `database/schema.sql`, nuovo file in `database/migrations/` con data
  corrente (convenzione US-06), `database/seed.sql`.
- **Test backend**: `backend/test/` (nuovi file `utenti.login.test.js`,
  `utenti.google-login.test.js`, `utenti.profilo.test.js`, `utenti.cambio-password.test.js`,
  `password-reset.test.js`, `operatori.auth.test.js`, `auth.authenticate.test.js` —
  nomi indicativi da fissare in implementazione coerentemente con gli esistenti
  `utenti.*.test.js`/`negozi.auth.test.js`; aggiornamento di
  `utenti.google.test.js` US-02 e `negozi.auth.test.js` US-06; helper in
  `backend/test/helpers/`).
- **Mobile**: `mobile/lib/` (feature login/profilo/reset, `api/api_client.dart`,
  `features/messaggi_errore.dart`, `deeplink/deep_link_handler.dart`, ARB in
  `lib/src/l10n/`), `mobile/test/` (nuovi test di feature + aggiornamenti a
  `google_sign_in_test.dart`/`registrazione_page_test.dart`/`flusso_completo_test.dart`).
- **Frontend web**: `frontend/src/api/business.js`, `frontend/src/router/index.js`,
  `frontend/src/view/operator/StaffLoginView.vue` (superficie separata §8.3),
  viste reset/cambio esistenti o nuove minime riusando componenti/token,
  `frontend/design/MOCKUP-REVIEW.md` (nota scostamento `MU-Fig.25`) e screenshot in
  `frontend/design/verifica/`.
- **Contratto**: `docs/oas3.yaml` **solo** in T-14, per allineamento finale
  contratto→implementazione (già esteso a v0.6.0 dalla spec; §9.3).
- **Esclusi**: `docs/requirements.md`, `AGENTS.md`, `spec.md`/`refinement.md`,
  `.github/pull_request_template.md`, nuove dipendenze, nuovi test runner Vue.

---

## 3. Prerequisiti verificabili (ambiente/harness reali, §2 `AGENTS.md`)

Verifica prima di T-01; se un prerequisito manca: **fermarsi e segnalare al
coordinatore, mai improvvisare** (protocollo TDD §10 punto 4).

| # | Prerequisito | Come verificarlo | Se manca |
| :--- | :--- | :--- | :--- |
| P-01 | **FU-03 (umano, parallelo)**: registrazione formale in `docs/requirements.md` §8 delle `CH-ACC-15`…`CH-ACC-23` ratificate, numerazione definitiva dei nuovi AC del profilo (provvisori `AC-US01-08`…`11`) e restima 5 SP in backlog | Controllo §8 requisiti + backlog al gate `/gate` della spec | Non bloccante per la redazione di questo piano; **bloccante per approvazione/gate del piano e per la PR**: se la numerazione definitiva differisce dai provvisori, aggiornare i riferimenti AC in plan, test e messaggi di commit prima dell'implementazione. Atto umano/di gate, non eseguito da questo piano |
| P-02 | Branch e base: `feature/us-01-accesso-autenticazione` @ `ecc3afa` | `git rev-parse --abbrev-ref HEAD`, `git rev-parse --short HEAD` | Fermarsi e segnalare; non cambiare branch |
| P-03 | Node ≥ 24 e npm; script backend reali | `node -v`, `npm -v`; `cd backend; npm ci` (script in `backend/package.json`: `test` = Jest `--runInBand`, `test:integration`) | Fermarsi; non introdurre script nuovi |
| P-04 | MariaDB attivo e DB `qualit_test` creabile/usabile (utente di test in `backend/.env.test`, gitignored; mai in repo/chat) | Avvio suite esistente `cd backend; npm test` (setup applica `database/schema.sql` su `qualit_test`, vedi `backend/test/setup.js`/`helpers/db.js`) — atteso verde prima di T-01 | Fermarsi e segnalare (ambiente); in CI vale il servizio `mariadb:11` con credenziali via env (D9), non `.env.test` |
| P-05 | Variabili backend: `PORT`, `DB_HOST/PORT/USER/PASSWORD/NAME`, `JWT_SECRET`, `GOOGLE_CLIENT_IDS`, `REINVIO_ATTESA_SECONDI` (vedi `backend/.env.example`) | Presenza locale in `backend/.env` / `.env.test` (solo nomi, mai valori in chat/repo); `JWT_SECRET` assente ⇒ comportamento atteso `500` (§2.2 p.6), non bypass | Fermarsi e segnalare; credenziali Google reali **non** richieste per `npm test` (D7) |
| P-06 | Google per i test: JWKS locali (`backend/test/helpers/google-token.js`, `GOOGLE_CLIENT_IDS=test-client-id`) | Esecuzione esistente `backend/test/utenti.google.test.js` verde | Fermarsi; nessun progetto Google Cloud da creare |
| P-07 | Flutter SDK e `flutter test` + `flutter analyze` in `mobile/` (dipendenze attuali: `google_sign_in`, `app_links`, `http`, `intl`; dev: `flutter_test`, `mocktail`) | `flutter --version`, `cd mobile; flutter test` baseline verde su `feature/us-02` esistente | Fermarsi per i task mobile (T-10/T-11); i task backend possono procedere solo se il coordinatore lo accetta esplicitamente |
| P-08 | Gate frontend: `cd frontend; npm run design:check` + `npm run build` verdi in baseline; **nessun test runner Vue** in `frontend/package.json` e nessuna introduzione senza decisione | Esecuzione baseline prima di T-12 | Fermarsi per T-12; non aggiungere Vitest/Jest Vue di iniziativa |
| P-09 | Screenshot/mockup: `agent-browser` o equivalente per 1280×720 e 390×844, nota in `frontend/design/MOCKUP-REVIEW.md` per scostamento `MU-Fig.25` (§8.3, C-02) | Presenza cartella `frontend/design/verifica/` aggiornabile in T-12 | Segnalare; la nota `MOCKUP-REVIEW.md` resta attività di implementazione (T-12), non prerequisito di questo piano |
| P-10 | Harness esistente letto: router per risorsa montati in `backend/src/app.js` (`/utenti`, `/negozi`, `/prodotti`; `/operatori` da aggiungere), `authenticate.js` attuale solo `negoziante` senza DB, errori `{error}` senza `codice` su login/cambio negozio, outbox solo verifica esistente, seed con riga Google `pw NULL` (Luca) | Letture fatte in redazione (vedi §9); test esistenti verdi (P-04) | Se lo stato reale diverge: fermarsi e segnalare scostamento prima di T-01 |

---

## 4. Task TDD in ordine di dipendenza

Convenzioni per ogni task: **test prima** (red) → implementazione minima (green) →
refactor con suite verde. I messaggi di commit citano gli ID
(es. `feat(auth): middleware comune per ruolo con tv [RF2, US-01, AC-US01-05]`).
Commenti in italiano con ID (`// US-01 / RF2 / UC-03: …`). Giochi di parole sugli
AC provvisori: finché FU-03 non è chiuso, nei test/commit si citano
`provv. AC-US01-08`…`11` con nota; alla ratifica si sostituiscono con gli ID
definitivi senza rinumerare altro.

### T-01 — Schema, migration e seed (base dati di tutti i task backend)

- **File**: `database/schema.sql` (modifica), nuovo `database/migrations/<data>-us01-accesso.sql`,
  `database/seed.sql`; test `backend/test/schema.test.js`, `backend/test/seed.test.js` (estensione).
- **Cosa fare**: `utente` + `token_version INT NOT NULL DEFAULT 0` + colonne profilo
  `telefono`/`indirizzo`/`foto`/`notifiche_*` (def §5.1); `negozio.token_version`;
  nuova `operatore` singleton (`CHECK id_operatore = 1`, `stato_account` enum,
  `token_version`); nuova `token_reset_password` (§5.3, FK cascade, esclusività
  applicativa); `email_outbox.fk_operatore` + indice/FK; DROP ordinati in schema.
  Migration per DB esistenti con soli `NULL`/default su tabelle popolate.
  Seed: riga `operatore@qualit.local` con hash D2 demo (password dichiarata solo
  nel commento), riga Google demo con `pw` impostata, valori profilo demo
  facoltativi per il cittadino di prova.
- **Test prima (red)**: estendere `schema.test.js`/`seed.test.js` — colonne/tabelle
  presenti, PK=1 rifiuta seconda riga operatore, FK reset, default `token_version = 0`,
  default notifiche, seed: login demo operatore possibile a livello dati,
  riga Google di prova con `pw` NOT NULL.
- **AC coperti**: prerequisito dati per `AC-US01-01`…`07`, provv. `AC-US01-08`…`11` (nessun AC chiuso da solo).
- **Dipendenze**: P-03/P-04.

### T-02 — Codici errore, helper sessione e link reset condivisi

- **File**: `backend/src/lib/errori.js` (modifica), `backend/src/lib/token.js` (modifica:
  scadenza reset 1 h + `linkResetPassword`), nuovo `backend/src/lib/sessione.js`
  (emissione JWT `{sub, role, tv}`, shape `SessioneResponse {token, ruolo, email}` —
  decisione di forma del plan), `backend/src/lib/outbox.js` (accodamento reset con
  proprietario cooperante); test `backend/test/lib/errori.test.js` (estensione),
  `backend/test/lib/token.test.js` (estensione), nuovo `backend/test/lib/sessione.test.js` se introdotto.
- **Cosa fare**: registrare i codici §4.5 con status/messaggi in italiano in `CODICI`;
  helper unico per firmare JWT con `tv` (1 h, HS256) usato da tutti i login/cambi;
  helper outbox reset (`tipo = 'reimpostazione_password'`, proprietario
  utente/negozio/operatore, token in chiaro solo nel corpo).
- **Test prima (red)**: mapping codice→status per gli 8 nuovi codici; firma/verifica
  round-trip con claim `role`/`tv`/`sub` e scadenza; `linkResetPassword` formato e hash.
- **AC coperti**: `AC-US01-03` (codici generici/distinti), supporto `AC-US01-01`/`02`/`06`/`07`.
- **Dipendenze**: T-01 (solo per i codici non serve DB; ordinato dopo per wiring outbox).

### T-03 — Middleware comune per ruolo con verifica `token_version` e legacy

- **File**: `backend/src/auth/authenticate.js` (riscrittura parametrica; mantenere
  export `authenticate` come configurazione `negoziante` per compatibilità path
  esistenti `/negozi*` e `/prodotti*`), `backend/src/app.js` solo se serve wiring;
  test nuovo `backend/test/auth.authenticate.test.js`, estensione
  `backend/test/negozi.auth.test.js`.
- **Cosa fare**: fabbrica `authenticateRuolo(ruoli)`/`requireRuolo(...)` async:
  header Bearer malformato/assente o firma/scadenza KO ⇒ `401 NON_AUTENTICATO`;
  ruolo fuori insieme ⇒ `403 RUOLO_NON_AUTORIZZATO` (prima di lookup/`tv`);
  `sub` non intero positivo ⇒ `401`; lookup nella tabella del ruolo, `tv` assente ⇒ `0`,
  `tv` ≠ corrente o account inesistente ⇒ `401 NON_AUTENTICATO`; `JWT_SECRET` assente
  ⇒ `next(Error)` ⇒ `500 ERRORE_INTERNO`; popola `req.auth` in forma coerente per i
  tre ruoli senza rompere `req.auth.idNegozio` esistente sulle rotte negozio.
- **Test prima (red)**: matrice token {assente, malformato, scaduto, forgiato HS256
  valido} × rotta {cittadino, negoziante, operatore} → 401/403 attesi (S10/S11/S15-prima-parte/S23);
  token legacy senza `tv` su `token_version = 0` accettato, dopo incremento rifiutato
  (S25); `tv` stantio ⇒ 401 (S21/S22 lato middleware); preferenza 403-ruolo su 401-`tv`.
- **AC coperti**: `AC-US01-02`, `AC-US01-05`, `AC-US01-01` (S23).
- **Dipendenze**: T-01, T-02.

### T-04 — Login email/password per i tre ruoli con messaggi distinti

- **File**: `backend/src/routes/utenti.js` (`POST /login`), `backend/src/routes/negozi.js`
  (`POST /login` allineato), nuovo `backend/src/routes/operatori.js`
  (`POST /login`), `backend/src/app.js` (mount `/operatori`);
  test nuovi `backend/test/utenti.login.test.js`, `backend/test/operatori.auth.test.js`,
  estensione `backend/test/negozi.auth.test.js`.
- **Cosa fare**: ordine §3 — prima credenziali (email sconosciuta/password errata/
  campi assenti ⇒ `401 CREDENZIALI_NON_VALIDE` con `codice`), poi stato
  (`in_attesa`⇒`403 EMAIL_NON_CONFERMATA`, `sospeso`⇒`403 ACCOUNT_SOSPESO`, nessun JWT);
  successo ⇒ `200 SessioneResponse` con `tv` corrente via helper T-02; negozio:
  aggiunta `ruolo` + errori con `codice` (non più solo `error`); operatore: nessuna
  registrazione, lookup singleton.
- **Test prima (red)**: S01 (cittadino attivo → 200, claim `role=cittadino`, `tv`, exp 1 h),
  S02 (negozio → 200 + `tv`/`ruolo`), S03 (operatore seed → 200; nessun endpoint creazione →
  404 JSON su `POST /operatori`), S04 (stessa email cittadino+negozio, password diverse,
  due sessioni indipendenti), S05 (password errata → 401 generico su tre superfici),
  S06 (email sconosciuta / non attivo con password errata → stesso 401),
  S06b (`in_attesa` + password corretta → 403 `EMAIL_NON_CONFERMATA`), S06c (`sospeso`
  cittadino → 403 `ACCOUNT_SOSPESO`), S06d (negozio/operatore sospesi → 403; password
  errata → 401), S24 (nessun segreto in body/log nei casi).
- **AC coperti**: `AC-US01-01`, `AC-US01-02`, `AC-US01-03`, `AC-US01-05` (S04/S12).
- **Dipendenze**: T-01, T-02, T-03.

### T-05 — Login Google cittadino con collegamento condizionato

- **File**: `backend/src/routes/utenti.js` (`POST /google/login`), riuso
  `backend/src/lib/google.js` invariato salvo necessità di firma del plan;
  test nuovo `backend/test/utenti.google-login.test.js` (helper
  `test/helpers/google-token.js` esistente).
- **Cosa fare**: verifica `id_token` identica a US-02 (codici esistenti per token
  invalido/email non verificata/servizio KO); poi ordine §4.3 p.1–5 in transazioni:
  `google_sub` collegato ⇒ login; nessun sub + email verificata coincidente con
  solo-password attivo (`pw` impostata, `google_sub` NULL) ⇒ UPDATE `google_sub` +
  login; `in_attesa`/`sospeso` ⇒ 403 distinto senza collegamento; sub diverso ⇒ 401;
  inesistente ⇒ `403 REGISTRAZIONE_NECESSARIA` senza INSERT. Nessun endpoint Google
  su `/negozi`/`/operatori`.
- **Test prima (red)**: S07 (già registrato Google → 200), S07b (collegamento solo
  attivo+solo-password → 200 e `google_sub` persistito; seconda login usa il sub),
  S08 (token invalido/scaduto/email non verificata → 401 codici US-02), S09 (nessuna
  rotta Google negozi/operatori → 404), S09b (inesistente → 403 `REGISTRAZIONE_NECESSARIA`,
  nessuna riga creata), casi §4.3 p.3–4 (nessun collegamento, nessuna sovrascrittura),
  S24 (token mai in risposta).
- **AC coperti**: `AC-US01-04`, `AC-US01-02`, `AC-US01-03` (S08), `AC-US01-05` (S09).
- **Dipendenze**: T-02, T-04 (helper sessione e shape risposta).

### T-06 — Registrazione Google con password obbligatoria (breaking US-02) + aggiornamento test US-02

- **File**: `backend/src/routes/utenti.js` (`POST /google`); test
  `backend/test/utenti.google.test.js` (aggiornamento S16–S20 US-02 §9.1),
  nuovo `backend/test/utenti.google-registrazione-us01.test.js` se serve separare i casi US-01.
- **Cosa fare**: ordine fisso — (1) `password` assente ⇒ `400 CAMPO_OBBLIGATORIO`;
  (2) verifica identità Google (codici US-02 invariati); (3) policy con contesto
  email/nome/cognome ⇒ `400 PASSWORD_*`; (4) INSERT con hash `pw` (mai più `NULL`
  per i nuovi), duplicato ⇒ `409 ACCOUNT_GIA_ESISTENTE` senza collegamento.
- **Test prima (red)**: S07c (registrazione con password valida → `pw` hash verificabile
  con `verifyPassword`, account `attivo`; login Google successivo S07); S16 US-02 aggiornato
  (body con `password`, asserisce `pw` NOT NULL invece di `NULL`); S17 invariato;
  S18/S19 con password valida → restano `409`; S20 invariato; password assente/debole
  → `400` attesi; legacy §5.4 (riga `pw IS NULL` preesistente: login Google ammesso —
  coperto anche in T-05/T-08/T-09, qui solo non-regressione registrazione).
- **AC coperti**: `AC-US01-04`, `AC-US01-06`, `AC-US01-07` (predisposizione S07c);
  regressione US-02 `AC-US02-05` (da citare nella tabella AC↔verifica come contratto aggiornato §9.1).
- **Dipendenze**: T-02 (policy esistente `lib/password.js`), T-05 (coerenza login successivo).

### T-07 — Profilo cittadino `GET/PATCH /utenti/me` (MU-Fig.4)

- **File**: `backend/src/routes/utenti.js` (`GET /me`, `PATCH /me` protetti da T-03),
  eventuale validazione in `backend/src/lib/validazione.js` (estensione coerente);
  test nuovo `backend/test/utenti.profilo.test.js`.
- **Cosa fare**: GET restituisce solo i campi in lettura §7.6; PATCH sottoinsieme
  aggiornabile con validazioni §7.6 (telefono ≤20 caratteri ammessi, indirizzo trim
  1…255, foto riferimento §5.1, booleani stretti, `null` esplicito azzera
  telefono/indirizzo/foto, nome/cognome non annullabili) **atomiche**: qualsiasi
  errore (`email` presente anche identica ⇒ `400 EMAIL_NON_MODIFICABILE`;
  `NOME_NON_VALIDO`/`COGNOME_NON_VALIDO`; `CAMPO_NON_VALIDO`; body senza campi
  aggiornabili ⇒ `400 CAMPO_OBBLIGATORIO`) ⇒ nessuna scrittura; campi esclusi/sconosciuti
  ignorati; account non attivo ⇒ codici distinti §2.2 p.5.
- **Test prima (red)**: SP01 (GET → dati correnti incl. email e 3 preferenze, nessun
  campo escluso), SP02 (PATCH multi-campo validi → 200 rileggibile, email invariata;
  `null` azzera i tre campi annullabili), SP03 (email presente → 400 atomico anche con
  altri campi validi; ciascun errore di validazione → 400 atomico; campi sconosciuti ignorati),
  SP04 (token negoziante/operatore → 403; senza token → 401).
- **AC coperti**: provv. `AC-US01-08` (SP01), `AC-US01-09` (SP02), `AC-US01-10` (SP03),
  `AC-US01-11` + `AC-US01-02`/`AC-US01-05` (SP04).
- **Dipendenze**: T-01 (colonne), T-03 (middleware), T-04 (sessione cittadino).

### T-08 — Cambio password per i tre ruoli con nuova sessione (breaking negozio)

- **File**: `backend/src/routes/utenti.js` (`POST /me/password`), `backend/src/routes/operatori.js`
  (`POST /me/password`), `backend/src/routes/negozi.js` (`POST /me/password` da 204 a 200);
  test nuovi `backend/test/utenti.cambio-password.test.js`, `backend/test/operatori.auth.test.js`
  (estensione), estensione `backend/test/negozi.auth.test.js`.
- **Cosa fare**: verifica attuale (errata ⇒ `401 CREDENZIALI_NON_VALIDE`; legacy
  `pw IS NULL` ⇒ stesso 401, §5.4), nuova in policy ⇒ `400 PASSWORD_*`; transazione
  singola UPDATE `pw` + `token_version + 1`; risposta `200 SessioneResponse` con JWT
  al nuovo `tv` (default D5). Account non attivo con token altrimenti valido ⇒
  codici distinti §2.2 p.5.
- **Test prima (red)**: S13 (per ciascun ruolo: cambio OK → nuova password accede,
  vecchia no, risposta con nuovo token senza re-login), S14 (attuale errata → 401;
  nuova fuori policy → 400; password invariata), S15 (senza token / `tv` stantio → 401),
  S21 (tutti i JWT pre-cambio incl. quello usato → 401; solo il restituito valido),
  S25 lato negozio (token legacy senza `tv` invalido dopo il cambio),
  S07c (account Google creato in T-06: cambio locale applicabile),
  legacy `pw IS NULL` → cambio negato 401 (poi reset in T-09 la crea).
- **AC coperti**: `AC-US01-06`, `AC-US01-03` (S14), `AC-US01-05` (S15), `AC-US01-02` (S21).
- **Dipendenze**: T-01, T-02, T-03, T-04; per S07c: T-06.

### T-09 — Reset password per i tre ruoli (`202` uniforme, cooldown, primo link valido)

- **File**: `backend/src/routes/utenti.js`, `backend/src/routes/negozi.js`,
  `backend/src/routes/operatori.js` (`POST /password-reset` e `/password-reset/conferma`
  per risorsa); logica condivisa in nuovo `backend/src/lib/reset-password.js`
  (decisione di forma del plan, riusata dai tre router) + `lib/token.js`/`lib/outbox.js`
  (T-02); test nuovo `backend/test/password-reset.test.js` (parametrico per ruolo),
  helper `backend/test/helpers/` per token reset illimitatamente datati (analogo a
  `creaTokenVerifica` esistente).
- **Cosa fare**: richiesta — solo account attivo ammesso (token+outbox in transazione,
  precedenza marcata usata su tutti i precedenti non usati); sconosciuto/non attivo ⇒
  `202` senza scritture; cooldown 60 s dall'ultima `data_creazione` ⇒ stessa `202`,
  nessuna emissione **e nessun invalido del primo link**; email malformata ⇒
  `400 EMAIL_NON_VALIDA`; outbox KO ⇒ rollback `503`. Conferma — transazione unica:
  token sconosciuto/usato/sostituito/scaduto ⇒ `410 LINK_NON_VALIDO` identico;
  policy KO ⇒ `400` senza consumare; successo ⇒ `pw` (anche da NULL legacy),
  `token_version + 1`, token usato + altri pendenti invalidati, `200 {message}` senza JWT.
- **Test prima (red)**: S16 (per ruolo: `202`, riga token solo hash, outbox con link,
  scadenza 1 h), S17 (email sconosciuta e account `in_attesa`/`sospeso` → identica
  `202`, zero scritture), S18 (conferma entro validità → 200 senza token, nuova
  password accede), S19 (scaduto/usato/sostituito → stesso `410`, password invariata;
  policy KO non consuma), S20 (seconda entro 60 s → `202`, nessuna nuova riga,
  **primo link ancora confermabile**; richiesta ammessa dopo cooldown sostituisce
  e invalida il primo), S22 (JWT pre-reset → 401, nessun auto-login), legacy
  `pw IS NULL`: reset crea la password poi cambio/login locali OK (§5.4),
  S24 (hash in DB, token in chiaro mai in risposta/log).
- **AC coperti**: `AC-US01-07`, `AC-US01-03` (S17), `AC-US01-02` (S22), `AC-US01-04`/`06` (S07c lato reset).
- **Dipendenze**: T-01 (`token_reset_password`, `fk_operatore`), T-02, T-03, T-04; legacy: T-06.

### T-10 — Flutter: login cittadino, Google login, reset, cambio password

- **File mobile**: `mobile/lib/src/api/api_client.dart` (`/utenti/login`,
  `/utenti/google/login`, `password-reset`+conferma, `me/password`),
  `mobile/lib/src/features/messaggi_errore.dart` (mappa `codice` → testi),
  nuove feature `mobile/lib/src/features/accesso/` (login `MU-Fig.3`, pagina reset/
  conferma) e aggiornamento `mobile/lib/main.dart` (navigazione/home),
  `mobile/lib/src/deeplink/deep_link_handler.dart` (`qualit://reimposta-password`),
  ARB `mobile/lib/src/l10n/`; test nuovi
  `mobile/test/features/login_page_test.dart`, `mobile/test/features/reset_password_test.dart`,
  estensione `mobile/test/deeplink/deep_link_handler_test.dart`,
  `mobile/test/api/api_client_test.dart`, `mobile/test/features/flusso_completo_test.dart`.
- **Cosa fare** (spec §8.1): login email/password e pulsante Google di **login**
  (distinto da registrazione); messaggi su `codice`: `EMAIL_NON_CONFERMATA` con azione
  reinvio verifica US-02 esistente, `ACCOUNT_SOSPESO`, `REGISTRAZIONE_NECESSARIA`
  con CTA registrazione, generico 401; pagina «password dimenticata» con `202`
  uniforme in ogni caso; conferma da deep link (token nel body, mai loggato) →
  ritorno al login senza auto-login; cambio password da profilo esistente con
  sostituzione immediata del token in memoria con quello restituito (S13).
- **Test prima (red)**: widget test con fake HTTP (`mobile/test/test_support/fakes.dart`,
  `mocktail`) — login OK naviga all'area cittadino; mappatura codici §3 (S05/S06b/S06c/S09b lato client);
  reset: richiesta mostra messaggio generico anche su `202` per email sconosciuta simulata
  (S17 lato client), conferma riuscita → login (S18); cambio: token sostituito (S13);
  deep link reset parsato e token non esposto in widget test (S24 lato client).
- **AC coperti**: `AC-US01-01`…`07` lato mobile per S01/S05/S06b/S06c/S07/S09b/S13/S18 (evidenza Flutter, non sostituisce i test backend).
- **Dipendenze**: T-04, T-05, T-08 (cambio), T-09 (reset); prerequisito P-07.

### T-11 — Flutter: registrazione Google con password + profilo MU-Fig.4 completo

- **File mobile**: `mobile/lib/src/features/registrazione/` (controller/page: campo
  password locale dopo sign-in Google → `POST /utenti/google {id_token, password}`),
  `mobile/lib/src/features/google/google_sign_in_service.dart` solo se serve separare
  login/registrazione, nuova feature profilo
  `mobile/lib/src/features/profilo/` (schermata `MU-Fig.4`: GET, PATCH, toggle notifiche,
  foto da riferimento con `alt`, email sola lettura), `mobile/lib/src/api/api_client.dart`
  (`GET/PATCH /utenti/me`), `mobile/lib/src/features/messaggi_errore.dart`, ARB;
  test `mobile/test/features/registrazione_page_test.dart` +
  `mobile/test/features/google_sign_in_test.dart` (aggiornamenti),
  nuovo `mobile/test/features/profilo_page_test.dart`.
- **Cosa fare** (spec §8.1, §7.6): form registrazione Google chiede anche password
  locale in policy prima della chiamata; profilo collega tutti i campi `MU-Fig.4`
  diversi dall'email (nome, cognome, telefono, indirizzo, foto-riferimento,
  tre toggle), email in sola lettura, errori `400` mostrati per campo senza salvare
  (atomicità lato server §7.6), cambio password nella schermata profilo (già in T-10
  per il meccanismo, qui collocato nella vista profilo).
- **Test prima (red)**: registrazione Google senza password → validazione client/
  `400` mappato e nessun account (S07c lato client); con password → successo e
  login Google successivo (S07); profilo: caricamento dai dati correnti (SP01),
  salvataggio campi + toggle + `null` (SP02), email sola lettura e `400` su tentativo
  di modifica con altri campi non salvati lato server — il widget test asserisce la
  rappresentazione dell'errore, l'atomicità resta provata in T-07 (SP03),
  `flutter analyze` pulito.
- **AC coperti**: `AC-US01-04` (S07c), provv. `AC-US01-08`…`10` lato mobile (SP01–SP03),
  `AC-US01-06` (cambio nel profilo).
- **Dipendenze**: T-06 (contratto registrazione), T-07 (profilo), T-10 (base accesso); P-07.

### T-12 — Web: superficie operatore separata, login negoziante allineato, reset/cambio web

- **File frontend**: `frontend/src/view/operator/StaffLoginView.vue` (via selettore di
  ruolo e bypass dimostrativo operatore; percorso forza il ruolo), `frontend/src/router/index.js`
  (guardia operatore ruolo+token pattern D15; rotte reset), `frontend/src/api/business.js`
  (`accediOperatore`, cambio password con sostituzione token, reset richiesta/conferma),
  viste reset/cambio minime riusando `StaffLoginView`/componenti esistenti;
  `frontend/design/MOCKUP-REVIEW.md` (nota scostamento `MU-Fig.25`: form unico →
  due superfici, stesso componente visivo), screenshot `frontend/design/verifica/`.
- **Cosa fare** (spec §8.2/§8.3): `/business/login` forza `negoziante` (nessun
  selettore), `/operatori/login` forza `operatore` e chiama `POST /operatori/login`
  (rimosso login dimostrativo in `localStorage`); login negoziante invariato nel
  flusso ma risposta ora con `ruolo`; cambio password (negozio e operatore) sostituisce
  `qualit-token` con il nuovo JWT della risposta `200`; link «password dimenticata»
  sul login → vista richiesta (`202` uniforme sempre mostrato genericamente) e vista
  conferma che legge il token dal percorso/link e lo POSTa nel body → ritorno al login.
  Nessun `POST /operatori` di creazione esposto in UI.
- **Test prima / gate (red→green web)**: **nessun test runner Vue** (P-08): prima
  dell'implementazione baseline `design:check`+`build` verdi e screenshot pre-cambio
  in `verifica/`; verifica = stessi gate verdi dopo + screenshot 1280×720 e 390×844
  delle due superfici login (nessun selettore, nessun overflow) + `agent-browser a11y`
  locale (label, focus, contrasto) come da `AGENTS.md` §12. Non introdurre runner.
- **AC coperti**: `AC-US01-01`/`02`/`05` (S02/S03/S12 lato web), `AC-US01-06` (cambio
  negozio/operatore), `AC-US01-07` (reset web) — evidenza = gate+screenshot, non test automatici Vue.
- **Dipendenze**: T-04 (login), T-08 (cambio 200), T-09 (reset); P-08/P-09.

### T-13 — Aggiornamento/estensione test esistenti impattati e regressione completa

- **File**: `backend/test/utenti.google.test.js` (US-02, già in T-06 — qui chiusura),
  `backend/test/negozi.auth.test.js` (US-06: claim `tv`/`ruolo`, cambio `204→200`,
  token cittadino/operatore su rotta negoziante → 403, token pre-cambio → 401; già
  seminati in T-03/T-04/T-08), `backend/test/schema.test.js`/`seed.test.js` (T-01),
  `backend/test/app.test.js` (solo se il mount `/operatori` impatta le asserzioni 404);
  test Flutter esistenti toccati da T-10/T-11.
- **Cosa fare**: nessuna modifica di comportamento nuova; consolidare che nessun test
  US-02/US-06 esistente è stato indebolito (le uniche asserzioni cambiate sono quelle
  dei breaking ratificati §9.1/§9.2, motivate in tabella AC↔verifica); suite complete:
  `cd backend; npm test`, `npm run test:integration` (se configurata per i nuovi
  endpoint — altrimenti N/A motivato), `cd mobile; flutter test` + `flutter analyze`,
  `cd frontend; npm run design:check` + `npm run build`.
- **Test prima (red)**: già scritti nei task T-01…T-12; questo task è il gate di
  regressione: esecuzione completa da rifare da zero dopo l'ultimo task.
- **AC coperti**: intera matrice §6 (chiusura); regressione contratti US-02 `AC-US02-05`
  e US-06 pertinenti (`POST /negozi/login`, `/negozi/me/password`).
- **Dipendenze**: T-01…T-12.

### T-14 — Allineamento finale `docs/oas3.yaml` e verifica DoD di chiusura

- **File**: `docs/oas3.yaml` (solo allineamento contratto→implementazione reale:
  path §4 già presenti a v0.6.0 dalla spec, schemi `SessioneResponse`/`ProfiloCittadino`/
  `Reset*`/`Login*`, codici §4.5, breaking §9.1–9.2; nessun path rinominato/rimosso);
  tabella AC ↔ verifica nella PR (non un file di codice).
- **Cosa fare**: diff OAS↔comportamento reale verificato dai test T-03…T-09 (status,
  `codice`, claim, shape); aggiornare solo le discrepanze; compilare tabella
  AC↔verifica con evidenza riproducibile per ogni AC e scenario (file+caso di test o
  comando+esito o screenshot), RNF di misura marcati N/A con rimando a US-11…US-14,
  voci DoD di progetto voce per voce; `git diff --stat` coerente con la whitelist §2;
  backlog **non** marcato Done senza DoD completa.
- **Dipendenze**: T-13. Chiude la sessione TDD; approvazione/merge restano umani (D3).

---

## 5. Grafo delle dipendenze

```text
P-01 (FU-03 umano, parallelo) ────────────────┐ (blocca gate/PR, non T-01)
P-02…P-10 ──► T-01 ──► T-02 ──► T-03 ──► T-04 ──► T-05 ──► T-10 ──► T-11
                    │           │       │  └────► T-06 ────────────┘
                    │           │       ├──────► T-07 ────────────┘
                    │           │       └──────► T-08 ──► T-10/T-11/T-12
                    └───────────┴──────────────► T-09 ──► T-10/T-12
T-04/T-08/T-09 ────────────────────────────────► T-12
T-01…T-12 ──► T-13 (regressione) ──► T-14 (OAS finale + DoD)
```

Sequenzialità: una sola US sul branch `feature/us-01-accesso-autenticazione`;
nessun worktree (pipeline D16); commit per task con ID nel messaggio.

---

## 6. Matrice task ↔ AC (copertura completa, nessuno scoperto)

| AC | Scenari (spec §7) | Task backend | Task client/gate |
| :--- | :--- | :--- | :--- |
| `AC-US01-01` | S01, S02, S03, S04, S23, S24 | T-03, T-04, T-09 (S24) | T-10 (mobile S01), T-12 (web S02/S03) |
| `AC-US01-02` | S01–S04, S10, S21, S22, SP04 | T-03, T-04, T-08, T-09 | T-10, T-12 |
| `AC-US01-03` | S05, S06, S06b, S06c, S06d, S08, S14, S17, S24 | T-02, T-04, T-05, T-08, T-09 | T-10 (mappa codici) |
| `AC-US01-04` | S07, S07b, S07c, S08, S09, S09b | T-05, T-06 | T-10 (login), T-11 (registrazione) |
| `AC-US01-05` | S04, S10, S11, S12, S15, S23, SP04 | T-03, T-04, T-08 | T-12 (superfici separate) |
| `AC-US01-06` | S07c, S13, S14, S15, S21, S24 | T-06, T-08 | T-10/T-11 (mobile), T-12 (web) |
| `AC-US01-07` | S07c, S16, S17, S18, S19, S20, S22, S24 | T-09 (T-06 predisposizione) | T-10 (mobile), T-12 (web) |
| provv. `AC-US01-08` | SP01 | T-07 | T-11 |
| provv. `AC-US01-09` | SP02 | T-07 | T-11 |
| provv. `AC-US01-10` | SP03 | T-07 | T-11 (rappresentazione errore) |
| provv. `AC-US01-11` | SP04 (+ `AC-US01-02`/`05`) | T-03, T-07 | T-11 |

Scenario trasversale S25 (token legacy senza `tv`, §7.7; non elencato nella tabella
§7.8 della spec ma coperto da `AC-US01-01`/`02`/`05`): T-03 (accettazione/rifiuto),
T-08 (rifiuto dopo cambio negozio).

---

## 7. Note operative

- **TDD stretto**: nessun task backend/client si chiude senza il suo test rosso
  iniziale catturato (nome file+caso nel commit o nella tabella AC↔verifica).
  Per il web Vue l'equivalente ammesso è baseline+gate+screenshot (T-12), perché
  non esiste runner e introdurlo richiede decisione separata.
- **Errori**: sempre `{error, codice}` con `codice` da `lib/errori.js` (T-02);
  mai nuovi formati. Gli endpoint negozio oggi senza `codice` sono allineati in
  T-04/T-08 solo per login/cambio toccati da US-01.
- **Sicurezza**: password/token mai in risposta/log; reset e verifica solo hash
  SHA-256 in DB (S24); il token in chiaro vive solo in `email_outbox.corpo` di
  sviluppo e nel deep link verso il client.
- **Google nei test**: JWKS locali D7 (`firmaTokenGoogle`/`installaCertificatiDiTest`);
  nessun accesso di rete né progetto Google Cloud per `npm test`.
- **Cooldown/reset**: nessun `429` su endpoint US-01 (D-G); `TROPPE_RICHIESTE`
  resta solo dove già a contratto fuori US-01.
- **Profilo**: email non è un campo PATCH «ignorato»: è errore atomico dedicato
  (SP03). La foto non ha upload: solo riferimento (§5.1).
- **Seed/demo**: segnaposto `operatore@qualit.local` non reale; password demo solo
  nel commento del seed come gli altri account di prova; nessuna credenziale in repo
  oltre quelle demo già dichiarate.
- **Commit**: uno per task (più se un task si spezza per AC, stessa convenzione),
  messaggio con ID es. `feat(utenti): login cittadino con tv e codici distinti [RF1, RF2, US-01, AC-US01-01, AC-US01-03]`.
- **RNF di misura** (prestazioni, SUS, accessibilità integrale): N/A in questa US
  con rimando a US-11…US-14 in tabella DoD; qui valgono solo i gate esistenti
  (`flutter test`/`analyze`, `design:check`+`build`, screenshot).

## 8. Rischi, blocchi noti e criteri di uscita

**Blocchi / segnalazioni**

1. **FU-03 (non bloccante per questo piano, bloccante per gate/PR)** — registrazione
   formale `CH-ACC-15`…`CH-ACC-23`, numerazione definitiva dei nuovi AC profilo e
   restima 5 SP in backlog: atto umano/di gate da eseguire prima o in parallelo
   all'implementazione. Se la numerazione definitiva degli AC profilo differisce dai
   provvisori `AC-US01-08`…`11`, i task T-07/T-11 e la matrice §6 vanno aggiornati
   prima di iniziare (nessuna rinumerazione silenziosa).
2. **Incongruenza formale segnalata, non corretta da questo piano**: nell'incipit
   della spec (§0, riga successiva all'header) il testo recita ancora «Questa spec è
   una **bozza**», mentre header, §10 e §11 dichiarano `Stato: approvato` e nessuna
   domanda aperta. Per istruzione del coordinatore la spec è considerata approvata;
   si segnala al coordinatore/spec-writer per l'allineamento testuale al gate —
   non è un blocco alla pianificazione, ma va risolta prima della PR per non
   lasciare due stati contraddittori nel repo.
3. **Ambiente (P-03…P-09)**: se MariaDB/`qualit_test`, Flutter SDK o i gate frontend
   non sono verdi in baseline, fermarsi e segnalare (non improvvisare harness).
4. **Middleware sincrono attuale**: `authenticate.js` oggi non interroga il DB;
   T-03 lo rende async con lookup per ruolo — rischio di regressione sulle rotte
   `/negozi*`/`/prodotti*` presidiato dai test US-06 esistenti in T-13.
5. **Breaking**: `POST /utenti/google` senza `password` ⇒ `400` (T-06) e
   `POST /negozi/me/password` `204→200` (T-08) rompono client/test che si aspettano
   il vecchio comportamento: sono ratificati (spec §9), ma vanno cercati tutti i
   consumatori nel repo in T-13 prima di chiudere.

**Criteri di uscita del piano (implementazione)**

- Ogni task T-01…T-14 con test rosso→verde documentato e commit con ID.
- Suite verdi: backend `npm test` (+ `test:integration` o N/A motivato), `flutter test`
  + `flutter analyze`, frontend `design:check` + `build` + screenshot 1280/390.
- Tabella AC↔verifica completa per `AC-US01-01`…`07` e nuovi AC profilo (numerazione
  definitiva FU-03), S01–S25 e SP01–SP04 coperti §6, RNF di misura N/A motivati.
- `git diff --stat` coerente con la whitelist §2; `docs/oas3.yaml` allineato (T-14);
  `docs/requirements.md` modificato solo dall'atto umano FU-03, mai dai task.
- Backlog non marcato Done senza DoD completa; merge/approvazione solo umani.

## 9. Letture effettuate per questo piano

`spec.md` US-01 per intero (endpoint §4, dati §5, reset §6, scenari §7, contratti
US-02/US-06 §9, concern chiuse §10); `refinement.md` US-01 e `intent.md` di area
(nota 2026-12-17); `docs/requirements.md` (scheda `US-01`/`AC-US01-01`…`07`, `UC-03`,
traceability `RF1`/`RF2`/`RF4`, `CH-ACC-01`…`14`); `AGENTS.md` §2/§10;
`database/schema.sql`, `database/migrations/` (2026-12-10, 2026-12-13), `database/seed.sql`;
`backend/package.json`, `backend/src/app.js`, `auth/authenticate.js`, `lib/errori.js`,
`lib/token.js`, `lib/outbox.js`, `routes/utenti.js` e `routes/negozi.js` (login/cambio/google);
elenco test Jest/Supertest esistenti e helper (`helpers/token.js`, `helpers/google-token.js`);
`frontend/package.json`, `frontend/src/router/index.js`, `frontend/src/api/business.js`,
`StaffLoginView.vue`; `mobile/pubspec.yaml` ed elenco `mobile/lib`/`mobile/test`;
`docs/oas3.yaml` (v0.6.0, path US-01 già presenti — solo indice per T-14).
