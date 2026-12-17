# Review US-01 — seconda review (round correzioni) — Accesso e autenticazione utenti, negozianti e operatore

| Campo | Valore |
| :--- | :--- |
| User story | `US-01` — Accesso e autenticazione utenti, negozianti e operatore (`RF1`, `RF2`, `RF4`; `UC-03`) |
| Branch | `feature/us-01-accesso-autenticazione` @ `153d341` |
| Base di confronto | `origin/develop` @ `d9b4c9f` |
| Range esaminato | `origin/develop..HEAD` — implementazione `468f689`…`4d169b8`; prima review `f91988d`; **round correzioni `c104dac`, `1691c03`, `9f4a8bf`, `284eba8`, `411634e`, `e066e61`, `e78f4da`, `153d341`** |
| Data | 2026-12-17 |
| Autore | `reviewer` |
| Tipo | Seconda review read-only di US (AC in scope: `AC-US01-01`…`11` + regressioni `AC-US02-05` / US-06) |
| Fonti lette | `AGENTS.md` (§2, §3, §5, §7, §10, §11 D1–D17, §12); `docs/requirements.md` (scheda US-01 §5, traceability §7, §8 `CH-ACC-15`…`24`); `docs/backlog.md`; `.github/pull_request_template.md`; `docs/opencode-agents.md` (§4, §6: gate G5, check `ai-review`); `specs/accesso-autenticazione/intent.md`; `specs/accesso-autenticazione/us-01-accesso-autenticazione/{spec.md,plan.md,refinement.md}`; `docs/oas3.yaml` v0.7.0 (path US-01, `/negozi/*`, `/prodotti/*`); prima `review.md` (`f91988d`); diff dei commit di correzione e file finali: `backend/src/lib/{token,outbox,login,errori,reset-password}.js`, `backend/src/auth/authenticate.js`, `backend/src/negozi/negozio-context.js`, `backend/src/routes/{negozi,prodotti,operatori}.js`, `backend/.env.example`, `backend/test/lib/token.test.js`, `backend/test/password-reset.test.js`, test backend citati, `frontend/{vite.config.js,src/api/business.js,src/router/index.js,src/view/operator/StaffLoginView.vue,src/view/accesso/{PasswordResetView,CambioPasswordView}.vue}`, `mobile/lib/main.dart`, `mobile/lib/src/{features/accesso/reset_password_page.dart,features/accesso/reset_controller.dart,features/messaggi_errore.dart,l10n/app_*.arb}`, `mobile/test/features/*`, `frontend/design/MOCKUP-REVIEW.md`, `docs/diagrams/{README,componenti,classi}.md`, `database/schema.sql`, `database/migrations/2026-12-17-us01-accesso.sql` |
| Limite dichiarato | **Le suite non sono state rieseguite**: la sessione di review è read-only e i comandi di esecuzione (`npm test`, `npm run test:integration`, `flutter test`, `npm run design:check`, `npm run build`) sono negati dai permessi. Gli esiti delle suite (backend 226/226 + integration, mobile 74/74 + analyze pulito, web gate/build) sono **dichiarati dagli sviluppatori** e **non osservati**; la review valuta l'evidenza nei file di test e nei commit, non attribuisce esiti non osservati. L'evidenza esecutiva definitiva resta la CI sulla PR. |

---

## 1. Tracciamento finding prima review → esito in questa review

### 1.1 Bloccanti della prima review

