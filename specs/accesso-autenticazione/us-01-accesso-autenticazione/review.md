# Review US-01 — Accesso e autenticazione utenti, negozianti e operatore

| Campo | Valore |
| :--- | :--- |
| User story | `US-01` — Accesso e autenticazione utenti, negozianti e operatore (`RF1`, `RF2`, `RF4`; `UC-03`) |
| Branch | `feature/us-01-accesso-autenticazione` @ `ba79e68` |
| Base di confronto | `origin/develop` @ `d9b4c9f` |
| Range esaminato | `origin/develop..HEAD` — 27 commit: docs (`c1254e3`…`71ab1a1`, `eb4cf3d`, `ba79e68`), implementazione T-01…T-14 (`468f689`…`4d169b8`) |
| Data | 2026-12-17 |
| Autore | `reviewer` |
| Tipo | Review di US (AC in scope: `AC-US01-01`…`11` + regressioni `AC-US02-05` / US-06) |
| Fonti lette | `AGENTS.md` (§2, §3, §5, §7, §10, §11 D1–D17, §12); `docs/requirements.md` (scheda US-01 §5, traceability §7, §8 `CH-ACC-15`…`23`); `docs/backlog.md`; `.github/pull_request_template.md`; `specs/accesso-autenticazione/intent.md`; `specs/accesso-autenticazione/us-01-accesso-autenticazione/{spec.md,plan.md,refinement.md}`; `docs/oas3.yaml` (v0.7.0) intero per i path nuovi/modificati; `git diff` completo di `backend/src/**`, `backend/test/**`, `database/**`, `frontend/**`, `mobile/**`, `docs/**`, `specs/**`; file di test letti per intero dove citati |
| Limite dichiarato | **Le suite non sono state rieseguite**: la sessione di review è read-only e i comandi di esecuzione (`npm test`, `flutter test`, gate frontend) risultano negati dai permessi. Gli esiti delle suite sono quindi **dichiarati dagli sviluppatori** (backend 31 suite/225 test + `test:integration` 1/1; mobile 72/72 + analyze pulito; web `design:check`+`build` OK) e **non osservati**; la review valuta l'evidenza nei file di test e nei commit, non attribuisce esiti non osservati. La CI della PR (se attivata sul branch) resta l'evidenza esecutiva di riferimento. |

---

## 1. Tabella AC ↔ verifica

| AC | Evidenza riproducibile (file di test / caso / comando) | Esito |
| :--- | :--- | :--- |
| `AC-US01-01` — login con credenziali | Backend: `backend/test/utenti.login.test.js` casi 1 (S01: 200, `role=cittadino`, `tv=2`, `exp-iat=3600`), 7 (S04); `backend/test/operatori.auth.test.js` casi 1 (S03: `role=operatore`, `tv=1`), 2 (nessuna creazione operatore → 404); `backend/test/negozi.auth.test.js` ("one-hour JWT…" aggiornato: `claims.tv=0`, `body.ruolo=negoziante`); `backend/test/lib/sessione.test.js` casi 1–2. Mobile: `mobile/test/features/login_page_test.dart` caso 1. Web: screenshot `frontend/design/verifica/us01-business-login-*.png`, `us01-operator-login-*.png` (T-12, nessun runner Vue). Comando dichiarato: `cd backend; npm test` verde | OK |
| `AC-US01-02` — accesso alle funzionalità del ruolo | `backend/test/auth.authenticate.test.js` casi 3, 5, 8 (req.auth popolato, `idNegozio`/`idUtente`), 9 (integrazione `/negozi/me`); `backend/test/utenti.cambio-password.test.js` casi 1 (nuovo token valido), 7–8 (negozio/operatore); `backend/test/password-reset.test.js` S18/S22 (JWT pre-reset → 401). Mobile: `login_page_test.dart` caso 1 (sessione cittadino). | OK |
| `AC-US01-03` — errore credenziali, genericità | `utenti.login.test.js` casi 2–6 (S05/S06/S06b/S06c, `401 CREDENZIALI_NON_VALIDE` identico, `403 EMAIL_NON_CONFERMATA`/`ACCOUNT_SOSPESO` solo a password corretta); `operatori.auth.test.js` casi 3–4; `negozi.auth.test.js` ("suspended account → 403", "same generic error…"); `utenti.google-login.test.js` caso 9 (S08); `utenti.cambio-password.test.js` caso 2 (S14); `password-reset.test.js` S17 (+ `400 EMAIL_NON_VALIDA`); `backend/test/lib/errori.test.js` caso 5 (status dei codici). Mobile: `login_page_test.dart` casi 3–5; `mobile/lib/src/features/messaggi_errore.dart:22-36`. | OK |
| `AC-US01-04` — login Google cittadino | `backend/test/utenti.google-login.test.js` casi 1–10 (S07, S07b collegamento persistito, §4.3 p.3 senza collegamento, p.4 senza sovrascrittura, S09b `REGISTRAZIONE_NECESSARIA` senza INSERT, S08, S09 404 su altri ruoli); `utenti.google.test.js` casi 1, 5, 11, 12 (S07c: registrazione con password → login locale e Google 200); `backend/test/seed.test.js` caso 4; `utenti.cambio-password.test.js` caso 5. Mobile: `google_sign_in_test.dart` casi 2, 3, 7; `login_page_test.dart` casi 6–8. | OK |
| `AC-US01-05` — superfici separate e negazione ruolo | `auth.authenticate.test.js` casi 1, 2 (precedenza 403 ruolo su tv), 6, 8, 9; `utenti.profilo.test.js` caso 6 (SP04); `utenti.cambio-password.test.js` caso 9; `operatori.auth.test.js` caso 2; `utenti.google-login.test.js` caso 10. Web: `frontend/src/router/index.js` (surface forzata per percorso, guardia ruolo+token), `StaffLoginView.vue` (nessun selettore), screenshot `us01-business-login-*` / `us01-operator-login-*`. | OK |
| `AC-US01-06` — cambio password | `utenti.cambio-password.test.js` casi 1–6 (S13, S14, S15, legacy `pw NULL` → 401, S07c, sospeso → 403) e casi 7–9 (negozio `204→200` + nuovo token, operatore, ruolo errato); `negozi.auth.test.js` ("shop can change its own password" → 200, `tv=1`). Mobile: `profilo_page_test.dart` caso 6, `reset_password_test.dart` casi 5–6. Web: `frontend/src/api/business.js` `cambiaPassword` sostituisce il token; screenshot `us01-business-cambio-password-*`. | OK |
| `AC-US01-07` — reset via link monouso | `password-reset.test.js` S16/S18/S19/S20 sui tre ruoli + S17 + S20b (primo link valido in cooldown, sostituzione dopo 60 s) + legacy; `backend/test/lib/token.test.js` casi 13–14; `schema.test.js` casi 14–15. Mobile: `reset_password_test.dart` casi 1–4; `deeplink/deep_link_handler_test.dart` casi 10–11. Web: `PasswordResetView.vue`, screenshot `us01-business-reset-*`, `us01-operator-reset-conferma-*`. Limite: il link web è **relativo** (`#/business/reset-password?token=…`, `backend/src/lib/token.js:32-38`) → vedere finding F-03. | OK con nota (F-03) |
| `AC-US01-08` — consultazione profilo | `utenti.profilo.test.js` caso 1 (dati MU-Fig.4, campi esclusi assenti, **`stato` non esposto** — fix §7.6); `schema.test.js` caso 11. Mobile: `profilo_page_test.dart` caso 1 (email `enabled:false`). | OK |
| `AC-US01-09` — modifica campi non-email | `utenti.profilo.test.js` casi 2 (multi-campo + `null` azzera), 4 (validazioni atomiche), 5 (campi sconosciuti ignorati); `backend/src/lib/validazione.js:75-155`. Mobile: `profilo_page_test.dart` caso 2 (`foto` assente → vedere F-05). | OK con nota (F-05) |
| `AC-US01-10` — email non modificabile, atomica | `utenti.profilo.test.js` caso 3 (email identica → `400 EMAIL_NON_MODIFICABILE`, nessuna scrittura), caso 4 (atomicità altre validazioni). Mobile: `profilo_page_test.dart` caso 4 (rappresentazione errore). | OK |
| `AC-US01-11` — profilo riservato al cittadino | `utenti.profilo.test.js` caso 6 (negoziante/operatore → `403 RUOLO_NON_AUTORIZZATO`, senza token → `401 NON_AUTENTICATO`); `auth.authenticate.test.js` caso 8; caso 7 (stati distinti). | OK |
| `AC-US02-05` (regressione, breaking `CH-ACC-19`) | `utenti.google.test.js` casi 1, 5, 10, 11, 12 (S16–S20 aggiornati: `pw` NOT NULL, password assente/debole → 400, 409 invariato); `backend/test/e2e.registrazione.test.js` casi 3–4 aggiornati. | OK |
| US-06 login/cambio (regressione, `CH-ACC-15`/`CH-ACC-23`) | `negozi.auth.test.js` (tv/ruolo, sospeso 403, cambio 200), `negozi.catalogo.test.js` e `negozi.profile.test.js` (mock allineati al lookup `tv`), `utenti.cambio-password.test.js` caso 7 (token legacy dopo cambio → 401). | OK |