| ID | Finding (prima review) | Esito | Evidenza |
| :--- | :--- | :--- | :--- |
| **B-3 / F-02** | Link email reset negozio/operatore relativi (`#/business/…`), non URL cliccabili | **CHIUSO** | `c104dac`: `backend/src/lib/token.js:39-52` introduce `BASE_FRONTEND_DEFAULT="http://localhost:5173"` e `baseFrontendUrl(env)` (rimozione slash finali, accettazione solo `^https?://`, altrimenti default) e `linkResetPassword(token, ruolo, env = process.env)` con `${base}/#/business/reset-password?token=…` e `${base}/#/operatori/reset-password?token=…`; deep link cittadino `qualit://reimposta-password?…` invariato (`token.js:48`). `outbox.js:35` chiama `linkResetPassword(chiaro, ruolo)` → `process.env`. Router Vue con hash history (`frontend/src/router/index.js:25`, `createWebHashHistory`) coerente col formato: il token resta dopo la `#` ed è letto da `route.query.token` (`PasswordResetView.vue:19`). TDD: `backend/test/lib/token.test.js` casi 14-15 (`:49-74`). Env documentata in `backend/.env.example:17-19`. Decisione registrata in `docs/requirements.md` `CH-ACC-24` (`e78f4da`). Default Vite 5173 verificato su `frontend/vite.config.js` (nessun `server.port`). **Residuo non bloccante**: base invalida → fallback silenzioso al default dev (vedi F-17). |
| **B-1** | DoD «I test unit e di integrazione passano in CI» non attestata | **Aperto → trattato come voce PR-stage** (vedi §3) | Nessuna run CI è consultabile da questa sessione read-only; la voce resta aperta e va chiusa dall'esito del workflow sulla PR (la CI gira anche sui push `feature/**`). |
| **B-2** | DoD «PR approvata da un altro membro» | **Aperto → voce PR-stage** (vedi §3) | Atto umano successivo a questa review locale; non verificabile e non di competenza del reviewer (`AGENTS.md` §11 D3/D16; `docs/opencode-agents.md` §6 gate G5). |

### 1.2 Minori della prima review

| ID | Finding | Esito | Evidenza |
| :--- | :--- | :--- | :--- |
| **F-06** | OAS non documenta il formato del link reset | **CHIUSO** | `1691c03` aggiunge la descrizione del formato in `docs/oas3.yaml:1329-1332` (`/negozi/password-reset`) e `:1672-1675` (`/operatori/password-reset`), con `${FRONTEND_BASE_URL}/#/…`, tipo base (http(s)) e default dev. Coerente con `CH-ACC-24` e con `token.js`. |
| **F-07** | `403 RUOLO_NON_AUTORIZZATO` non documentato su `/negozi/me` e `/prodotti*`; `404` irraggiungibile residuo | **CHIUSO** | `1691c03`: `403` con `codice: RUOLO_NON_AUTORIZZATO` ed `examples` su GET `/negozi/me` (`oas3.yaml:1171-1181`) e PUT (`:1224-1234`), rimozione del `404 Negozio associato al token non trovato` su entrambe le operazioni; `401` arricchito con `NON_AUTENTICATO` (`:1160-1170`, `:1213-1223`). `403` con `codice` ed esempio su sei operazioni `/prodotti*`. Coerente con `backend/src/auth/authenticate.js:50-51`. |
| **F-08** | Ordine di validazione su `POST /utenti/google` non documentato | **CHIUSO** | `1691c03` documenta l'ordine in `docs/oas3.yaml:439-459` (password prima; `{}` ⇒ `CAMPO_OBBLIGATORIO`; `id_token` mancante con password presente ⇒ `ID_TOKEN_OBBLIGATORIO`). Coerente con `backend/test/utenti.google.test.js:89` (caso 5). |
| **F-09** | `StaffLoginView.vue` non distingue `ACCOUNT_SOSPESO` vs `CREDENZIALI_NON_VALIDE` | **CHIUSO** | `284eba8`: `frontend/src/view/operator/StaffLoginView.vue:37-45` mappa il campo `codice` (propagato da `business.js:38-42` → `BusinessApiError.codice`) con tre messaggi distinti e fallback al testo libero. I testi non rivelano più del comportamento server: `ACCOUNT_SOSPESO`/`EMAIL_NON_CONFERMATA` solo a password corretta (`backend/src/lib/login.js:34-40`). |
| **F-10** | `PasswordResetView.vue` duplica il token con `window.location.search` (ramo morto) | **CHIUSO** | `411634e`: `PasswordResetView.vue:14-19`, solo `route.query.token` con commento motivato. |
| **F-11** | Router con fallback morto `window.location.search` | **CHIUSO** | `411634e`: `router/index.js:36-38`, `staReimpostando = … && !!to.query.token`. |
| **F-12** | Nessuna evidenza `agent-browser a11y` | **CHIUSO con limiti dichiarati** | `e066e61`: `frontend/design/MOCKUP-REVIEW.md:222-250` registra audit axe-core 4.12.1 a 1280×720 e 390×844, 0 violazioni su tutte le schermate US-01, residuo `incomplete=1` (`color-contrast` sulle due schermate cambio password), limiti espliciti (solo automatizzato, nessuno screen reader, cambio password raggiunto con token di sola presenza `D15`, forme iniziali senza backend attivo) e rimando alla misura completa US-14. |
| **F-13** | `docs/diagrams/` non aggiornata | **CHIUSO (bozza + spunta umana pendente)** | `153d341`: `docs/diagrams/componenti.md` e `classi.md` presenti come bozza dichiarata; validazione e spunta di un membro umano previste dal README (`docs/diagrams/README.md:22-24`). Contenuto coerente col codice sui punti elencati. |
| **F-14** | Messaggi di commit senza alcuni AC | **Aperto (minore, documentale)** | I commit del round citano gli AC coerenti. `e066e61` cita `[US-01]` senza AC a livello di file DoD/a11y: accettabile (non chiude un AC). **Nessuna azione richiesta**. |
| **F-15** | Mobile: nessun pulsante esplicito «Torna al login» dopo conferma reset | **CHIUSO** | `9f4a8bf`: `mobile/lib/src/features/accesso/reset_password_page.dart` mostra `l10n.resetConfermaSuccesso` + `FilledButton` con `l10n.vaiAlLogin` solo a successo, senza auto-navigazione. L10n in it/en/de. TDD: `mobile/test/features/reset_password_test.dart` casi 7 e 8. Integrazione `mobile/lib/main.dart:147-151` coerente. |