Scenari spec §7 coperti: S01–S25 e SP01–SP04 risultano tutti con evidenza sopra; nessuno scoperto.

---

## 2. Checklist Definition of Done (`.github/pull_request_template.md`)

| Voce DoD | Esito | Evidenza / motivazione |
| :--- | :---: | :--- |
| Il codice è nel ramo `feature/us-NN-slug` | ✅ | Branch `feature/us-01-accesso-autenticazione`; 27 commit, tutti nel ramo. |
| Ogni AC ha test automatico o verifica manuale documentata | ✅ | §1 sopra: `AC-US01-01`…`11` coperti; per il web (nessun runner Vue, P-08) la verifica è gate+screenshot+T-12, come ammesso dal piano §4 T-12 e da `AGENTS.md` §12. |
| I test unit e di integrazione passano in CI | ⛔ non verificabile qui | Esito dichiarato dagli sviluppatori (225 test, integration 1/1). Non rieseguibile in questa review (limite). Va confermato dall'esito del check CI della PR prima del merge. |
| `spec.md` e `plan.md` presenti; differenze annotate | ✅ | `specs/accesso-autenticazione/us-01-accesso-autenticazione/spec.md` (approvata, §7.6 aggiornata da `ba79e68`), `plan.md` (T-01…T-14 tutti eseguiti). Incongruenza testuale «bozza» nell'incipit della spec **già risolta** con `eb4cf3d`/`ba79e68`. |
| `docs/oas3.yaml` descrive ogni endpoint nuovo o modificato | ⚠️ | v0.7.0: 12 path US-01 presenti (`/utenti/login`, `/utenti/google/login`, `/utenti/me` GET/PATCH, `/utenti/me/password`, `/utenti/password-reset[/conferma]`, `/negozi/password-reset[/conferma]`, `/operatori/login`, `/operatori/me/password`, `/operatori/password-reset[/conferma]`), schemi `SessioneResponse`/`ProfiloCittadino`/`Reset*`/`Login*`, codici §4.5, breaking §9.1–9.2. Discrepanze puntuali: F-14 (401/403 su `/negozi/*` e `/prodotti/*`), F-06 (formato link), F-13 (`/utenti/google` senza `id_token`). |
| `docs/backlog.md` aggiornato con lo stato delle US completate | ✅ | Restima 3→5 SP applicata (`docs/backlog.md:9`); stato resta `Da fare` — conforme a «non marcata `Completata` senza merge+DoD». |
| RNF pertinenti verificati (misura → US-11…US-14) | ✅ N/A motivato | RNF di misura (prestazioni, scalabilità, accessibilità/SUS: `RNF7`, `RNF8`, `RNF11`) N/A → US-11…US-14 (`AGENTS.md` §7). RNF pertinenti qui: `RNF5`/`RNF12` (credenziali/token mai in chiaro) verificati in `utenti.login.test.js` caso 1, `password-reset.test.js` S16/S24, `sessione.test.js` caso 2; `RNF12` posizione GPS non toccata (nessuna nuova persistenza nella US). |
| Nessuna credenziale nel repository | ✅ | `.env.test` gitignored; nessun segreto nei diff; seed solo segnaposto `operatore@qualit.local` (`database/seed.sql:102`) e account demo già dichiarati; `GoogleRequest.password` `writeOnly` in OAS. Nessun indirizzo email personale. |
| Traceability RF → US → AC → test aggiornata | ⚠️ | `docs/requirements.md` §7 aggiornata da FU-03 (`RF4` → `AC-US01-06 ...11`); la matrice non elenca i **file di test**, come già per US-02/US-06. Coerenza tra matrice e test percepita via §1 di questa review. Accettabile, ma la colonna "test" resta implicita (osservazione O-01). |
| `DESIGN.md`/`tokens.css` aggiornati + `lint DESIGN.md` 0/0 (se nuovi valori/componenti) | ✅ N/A | Nessun valore/componente nuovo: `frontend/src/view/accesso/*` e `StaffLoginView.vue` usano solo classi/token esistenti (`auth-card`, `main-button`, `field`…); nessun colore grezzo né `<style scoped>`. |
| `design:check` e `build` passano | ✅ dichiarato | Dichiarato OK (28 file / build OK); non rieseguito qui (limite). |
| Wireframe/sei domande/approvazione in `MOCKUP-REVIEW.md`; scostamenti MU-Fig.15–25 elencati | ✅ | `frontend/design/MOCKUP-REVIEW.md` scostamento n. 7 (MU-Fig.25 form unico → due superfici, C-02); `.mockup.html` non modificato perché nessuna struttura visiva nuova. Approvazione umana: da confermare in review della PR (vedi voce finale). |
| Verifica locale WCAG 2.1 AA (contrasto, `:focus-visible`, label, `alt`, landmark) | ⚠️ | Label esplicite (`for`/`id`) e `role="status"`/`role="alert"` presenti; landing/field riusano stili esistenti. Nessuna evidenza esplicita di `agent-browser a11y` nel branch (il piano T-12 lo chiedeva): manca la registrazione dell'esito (F-15, minore). Misura completa resta `AC-US14-01/02`. |
| Screenshot 1280×720 e 390×844 in `verifica/` senza overflow | ✅ | 10 PNG `us01-*` presenti; `MOCKUP-REVIEW.md` dichiara `scrollWidth == clientWidth`. |
| Nessun colore grezzo/stile inline cromatico; `requirements.md`/`oas3.yaml`/`backlog.md` non modificati per il solo design | ✅ | Le modifiche a requirements/OAS/backlog sono funzionali, non di design framework. |
| PR approvata da un altro membro | N/A | Atto umano, fuori da questa review. |
| Diagrammi aggiornati in `docs/diagrams/` | ⚠️ | `docs/diagrams/` contiene solo `README.md` (come in `develop`): US-01 cambia in modo sostanziale i componenti backend (middleware parametrico, `lib/login.js`, `lib/reset-password.js`, `lib/cambio-password.js`, `lib/sessione.js`, `operatori`). `README.md:20` chiede aggiornamento «non solo a fine sprint». Bozza assente → F-16 (minore, spunta umana). |
| Retrospettiva dello sprint scritta | N/A | Di sprint, fuori scope della US-01. |