### 1.3 Osservazioni della prima review (rilevanti)

| ID | Esito | Note |
| :--- | :--- | :--- |
| O-01 (matrice §7 senza file di test) | Aperta (accettata come nelle US-02/US-06) | La tabella AC↔verifica della PR è la traccia esplicita; nessuna azione su `docs/requirements.md`. |
| O-02 (reset conferma senza filtro `attivo`) | Aperta (hardening) | `backend/src/lib/reset-password.js:169-172` aggiorna `pw`/`token_version` senza filtrare lo stato; spec §6/§7.5 non lo impone. Non bloccante; vedi F-16. |
| O-03 (`CHECK chk_utente_credenziali`) | Aperta (nessun impatto) | `database/schema.sql:54-57`; nessuno scenario lo viola. |
| O-04 (`login.js` fallback `account.id`) | Aperta (test-only) | `backend/src/lib/login.js:46`; non raggiungibile in produzione. |
| O-05 (mock `getConnection` US-06) | Invariata | Requisito implicito per mock futuri, documentato in `negozi.auth.test.js`. |
| O-06 (`app_localizations*.dart` in repo) | Invariata + nuovo getter | `vaiAlLogin` presente in tutti e tre i file generati; coerenza ARB↔Dart verificata per le due stringhe nuove. |
| O-07 (`BOOLEAN` normalizzato) | Invariata | Nessun impatto del round. |

---

## 2. Tabella AC ↔ verifica aggiornata

| AC | Evidenza riproducibile (file di test / caso / comando) | Esito |
| :--- | :--- | :--- |
| `AC-US01-01` — login con credenziali | Backend: `backend/test/utenti.login.test.js` casi 1 (S01: 200, `role=cittadino`, `tv`, `exp-iat=3600`), 7 (S04); `backend/test/operatori.auth.test.js` casi 1 (S03: `role=operatore`), 2 (nessuna creazione operatore → 404); `backend/test/negozi.auth.test.js` (JWT 1h con `claims.tv`); `backend/test/lib/sessione.test.js` casi 1-2; `backend/test/schema.test.js` casi 11-13. Mobile: `mobile/test/features/login_page_test.dart` caso 1. Web: screenshot `frontend/design/verifica/us01-business-login-*.png`, `us01-operator-login-*.png` + audit a11y `MOCKUP-REVIEW.md:222-250`. | OK |
| `AC-US01-02` — accesso alle funzionalità del ruolo | `backend/test/auth.authenticate.test.js` casi 3, 5, 8, 9; `utenti.cambio-password.test.js` casi 1, 7-8; `password-reset.test.js` S18/S22 (JWT pre-reset → 401); `utenti.profilo.test.js` caso 7. Mobile: `login_page_test.dart` caso 1. Web: `router/index.js:32-33` guardia ruolo+token (D15). | OK |
| `AC-US01-03` — credenziali errate, genericità | `utenti.login.test.js` casi 2-6 (S05/S06/S06b/S06c: `401 CREDENZIALI_NON_VALIDE` identico; `403 EMAIL_NON_CONFERMATA`/`ACCOUNT_SOSPESO` solo a password corretta — `login.js:30-40`); `operatori.auth.test.js` casi 3-4; `negozi.auth.test.js`; `utenti.google-login.test.js` caso 9; `utenti.cambio-password.test.js` caso 2; `password-reset.test.js` S17 (+ `400 EMAIL_NON_VALIDA`); `lib/errori.test.js` caso 5. Mobile: `login_page_test.dart` casi 3-5; `messaggi_errore.dart:23-25`. Web: `StaffLoginView.vue:37-45` (F-09). | OK |
| `AC-US01-04` — login Google cittadino | `utenti.google-login.test.js` casi 1-10 (S07, S07b collegamento condizionato, S09b `REGISTRAZIONE_NECESSARIA` senza INSERT, S08, S09 404 su altri ruoli); `utenti.google.test.js` casi 1, 5, 11, 12 (registrazione con password → login locale e Google 200); `seed.test.js` caso 4; `utenti.cambio-password.test.js` caso 5. Mobile: `google_sign_in_test.dart` casi 2, 3, 7; `login_page_test.dart` casi 6-8. | OK |
| `AC-US01-05` — superfici separate e negazione ruolo | `auth.authenticate.test.js` casi 1, 2, 6, 8, 9; `utenti.profilo.test.js` caso 6 (SP04); `utenti.cambio-password.test.js` caso 9; `operatori.auth.test.js` caso 2; `utenti.google-login.test.js` caso 10. Web: `router/index.js:6-24`, `StaffLoginView.vue`, screenshot login, a11y. OAS allineato sul `403 RUOLO_NON_AUTORIZZATO`. | OK |
| `AC-US01-06` — cambio password | `utenti.cambio-password.test.js` casi 1-6 (S13, S14, S15, legacy `pw NULL` → 401, S07c, sospeso → 403) e 7-9 (negozio `204→200` + nuovo token, operatore, ruolo errato); `negozi.auth.test.js`. Mobile: `profilo_page_test.dart` caso 6; `reset_password_test.dart` casi 5-6. Web: `business.js:72-82`; screenshot cambio password; OAS `200 SessioneResponse` + `403` anche `ACCOUNT_SOSPESO`. | OK |
| `AC-US01-07` — reset via link monouso inviato per email | `password-reset.test.js` S16/S18/S19/S20 sui tre ruoli, S17, S20b (primo link valido in cooldown, sostituzione dopo 60 s), legacy §5.4; `lib/token.test.js` casi 13-14-15; `schema.test.js` casi 14-15. Link ora **URL assoluti** (`token.js:39-52`), documentati in OAS e in `CH-ACC-24`. Mobile: deep link `qualit://reimposta-password?…` intatto; `reset_password_test.dart` 1-4 + 7-8 (F-15). Web: `PasswordResetView.vue`, screenshot reset. | OK |
| `AC-US01-08` — consultazione profilo | `utenti.profilo.test.js` caso 1 (dati MU-Fig.4, campi esclusi assenti, `stato` non esposto — spec §7.6); `schema.test.js` caso 11. Mobile: `profilo_page_test.dart` caso 1. | OK |
| `AC-US01-09` — modifica campi non-email | `utenti.profilo.test.js` casi 2, 4, 5; `backend/src/lib/validazione.js`. Mobile: `profilo_page_test.dart` caso 2. `foto` sempre inviata dal controller (prima review F-05 ritirato). | OK |
| `AC-US01-10` — email non modificabile, atomica | `utenti.profilo.test.js` caso 3 (`400 EMAIL_NON_MODIFICABILE`, nessuna scrittura), caso 4 (atomicità). Mobile: `profilo_page_test.dart` caso 4. | OK |
| `AC-US01-11` — profilo riservato al cittadino | `utenti.profilo.test.js` caso 6 (altri ruoli → `403 RUOLO_NON_AUTORIZZATO`, senza token → `401 NON_AUTENTICATO`), caso 7; `auth.authenticate.test.js` caso 8. | OK |
| `AC-US02-05` (regressione, `CH-ACC-19`) | `utenti.google.test.js` casi 1, 5, 10, 11, 12 (S16-S20 aggiornati); `e2e.registrazione.test.js` casi 3-4. | OK |
| US-06 login/cambio (regressione) | `negozi.auth.test.js`, `negozi.catalogo.test.js`/`negozi.profile.test.js` (mock allineati al lookup `tv`), `utenti.cambio-password.test.js` caso 7. | OK |