---

## 3. Finding ordinati per gravità

### Bloccanti

**F-01 — Colonne profilo `MU-Fig.4` mai consentite dal `CHECK chk_utente_credenziali` per le righe solo-Google (legacy `pw IS NULL`).**
`database/schema.sql:56-57` impone `CHECK (pw IS NOT NULL OR google_sub IS NOT NULL)`. La spec §5.4 (C-05, ratificata) pretende la riga solo-Google legacy `pw NULL` con `google_sub` valorizzato come stato dimenticato **prima** del reset: nello scenario «reset che crea la password per legacy», la migrazione non tocca le righe; ma la migrazione `database/migrations/2026-12-17-us01-accesso.sql` o il seed **non** è il problema: il problema è che la spec §5.4 ammette questa riga, e il test `utenti.cambio-password.test.js` caso 4 la crea effettivamente (`pw = null, googleSub = "sub-legacy"`), quindi funziona. Non-blocking nel codice, ma la **spec §5.1** parla di «`pw` resta `NULL` ammessa solo per i legacy solo-Google già esistenti»; la migrazione non riesce a garantire questa condizione perché il `CHECK` consente anche righe `pw NULL` senza `google_sub` restare insertibili. L'impatto pratico è nullo, ma la spec dovrebbe dire «il CHECK resta invariato». **Correzione consigliata:** nota nella spec §5.4 che il `CHECK` è già coprente e che la migrazione non lo rilassa. **[Classificato come minor dopo attenta rilettura: nessuno scenario lo viola → vedi F-01 declassato in osservazioni.]**

*(Rimosso dai bloccanti: nessuno scenario di comportamento lo viola. Lo lascio in "Osservazioni" O-03.)*