Scenari spec §7: S01–S25 e SP01–SP04 restano coperti; il round non ha scoperto scenari e non ne ha aggiunti fuori whitelist.

---

## 3. Checklist Definition of Done (`.github/pull_request_template.md`) e valutazione B-1/B-2

**Valutazione richiesta su B-1/B-2.** La prima review ha trattato B-1 (CI) e B-2 (approvazione umana) come bloccanti anche *della review locale*. Ritengo che questa classificazione non regga: (i) `AGENTS.md` §7 e il template collocano la CI e l'approvazione tra le voci «prima della chiusura dell'issue» / «gate di PR», non tra gli artefatti che il reviewer verifica in locale; (ii) la CI **gira anche sui push `feature/**`** e l'approvazione umana è lo stadio successivo al `/pr` (`AGENTS.md` §9–§11, `docs/opencode-agents.md` §6 gate G5); (iii) il check `ai-review` del reviewer è esso stesso un input *della* PR, non può bloccare sé medesimo. Un verdetto `MODIFICHE RICHIESTE` dovrebbe indicare un difetto **da correggere**: non c'è difetto di codice aperto, e B-1/B-2 non sono correggibili con una modifica. Pertanto **le riporto come voci DoD aperte da chiudere in sede PR** (`❌`-pendente, non bloccanti per il verdetto locale) e **non** come motivo di `MODIFICHE RICHIESTE`. Restano **bloccanti per il merge**, non per la review.

| Voce DoD | Esito | Evidenza / motivazione |
| :--- | :---: | :--- |
| Il codice è nel ramo `feature/us-NN-slug` | ✅ | Branch `feature/us-01-accesso-autenticazione`, 35 commit totali, tutti nel ramo. |
| Ogni AC ha test automatico o verifica manuale documentata | ✅ | §2: `AC-US01-01`…`11` coperti in backend (+ mobile), web con gate+screenshot+a11y come ammesso da `plan §4 T-12` e `AGENTS.md` §12 (nessun runner Vue, P-08). |
| I test unit e di integrazione passano in CI | ❌ pendente (PR-stage, **non** bloccante per la review) | Esiti dichiarati (backend 226/226 + integration 1/1; mobile 74/74 + analyze; web gate/build OK), non rieseguiti qui (limite). Da attestare dall'esito del workflow sulla PR prima del merge. |
| `spec.md` e `plan.md` presenti; differenze annotate | ✅ | `spec.md` (`Stato: approvato`), `plan.md`, `refinement.md` (`Stato: approvato`); T-01…T-14 eseguiti; `ba79e68` §7.6. |
| `docs/oas3.yaml` descrive ogni endpoint nuovo o modificato | ✅ | v0.7.0: 12 path US-01; `403 RUOLO_NON_AUTORIZZATO` + esempi su `/negozi/me` e sei `/prodotti*`, `404` irraggiungibile rimosso (`1691c03`); ordine validazione `/utenti/google` documentato; formato link reset documentato (F-06). Residuo: descrizioni `401` di `/prodotti*` non chiudono anche il caso «`token_version` non corrispondente» → F-18 (minore, non bloccante). |
| `docs/backlog.md` aggiornato con lo stato delle US completate | ✅ | `docs/backlog.md:9` US-01 `SP=5`, stato `Da fare` — conforme a «non marcata `Completata` senza merge+DoD». |
| RNF pertinenti verificati (misura → US-11…US-14) | ✅ N/A motivato | Misura (`RNF7`, `RNF8`, `RNF11`) N/A → US-11…US-14. `RNF5`/`RNF12` toccati: credenziali mai in chiaro, GPS non persistita (nessuna nuova persistenza). |
| Nessuna credenziale nel repository | ✅ | `.env.test` gitignored; `FRONTEND_BASE_URL` non segreta e con default esplicito; seed solo `operatore@qualit.local`; `GoogleRequest.password` `writeOnly`. |
| Traceability RF → US → AC → test aggiornata | ✅ (con O-01) | `docs/requirements.md` §7 aggiornata via `CH-ACC-21`; `CH-ACC-24` in §8; file di test impliciti via tabella AC della PR (O-01, accettato come US-02/US-06). |
| `DESIGN.md`/`tokens.css` + `lint DESIGN.md` (se nuovi valori/componenti) | N/A | Nessun valore/componente nuovo: `view/accesso/*` e `StaffLoginView.vue` usano solo classi/token esistenti; nessun `<style>` nei componenti. |
| `design:check` e `build` passano | ✅ dichiarato | Dichiarati OK (28 file/build OK); non rieseguiti (limite). |
| Wireframe/sei domande/approvazione in `MOCKUP-REVIEW.md`; scostamenti MU-Fig.15–25 | ✅ | Scostamento n. 7 (MU-Fig.25 form unico → due superfici, C-02); nessuna modifica visiva nel round. Approvazione umana: da confermare in PR (voce finale). |
| Verifica locale WCAG 2.1 AA | ✅ con residuo dichiarato | `MOCKUP-REVIEW.md:222-250`: 0 violazioni axe su 6 schermate × 2 larghezze; `incomplete=1` color-contrast sulle due schermate cambio password dichiarato con limiti espliciti e rimando a US-14. |
| Screenshot 1280×720 e 390×844 senza overflow | ✅ | 10 PNG `us01-*` presenti; `MOCKUP-REVIEW.md` dichiara `scrollWidth == clientWidth`; a11y ripete il check su 1280/390. |
| Nessun colore grezzo/stile inline; requirements/OAS/backlog non modificati per il solo design | ✅ | `DESIGN.md` non toccato; `requirements.md`/`oas3.yaml` modificati per contenuto (CH-ACC-24, contratti), non per design framework. |
| PR approvata da un altro membro | ❌ pendente (PR-stage) | Atto umano successivo; non bloccante per la review locale, bloccante per il merge (`AGENTS.md` §11 D3/D16). |
| Diagrammi aggiornati in `docs/diagrams/` (bozza + spunta umana) | ✅ bozza / ⏳ spunta umana | `153d341`: `componenti.md` e `classi.md` presenti come bozza dichiarata; validazione e spunta di un membro umano previste dal README e dal template. Contenuto coerente col codice. |
| Retrospettiva dello sprint | N/A | Di sprint, fuori scope della US-01. |