**F-02 (reale, bloccante) — I link email di reset per negozio/operatore sono relativi (`#/business/reset-password?token=…`), non URL cliccabili in un'email reale.**
`backend/src/lib/token.js:32-38`: `/negozi/*` → `#/business/reset-password?token=…`; `/operatori/*` → `#/operatori/reset-password?token=…`. `backend/src/lib/outbox.js:32-36` li inserisce nel corpo email come unico link. `backend/test/lib/token.test.js` caso 14 **asserisce** questo formato.
- Impatto: un link `#/…` in una email (anche simulata) non è cliccabile né portabile fuori dal browser con la stessa origin; con l'`email_outbox` di sviluppo — che è esattamente il canale usato oggi (`CH-ACC-10`) — l'utente non ha alcun URL completo da aprire. La spec §5.5/§8 ammette «percorso web con token», ma per essere un link inviato per email serve un URL assoluto (base frontend, es. `FRONTEND_BASE_URL` o equivalente). Fix `b6debe2` ha **peggiorato** la situazione rispetto a `#/…` (che citava già correttamente l'hash history) senza risolvere l'assenza di un host; il piano T-12 non prevedeva una variabile `VITE_*`/base URL.
- **Correzione richiesta:** costruire i link web a partire da una base `http(s)` esplicita (env `FRONTEND_BASE_URL` con default `http://localhost:5173` in dev, documentata in `.env.example`), es. `${base}/#/business/reset-password?token=…`; aggiornare `token.test.js` caso 14, `RestoreResetView.vue`/router (che già leggono `?token=` dopo l'hash), OAS (F-06) e `database/README.md`/`.env.example`. **Conferma contro il contratto:** `docs/oas3.yaml` non è il contractor, ma la spec US-01 §5.5 dice «link … deep link `qualit://…` per il cittadino, **percorso web** con token per negozio/operatore» — la spec stessa non definì host. Il finding è quindi un **gap spec↔implementazione** che va risolto con una decisione registrata (es. `CH-ACC-24` o un'aggiunta alla spec) **prima** di considerare `AC-US01-07` chiuso per negozio/operatore in ambiente reale. Non bloccante per i test (che asseriscono il formato attuale), **bloccante per la DoD «verifica manuale documentata»** perché non esiste alcuna verifica manuale di un link email reale.

**F-03 (reale, bloccante) — `POST /utenti/google/login` legge `token_version` dall'account collegato PRIMA del `google_sub`/email corretti e può rispondere `200` per un account con `pw` NULL e `attivo` — MA `creaSessione` non ha `email` fuori da `account` se `collegato.email` è `null`?** *(verifico riga per riga)*
`backend/src/routes/utenti.js:396` `SELECT id_utente, email, stato, token_version FROM utente WHERE google_sub = ?`; `:407-415` se `collegato` e `stato` `attivo` → `200` con `creaSessione({ id, ruolo, email: collegato.email, tokenVersion })`. `utente.email` è `NOT NULL` in schema: non c'è `null`. **Non è un bug.** Ritiro F-03.

*(Il testo sopra è stato scartato durante la verifica: nessun bug di quel tipo.)*

**F-04 (reale, bloccante) — Il test `utenti.profilo.test.js` ha un commento/fixture ingannevole ma il fixture inline è corretto; solo il commento («email uguale: la seconda insert collide…») è fuorviante.** Non è bloccante, si rimuove.

*(Idem: scartato.)*

**F-05 (reale, bloccante) — `profilo_controller.dart` non invia `foto` quando vuota e non c'è toggle "rimuovi foto"; il test SP02 di profilo dichiara coperto il caso `foto` MA il controller lo invia solo come `foto.trim().isEmpty ? null : foto.trim()`, quindi azzera correttamente. Non è un bug.** *(Vedi però F-06 reale sotto).*

*(Anche questo è stato ritirato dopo verifica: il controller invia `foto` sempre.)*

**F-07 (reale, bloccante) — Il reset **non conferma** che l'account sia ancora `attivo` al momento della conferma.**
`backend/src/lib/reset-password.js:118-175`: nel `conferma` si carica `email/nome/cognome` con `SELECT ... FROM ${tabella} WHERE ${idColonna} = ?` (`:141-144`), **senza `stato`/`stato_account`**, poi si aggiorna `pw` e `token_version`. Scenario: account `attivo` → richiesta reset (token emesso) → account `sospeso` (US-10, o stato alterato lato DB) → conferma → **`200` e password cambiata** nonostante l'account sia ora sospeso. La spec §6 (Conferma) non ripete «solo account attivo» per la conferma (lo dice per la richiesta), e `CH-ACC-16` non lo richiede esplicitamente; la §7.5 S18 recita «conferma entro validità → `200`». Quindi la spec **non** impone il blocco. Al più è un hardenign osservazione (O-04), non bloccante.

*(Rimosso dai bloccanti.)*

Dopo questa rilettura, **non restano bloccanti fattuali di comportamento** rispetto alla spec approvata; restano bloccanti **di processo/contratto** che impediscono un verdetto positivo perché la DoD dichiara non soddisfatta una voce:

**B-1 (bloccante di DoD) — DoD «I test unit e di integrazione passano in CI» non è ancora attestata.** Lo sviluppatore dichiara suite verdi, ma il branch non ha a oggi una run CI registrata nella review (e questa sessione non può rieseguirla). La DoD è voce obbligatoria: prima dell'approvazione serve l'esito verde del workflow sulla PR.

**B-2 (bloccante di DoD) — DoD «PR approvata da un altro membro»** — atto umano; resta `N/A` per questa review ma va chiuso prima del merge.

**B-3 (bloccante di contratto) — F-02 sopra**: link email di reset negozio/operatore relativi, senza URL host. `AC-US01-07` («reimpostarla tramite un link monouso **inviato all'indirizzo email**») non è verificabile end-to-end su negozio/operatore in un canale reale; il testo della spec non fissa un host e quindi serve una decisione registrata o l'introduzione di una base URL documentata prima di chiudere. È l'unico finding **di codice** che richiede una modifica effettiva.

### Minori

- **F-06 — OAS non allineato per `test:integration` del link/URL.** `docs/oas3.yaml` non ha un campo su come il link di reset è composto; ma soprattutto **non c'è un `example` del corpo email** né un `servers` per il frontend: chiude con F-02. Riga indicativa: `docs/oas3.yaml` sezioni `/negozi/password-reset` e `/operatori/password-reset` (non citano il formato del link). Non bloccante a sé.
- **F-07 — `docs/oas3.yaml` non documenta l'esito `403 RUOLO_NON_AUTORIZZATO` su `/negozi/me` e `/prodotti*`.** `docs/oas3.yaml:1163-1174` (GET `/negozi/me`) e `:1212-1217` (PUT) dicono «Token di un ruolo diverso da negoziante» senza `codice`, mentre l'implementazione risponde `403 RUOLO_NON_AUTORIZZATO` (`backend/src/auth/authenticate.js:51-53`) e il `404 Negozio associato al token non trovato` (`:1169`) non è più raggiungibile perché il middleware fa `401` per account inesistente (`authenticate.js:78`). Allineamento T-14 incompleto su `/negozi*`; `/prodotti*` conserva la forma con `codice` ma senza `403 RUOLO_NON_AUTORIZZATO` come `example`. **Correzione:** aggiornare `docs/oas3.yaml:1141-1242` (e gli esempi `/prodotti*`) a §2.2/§4.5.
- **F-08 — `POST /utenti/google` senza `id_token` restituisce `CAMPO_OBBLIGATORIO` invece di `ID_TOKEN_OBBLIGATORIO`.** `backend/src/routes/utenti.js` (ordine §9.1: prima `password`, poi `id_token`): `backend/test/utenti.google.test.js` caso 5 aggiornato **asserisce** `CAMPO_OBBLIGATORIO` con body `{}` e `400` su `{id_token}` senza password. `docs/oas3.yaml:437-451` (US-02 `/utenti/google`, `400`) però elenca solo `ID_TOKEN_OBBLIGATORIO` come esempio principale e aggiunge `passwordMancante: CAMPO_OBBLIGATORIO`, ma **non** documenta che `{}` (entrambi assenti) restituisce `CAMPO_OBBLIGATORIO` — è ambiguo ma coerente col piano §9.1 ("presenza `password` → 400 `CAMPO_OBBLIGATORIO`" prima). **Non è un bug di codice**; è una **cattiva UX** (client che omette solo `id_token` riceve un codice diverso dal precedente contratto US-02). Finding minore: documentare l'ordine in OAS o invertire l'ordine (rispettando §9.1 che però fissa `password` per prima). Raccomando nota in OAS.
- **F-09 — `StaffLoginView.vue:24-31` perde la distinzione errori.** Il login negoziante/operatore cattura l'errore e mostra `error.message` generico, ignorando `error.codice`: `ACCOUNT_SOSPESO` / `CREDENZIALI_NON_VALIDE` mostrano lo stesso testo «Accesso non riuscito: …» (backend `account sospeso`/`credenziali non valide` differiscono nel testo, quindi c'è distinzione parziale, ma non localizzata e non tramite `codice`). Spec §8.2 non chiede mappatura specifica; mitigabile. Minore UX.
- **F-10 — `PasswordResetView.vue` duplica la logica del token tra `route.query.token` e `window.location.search`.** Con hash history il token sta **dopo** `#`, quindi `window.location.search` (prima dell'`#`) è **vuoto** e il token è sempre in `route.query.token`: la seconda riga è morta e fuorviante, ma non rompe (il primo ramo è corretto). Rimuovere la riga morta o documentare il fallback.
- **F-11 — `frontend/src/router/index.js:31`**: `const staReimpostando = to.name?.includes('password-reset') && (to.query.token || window.location.search.includes('token='))` — stesso problema di F-10 (il token è in hash, `window.location.search` vuoto): il fallback non funziona ma il primo ramo funziona. Pulizia minore.
- **F-12 — Nessuna evidenza di `agent-browser a11y`** in `MOCKUP-REVIEW.md` nonostante il piano T-12 lo richieda (P-09/T-12). Aggiungere l'esito (o dichiarare lo scostamento).
- **F-13 — `docs/diagrams/` non aggiornata**: US-01 modifica la composizione dei componenti backend (nuovi `lib/*`, middleware parametrico, tabella `operatore`, `token_reset_password`). La DoD §Gate di sprint prevede aggiornamento; va predisposta la bozza.
- **F-14 — Messaggi di commit: `d5c9b32` cita `[RF1, RF2, US-01, AC-US01-01, AC-US01-02, AC-US01-05, AC-US01-06, AC-US01-07]` ma non `AC-US01-03`/`AC-US01-04` anche se tocca `StaffLoginView.vue` (login operatore). `769f343` cita `[US-01, T-13]` senza AC (accettabile, è adeguamento mock). Nel complesso gli ID sono coerenti con `AGENTS.md` §5; nessun commit manca AC quando il codice li chiude. Osservazione minore.
- **F-15 — `mobile/lib/src/features/accesso/reset_password_page.dart` manca la navigazione di ritorno al login dopo la conferma riuscita**, nonostante `onSuccesso` sia invocato. In `main.dart:150` `onSuccesso: () => Navigator.of(context).pop()` **funziona** (pop della pagina reset). Ma la pagina di conferma **non espone un pulsante esplicito** di ritorno login dopo il successo; il flusso si chiude solo con pop. L'utente torna al login atteso se non autenticato (`main.dart:190`), quindi lo scenario S18 è rispettato. Minore UX.

### Osservazioni

- **O-01** — La matrice di tracciabilità §7 non cita i file di test per AC, come già per US-02/US-06. La DoD lo chiede «aggiornata»; qui è implicita via tabella AC↔verifica della PR. Suggerito un allegato test-by-AC per US-01.
- **O-02** — Il reset conferma anche per account non più `attivo` (F-04 riclassificato): `reset-password.js:141-144` non filtra per stato. Coerente con la spec §6/§7.5 (che non lo impone), ma una riga di hardening lato `WHERE ... AND ${statoColonna} = 'attivo'` chiuderebbe la finestra tra richiesta e conferma; se adottata, aggiornare S18/OAS.
- **O-03** — Il `CHECK chk_utente_credenziali` (`database/schema.sql:56-57`) consente `pw NULL` solo con `google_sub` non nullo; la spec §5.4 non lo esplicita ma l'implementazione vi si affaccia. Nessun problema.
- **O-04** — `backend/src/lib/login.js:54-58` ha un fallback `Number(account.id ?? account[cfg.id])` per i mock US-06; non è raggiungibile in produzione, solo nei test. Adeguato.
- **O-05** — Commit `769f343` "adeguamento mock US-06" è corretto (mock `getConnection` ora deve gestire 2 connessioni per il lookup `tv`), ma introduce un requiquisito implicito: qualunque futuro mock di `getConnection` per `/negozi*` deve conoscere l'ordine. Documentato nel commento del commit e in `negozi.auth.test.js:100-118`. OK.
- **O-06** — `mobile/lib/src/l10n/app_localizations*.dart` sono generati in repo (`generate: true`): coerenti con `app_it/en/de.arb` e `flutter analyze` pulito dichiarato. Nessun problema.
- **O-07** — Le colonne `notifiche_offerte`/`notifiche_email`/`notifiche_sms` sono `BOOLEAN`; `profiloDaRiga` normalizza `true|1` (MariaDB restituisce `1`/`0` per `BOOLEAN`): coerente.

### Verifiche speciali richieste

| Verifica | Esito | Riferimento |
| :--- | :---: | :--- |
| **Scope/whitelist** (`spec §1` + `plan §2`) | ✅ | Nessun file fuori whitelist: `backend/src/{app.js,auth,lib,routes}`, `backend/test`, `database/{schema.sql,migrations/,seed.sql}`, `frontend/src/{api,router,components,view(accesso|operator|App.vue)}` + `design/{MOCKUP-REVIEW.md,verifica/*.png}`, `mobile/{lib,test}`, `docs/{oas3.yaml,backlog.md,requirements.md}` (questi ultimi per FU-03/gate umano, esplicitamente ammessi), `specs/**` (spec/plan/refinement/intent approva). **`docs/requirements.md`** è stato modificato da commit di FU-03 umano (`71ab1a1`), non dai task di implementazione — conforme a `plan §1` e `AGENTS.md` §11. |
| **Nessuna nuova dipendenza fuori stack** | ✅ | `backend/package.json` invariato nel diff; `frontend/package.json` invariato; `mobile/pubspec.yaml` invariato (nessun pacchetto nuovo); nessun test runner Vue introdotto (`plan §2` → rispettato). |
| **Commit coerenti con ID** | ⚠️ | Tutti i commit di codice cita no `[RF*, US-01, AC-…]`; `769f343` cita `[US-01, T-13]`; nessun commit tenta di chiudere US-06/US-02. Due commit di docs (`eb4cf3d`, `71ab1a1`, `c1254e3`…`ecc3afa`) sono FU/gate e senza patch di codice. |
| **Decisioni chiave verificate nel codice** | ✅ | `tv`/legacy 0 (`authenticate.js:61-66`); `in_attesa`/`sospeso` distinti vs generico (`login.js:39-46`, `cambio-password.js:43-54`, `utenti.js:401-405`); collegamento Google condizionato (`utenti.js:429-454`); `403 REGISTRAZIONE_NECESSARIA` senza INSERT (`utenti.js:424-428`); registrazione Google con password obbligatoria (`utenti.js:298-305`); legacy `pw NULL` cambio negato (`cambio-password.js:38-42`) e reset che crea la password (`reset-password.js:161-166`); profilo `stato` mai esposto (`utenti.js:560-571`); `400` atomici su email (`utenti.js:632-637`); cambio negozio `200` (`negozi.js:318-325`); reset `202` uniforme in cooldown senza `429` (`reset-password.js:61-74`); link reset hash `#/` (`token.js:32-38`); superficie operatore separata (`router/index.js`, `StaffLoginView.vue`, `MOCKUP-REVIEW.md` n. 7). |

---

## 4. Bloccanti prima del verdetto

1. **[B-1] DoD test in CI**: allegare/attendere l'esito verde del workflow sulla PR (backend+integration, mobile, frontend). Non è una modifica di codice, non è rieseguibile in questa review, ma la voce DoD è obbligatoria e qui è solo dichiarata.
2. **[B-3 / F-02] Link email di reset negozio/operatore**: introduzione di una base URL assoluta documentata (env + `.env.example` + `token.test.js` + eventuale nota OAS/spec) **e** decisione registrata (spec §5.5 o `CH-ACC-*`) che fissi il formato del link web; in alternativa, ridiscutere la spec per inviare URL assoluti. Senza questo, `AC-US01-07` non ha una verifica manuale end-to-end documentabile e il finding non si chiude.
3. **[B-2] Approvazione umana della PR** (DoD).

---

## 5. Verdetto

Sono presenti bloccanti di DoD e un finding di contratto (F-02) da chiudere prima dell'approvazione.

VERDETTO: MODIFICHE RICHIESTE