---

## 4. Finding residui (ordinati per gravità)

Non risultano **bloccanti di codice** aperti: B-3/F-02 è chiuso; B-1/B-2 sono voci DoD di PR-stage (non difetti da correggere). Restano i seguenti finding **minori**, nessuno bloccante per la review locale.

1. **F-16 — Reset: la conferma non verifica che l'account sia ancora `attivo` (hardening, non bloccante).**
   `backend/src/lib/reset-password.js:169-172` aggiorna `pw` e `token_version` senza filtrare per stato; finestra attivo→sospeso tra richiesta e conferma. La spec §6/§7.5 non lo impone (S18 «conferma entro validità → 200»), quindi **non** è una deviazione. Correzione consigliata (se si adotta l'irrigidimento): aggiungere `AND ${statoColonna} = 'attivo'` e mappare a `410 LINK_NON_VALIDO`, aggiornando OAS/S18. **Azione**: opzionale; nessun blocco.

2. **F-17 — `FRONTEND_BASE_URL` non valida → fallback silenzioso al default di sviluppo `http://localhost:5173`.**
   `backend/src/lib/token.js:41-44`: base malformata/non assoluta ricade silenziosamente sul default dev, senza errore né log. In produzione un valore errato invierebbe link a `localhost`. **Impatto**: basso (config), ma una base invalida in produzione è un guasto silenzioso. **Correzione richiesta (minore)**: log/`throw` esplicito, o validazione all'avvio; oppure documentare in `backend/.env.example`/OAS che il fallback è intenzionale solo in sviluppo. Non bloccante (comportamento deterministico e testato dai casi 14-15).

3. **F-18 — OAS: le descrizioni `401` di `/prodotti*` non chiudono il caso «account associato inesistente / `token_version` non corrispondente».**
   `docs/oas3.yaml:1888, 1960, 2006, 2076, 2138, 2188, 2227` (sei risposte `401`) restano con la vecchia formulazione, mentre `/negozi/me` e `/negozi/me/password` sono stati arricchiti da `1691c03`. Comportamento reale: `authenticate.js:73-74` risponde `401 NON_AUTENTICATO` anche per account inesistente/tv stantio su `/prodotti*`. **Impatto**: documentale; `F-07` è sostanzialmente chiuso (il `403` è corretto), ma resta un'incoerenza testuale tra `/negozi*` e `/prodotti*`. **Correzione richiesta (minore)**: allineare il testo dei sei `401` di `/prodotti*` e aggiungere `examples` `nonAutenticato`. Non bloccante.

4. **F-19 — OAS: esempio `400` su `POST /utenti/password-reset` non coerente con l'implementazione per email assenti/malformate.**
   `docs/oas3.yaml:330-339` documenta `CAMPO_OBBLIGATORIO` per «email assente/vuota», mentre `/negozi/password-reset` e `/operatori/password-reset` e `password-reset.test.js` S17 dichiarano `EMAIL_NON_VALIDA` in tutti i casi. **Impatto**: discrepanza di contratto interna; non cambia l'esito HTTP. **Correzione richiesta (minore)**: uniformare la descrizione di `/utenti/password-reset` a `EMAIL_NON_VALIDA` (o allineare l'implementazione). Non bloccante.

5. **F-13 (residuo) — Diagrammi in stato bozza senza spunta umana.**
   `docs/diagrams/componenti.md` e `classi.md` sono bozza dichiarata; la spunta di validazione umana resta un atto successivo (`docs/diagrams/README.md:22-24`). **Azione**: spunta umana in fase PR/sprint. Non bloccante (la DoD ammette «bozza predisposta dall'agente, spunta umana»).

6. **F-12 (residuo dichiarato) — a11y: `incomplete=1` (`color-contrast`) sulle schermate cambio password.**
   `frontend/design/MOCKUP-REVIEW.md:231-240`: nodi non valutabili da axe, dichiarati con limiti (solo audit automatico, niente screen reader, forme iniziali senza backend). **Valutazione**: è un residuo **accertato e motivato**, non una violazione; la misura completa è US-14 (`AC-US14-01/02`). Accettabile; nessuna azione oltre alla conferma in US-14.

7. **Osservazione O-08 — `404` difensivo in `backend/src/negozi/negozio-context.js:15-17`.**
   Il file **esiste** (`backend/src/negozi/negozio-context.js`); emette `404 { error: "Negozio non trovato." }` senza `codice`, non documentato in OAS né raggiungibile in condizione non-concorrente (il middleware `authenticate` già fa `401` per account inesistente/tv). Race teorica: negozio cancellato tra il lookup di `authenticate` e il `SELECT` del context. **Valutazione**: coerente con la prassi difensiva, **non bloccante**; si raccomanda (minore) di documentare il `500/404` di fallback o di mapparlo su `NON_AUTENTICATO` per uniformità. Nessuna azione obbligatoria.

---

## 5. Verifiche speciali richieste

| Verifica | Esito | Riferimento |
| :--- | :---: | :--- |
| **Scope/whitelist** (spec §1 + plan §2) | ✅ | Il round tocca solo file riconducibili ai finding della prima review; nessun file fuori whitelist. |
| **Nessuna nuova dipendenza fuori stack** | ✅ | `backend/package.json`, `frontend/package.json`, `mobile/pubspec.yaml` invariati nel round; `FRONTEND_BASE_URL` sola env. |
| **Commit coerenti con ID** | ✅ | I commit del round citano gli AC coerenti; `e066e61` cita `[US-01]` senza AC a livello di file DoD/a11y: accettabile. |
| **Decisioni chiave verificate nel codice (post-fix)** | ✅ | Link reset assoluti (`token.js:39-52`); OAS `403 RUOLO_NON_AUTORIZZATO` + `404` rimosso; messaggi login per `codice` (`StaffLoginView.vue:37-45`); mobile pulsante esplicito con TDD; a11y documentato; diagrammi bozza coerenti; `CH-ACC-24` registrata. |
| **Valutazione B-1/B-2 per il verdetto locale** | ✅ motivata | §3: voci DoD di PR-stage, non difetti da correggere; riportate `❌ pendenti` e **non** bloccanti per il verdetto locale. |

---

## 6. Conclusione e verdetto

Tutti i finding **di codice** della prima review risultano chiusi con evidenza verificabile:

- **B-3 / F-02** → link reset web ora URL assoluti da `FRONTEND_BASE_URL` (`c104dac`), con TDD casi 14-15, env documentata, decisione `CH-ACC-24`, OAS aggiornato; deep link mobile intatto.
- **F-06/F-07/F-08** → OAS `1691c03`.
- **F-09** → `284eba8`; **F-10/F-11** → `411634e`; **F-12** → `e066e61`; **F-15** → `9f4a8bf`; **F-13** → `153d341` (bozza + spunta umana).

Restano solo finding **minori non bloccanti** (F-16, F-17, F-18, F-19, F-13 spunta, F-12 residuo, O-08) e due **voci DoD di PR-stage** (B-1 CI, B-2 approvazione) che si chiudono sulla PR, non con modifiche. Nessun AC scoperto, nessuna spec/piano mancante. Limite dichiarato: le suite non sono state rieseguite (sessione read-only) — gli esiti sono dichiarati e l'evidenza esecutiva definitiva è la CI della PR.

**Condizioni da soddisfare in sede PR prima del merge (non della review):** (a) workflow CI verde (backend+integration, mobile, frontend); (b) approvazione di un altro membro; (c) spunta umana sui diagrammi bozza. I finding minori F-16…F-19 possono essere chiusi in un round successivo o registrati come osservazioni.

VERDETTO: APPROVATO
