# Spec — US-01 Accesso e autenticazione utenti, negozianti e operatore

| Campo | Valore |
| :--- | :--- |
| Area | Accesso e autenticazione (`specs/accesso-autenticazione/intent.md`, `Stato: approvato`) |
| User story | `US-01` — Accesso e autenticazione utenti, negozianti e operatore |
| Collegamenti | `RF1`, `RF2`, `RF4`; `UC-03` (scheda `US-01` in `docs/requirements.md` §5 e traceability §7) |
| Acceptance criteria | `AC-US01-01` … `AC-US01-07` (esistenti); nuovi AC del profilo cittadino solo **provvisori** `AC-US01-08` … `AC-US01-11` dal refinement approvato — numerazione definitiva ratificata al gate in `docs/requirements.md` (`CH-ACC-21` ratificata), mai trattati come già registrati |
| Mockup | `MU-Fig.3` (login mobile cittadino), `MU-Fig.4` (profilo cittadino), `MU-Fig.25` (login business/operatore; vedi scelta CLAR-03 §8.3) |
| Fonti | `docs/requirements.md` (`RF1`/`RF2`/`RF4`, `RNF5`/`RNF7`/`RNF8`/`RNF12`, `UC-03`, `US-01`, §8 `CH-ACC-01`…`CH-ACC-14` registrate); `specs/accesso-autenticazione/us-01-accesso-autenticazione/refinement.md` (`Stato: approvato`, scenari S01–S24/SP01–SP04, proposte `CH-ACC-15`…`CH-ACC-23` in §7, note tecniche §7.1, follow-up §8); intent approvato; spec US-02 (`specs/accesso-autenticazione/us-02-registrazione-cittadino/spec.md`) e US-06 (`specs/accesso-autenticazione/us-06-registrazione-negozio/spec.md`); `docs/oas3.yaml`, `database/schema.sql` e seed, `backend/src/auth/authenticate.js`, `routes/utenti.js`, `routes/negozi.js`, `lib/` — stato corrente, soli letti |
| Proposte di change | `CH-ACC-15`…`CH-ACC-23` del refinement §7: **ratificate dallo stakeholder il 2026-12-17** (decisione su C-01, §10); registrazione formale in `docs/requirements.md` §8 **al gate della spec**, con numerazione definitiva dei nuovi AC del profilo e restima 5 SP in backlog — registrazione di competenza del gate, non di questa spec |
| Stato | approvato |
| Data | 2026-12-17 |
| Autore | `spec-writer` |

> Questa spec è **approvata** (gate 2026-12-17): non modifica `docs/requirements.md`. L'estensione
> di `docs/oas3.yaml` allegata descrive il target di US-01 (endpoint nuovi e
> contratti US-02/US-06 aggiornati, §9); l'allineamento finale resta a fine
> implementazione. Le scelte su CLAR-03/04/05 rimandate dal refinement sono
> fissate qui (§2.2, §6, §8.3). Le Aree di concern C-01…C-06 della prima
> stesura sono **chiuse con decisione stakeholder del 2026-12-17** (§10);
> la registrazione formale delle `CH-ACC-15`…`CH-ACC-23` in §8 avviene
> solo al gate della spec. All'intent approvato è stata aggiunta, su
> autorizzazione, la sola nota di aggiornamento 2026-12-17 in testa al file.

---

## 1. Perimetro e whitelist di scope

### 1.1 Dentro il perimetro di US-01

- **Login cittadino** con email/password (nuovo `POST /utenti/login`) e **login
  Google** (nuovo `POST /utenti/google/login`, distinto dalla registrazione
  Google US-02 `POST /utenti/google`), con collegamento automatico
  condizionato a un account cittadino solo-password esistente
  (ratificata `CH-ACC-22`, scenario S07b) e diniego con invito alla registrazione
  se l'account non esiste (S09b). La creazione dell'account resta solo dalla
  registrazione, mai dal login.
- **Registrazione Google del cittadino con password locale obbligatoria**
  (FU-01 anticipato per decisione D2-R, ratificata `CH-ACC-19`): `POST /utenti/google`
  richiede anche `password` (policy `CH-ACC-07`); i nuovi account Google nascono
  con `pw` impostata (S07c).
- **Login negoziante** esistente da US-06 (`POST /negozi/login`) allineato al
  middleware comune per tutti i ruoli e ai codici errore stabili, incluso il
  messaggio distinto per account `sospeso` (ratificata `CH-ACC-23`).
- **Login operatore** da superficie separata (`POST /operatori/login`) con
  tabella `operatore` singleton, seed demo versionato con segnaposto
  `operatore@qualit.local`, provisioning manuale in produzione senza endpoint
  di creazione (ratificata `CH-ACC-17`).
- **Autorizzazione per ruolo** comune a cittadino/negoziante/operatore
  (§2) su tutte le superfici protette toccate da US-01.
- **Cambio password con password attuale** per tutti i ruoli, con **nuova
  sessione automatica** a cambio riuscito e invalidazione dei token precedenti
  (ratificata `CH-ACC-15`); incluso l'aggiornamento di `POST /negozi/me/password`
  esistente (da `204` a `200` con nuovo token, §9.2).
- **Reset password per tutti i ruoli**: richiesta con risposta generica `202`
  (anche per email sconosciute), link monouso 1 ora, cooldown 60 s,
  invalidazione dei token di reset precedenti a ogni richiesta ammessa,
  conferma senza auto-login (ratificata `CH-ACC-16`; regole CLAR-04 in §6).
- **Invalidazione dei JWT emessi prima di cambio/reset** per tutti i ruoli,
  meccanismo `token_version` (§2.3, scelta CLAR-05).
- **Profilo cittadino** `GET/PATCH /utenti/me` (ratificata `CH-ACC-21`
  attivata con D1 ed **estesa a `MU-Fig.4` con decisione 2026-12-17 su
  C-03**, §5.1/§7.6): consultazione e modifica di nome, cognome, telefono,
  indirizzo, foto (riferimento) e preferenze di notifica — tutti i campi
  di `MU-Fig.4` diversi dall'email; email fissa/non modificabile, nessuna
  riverifica (SP01–SP04).
- Superfici client: Flutter (login email/Google, registrazione Google con
  password, reset, cambio password, profilo `MU-Fig.4`), web business
  (login negoziante, reset/cambio) e superficie operatore separata (§8).
- Modello dati (§5), aggiornamenti ai contratti US-02/US-06 (§9) ed
  estensione di `docs/oas3.yaml`.

### 1.2 Fuori scope (follow-up o esclusioni esplicite, dal refinement §8)

- **FU-02** — Registrazione e accesso Google dei negozi (follow-up US-06,
  ratificata `CH-ACC-18`): Google in US-01 vale solo per i cittadini (S09).
- SMTP reale / template email: in sviluppo resta l'invio simulato via outbox
  (`CH-ACC-10`), ora anche con proprietario `operatore`.
- Refresh token, 2FA, logout lato server (logout = scarto client del token,
  come da intent), revoca centralizzata delle sessioni oltre l'invalidazione
  da cambio/reset.
- Creazione self-service dell'account operatore e qualsiasi endpoint di
  creazione operatore; provisioning solo manuale fuori dall'app.
- Collegamento Google per ruoli non cittadini e collegamento Google diverso
  dal caso condizionato di `CH-ACC-22` (§4.3).
- Modifica dell'email cittadina (con riverifica): fuori per decisione D1.
- Sospensione/riattivazione account: predisposizione `CH-ACC-09`, flussi di
  US-10. Nessun nuovo stato account.
- RNF di misura completi (SUS, accessibilità integrale): restano di
  US-11…US-14; qui valgono i gate esistenti (`flutter test`; web
  `design:check` + `build`).

## 2. Ruoli, autenticazione e autorizzazione comuni

### 2.1 Regole generali (da `RF1`/`RF2`, `CH-ACC-01`/`CH-ACC-11`)

- Tre account separati con credenziali proprie: la stessa email può esistere
  come cittadino e come negozio (sessioni e `token_version` indipendenti,
  scenario S04). L'operatore è unico e condiviso (§5.2).
- Il ruolo deriva dalla **superficie/endpoint**, mai da un parametro scelto
  dall'utente nello stesso form (S12): `POST /utenti/login|google/login` →
  `cittadino`; `POST /negozi/login` → `negoziante`; `POST /operatori/login` →
  `operatore`.
- Errori in formato `{ "error": "...", "codice": "..." }` con `codice` stabile
  maiuscolo snake case (`CH-ACC-11`), anche sugli endpoint `/negozi*` toccati
  da US-01 che oggi rispondono con il solo `error` su login/cambio password.
- Password e token mai in chiaro in risposte/log; in DB solo hash: password
  `scrypt$16384$8$1$…` (policy `CH-ACC-07`, `lib/password.js`) e token di
  reset/verifica solo come hash SHA-256 (scenario S24, `RNF5`/`RNF12`).

### 2.2 Generalizzazione del middleware esistente

Oggi `backend/src/auth/authenticate.js` accetta solo `role: "negoziante"` e
non interroga il DB. In US-01 diventa un middleware **comune parametrico per
ruolo** (fabbrica del tipo `authenticateRuolo(...)`/`requireRuolo(...)`:
la forma esatta è del plan; il comportamento osservabile è fissato qui):

1. `Authorization: Bearer <token>` assente/malformato, firma/algoritmo non
   validi o token scaduto → `401` `NON_AUTENTICATO`.
2. Firma valida ma claim di ruolo fuori dall'insieme ammesso per la rotta
   (es. token cittadino su rotta negoziante) → `403` `RUOLO_NON_AUTORIZZATO`
   (S10). Il controllo di ruolo precede la verifica di versione: un token di
   altro ruolo non rivela nulla sullo stato dell'account altrui.
3. Claim `sub` non intero positivo o `tv` assente/non intero → trattato come
   in §2.4 (legacy) oppure `401` `NON_AUTENTICATO`.
4. Lookup dell'account nella tabella del ruolo dichiarato dal claim:
   inesistente, oppure `tv` del token ≠ `token_version` corrente →
   `401` `NON_AUTENTICATO` (sessione invalidata da cambio/reset o mai valida;
   il client reindirizza al login della superficie del ruolo, S11/S23).
5. Account con `stato` ≠ `attivo`: gli endpoint protetti di US-01 che caricano
   l'account (`GET/PATCH /utenti/me`, cambio password) rispondono con i codici
   distinti di §3 (`EMAIL_NON_CONFERMATA` / `ACCOUNT_SOSPESO`), coerenti col
   login. Le rotte `/negozi*` e `/prodotti*` esistenti restano protette dal
   ruolo `negoziante` come oggi, ora con la stessa verifica `tv`.
6. `JWT_SECRET` assente lato server → errore interno (`500`
   `ERRORE_INTERNO`), mai un bypass.

Il wrapper storico per il solo negoziante può restare come configurazione
della fabbrica (`role = negoziante`), senza cambiare i path esistenti.

### 2.3 Claim JWT e meccanismo di invalidazione scelto (CLAR-05)

**Scelta: `token_version` intero per account**, non `password_changed_at`.

| Claim | Valore |
| :--- | :--- |
| `sub` | id dell'account nella tabella del ruolo (stringa, come oggi per `negozio`) |
| `role` | `cittadino` \| `negoziante` \| `operatore` |
| `tv` | `token_version` corrente dell'account al momento dell'emissione |
| `iat`/`exp` | emissione e scadenza **1 ora** (invariata da US-06) |

Motivazione (confronto col timestamp):

- **Determinismo**: il confronto è un'uguaglianza d'intero. Con
  `password_changed_at` il confine `iat == password_changed_at` (token emesso
  nello stesso secondo del cambio/reset) è ambiguo e dipende dalla risoluzione
  di `DATETIME` e dai fusi.
- **Atomicità**: l'incremento avviene nella stessa transazione dell'`UPDATE`
  della password (cambio) o della conferma del reset, insieme all'uso del
  token di reset; nessun confronto temporale post-evento.
- **Indipendenza dalla password**: funziona anche quando il reset *crea* la
  password locale di un legacy solo-Google (`pw` NULL → hash, §5.4).
- Costo accettato: una lookup per richiesta protetta (già necessaria per
  esistenza/stato dell'account); coerente con la scala dichiarata in `RNF`
  (nessuna misura nuova si introduce in questa spec).

Regole:

- A **ogni cambio password riuscito** e a **ogni reset confermato**:
  `token_version = token_version + 1` per quell'account e ruolo. Tutti i JWT
  con `tv` inferiore — inclusi quelli di altre sessioni/dispositivi e il token
  usato per il cambio — sono invalidati (S21/S22).
- A cambio riuscito viene emesso un JWT con il nuovo `tv` nella risposta
  (nuova sessione automatica, D5/S13); dopo reset **nessun** JWT è emesso
  (S18/S22).
- Login, collegamento Google riuscito e registrazione non modificano
  `token_version` (nessuna invalidazione spuria delle altre sessioni).

### 2.4 Token negoziante già emessi (compatibilità al rilascio)

I token negoziante emessi prima di US-01 non hanno il claim `tv` e scadono
entro 1 ora. **Scelta: `tv` assente ⇒ trattato come `0`** (il default di
migrazione, §5.5), *finché* l'account non subisce cambio/reset:

- un token legacy di un account mai ruotato resta valido fino alla sua
  scadenza naturale (≤ 1 h dal rilascio): nessun logout di massa al deploy;
- alla prima rotazione `token_version` diventa 1 e ogni token legacy
  (assente ⇒ 0) è invalidato come gli altri token pre-rotazione;
- i token forgiati dai test US-06 esistenti (`{ role, sub }` senza `tv`, su
  righe seed con `token_version = 0`) continuano a funzionare senza modifiche;
  i nuovi test di invalidazione emettono token con `tv` esplicito.

Motivazione: nessun dato reale esiste (solo DB locali/seed), la finestra è
limitata dalla scadenza a 1 ora dei token firmati dal server, e la riga
`tv` mancante non può essere prodotta dopo il rilascio. L'alternativa
(invalidare tutti i legacy al rilascio richiedendo `tv`) romperebbe le
sessioni attive e i test US-06 senza beneficio osservabile negli scenari.

## 3. Errori di autenticazione: regola generale ed eccezioni

### 3.1 Generico (default, `AC-US01-03`)

Email sconosciuta, password errata, account inesistente per quel ruolo,
identità Google non valida* e token `tv` non più corrente producono risposte
che **non rivelano quale dato sia errato**: login `401`
`CREDENZIALI_NON_VALIDE`; cambio con password attuale errata `401`
`CREDENZIALI_NON_VALIDE`. Campi assenti/vuoti sul login sono ricondotti allo
stesso `401` generico (come il login negoziante odierno), non a un `400`
dettagliato. (*Per l'`id_token` Google si conservano i codici stabili già a
contratto US-02 — `IDENTITA_GOOGLE_NON_VALIDA`, `EMAIL_GOOGLE_NON_VERIFICATA`,
`DATI_GOOGLE_INSUFFICIENTI` — perché descrivono il token presentato, non
l'esistenza di un account.)

### 3.2 Eccezioni distinte (ratificata `CH-ACC-23`, D6/D6-R)

Solo **dopo** credenziali corrette (password verificata, oppure identità
Google valida e già collegata/collegabile), lo stato non attivo è segnalato
con codice distinto, sia per il cittadino sia — per allineamento — per il
negozio `sospeso` e per l'operatore non attivo:

| Caso | Status | `codice` | Effetto client |
| :--- | :--- | :--- | :--- |
| Cittadino `in_attesa`, password corretta | `403` | `EMAIL_NON_CONFERMATA` | Messaggio «email da confermare» + azione di reinvio verifica (endpoint US-02, cooldown vigente). Nessun JWT (S06b) |
| Cittadino, negozio o operatore `sospeso`, credenziali corrette | `403` | `ACCOUNT_SOSPESO` | Messaggio distinto allineato; nessun flusso self-service di riattivazione (US-10) (S06c/S06d) |

Password errata su account `in_attesa`/`sospeso` ⇒ generico `401` (§3.1):
l'eccezione non è sfruttabile per enumerare stati senza credenziali valide.
Lo stesso ordine (prima verifica credenziali, poi stato) vale per i profili
protetti (§2.2 punto 5).

## 4. Endpoint

Stile del contratto esistente: risorse al plurale (`/utenti`, `/negozi`,
nuovo `/operatori`), body JSON, errori `{error, codice}`, `security: []` per i
pubblici e `BearerAuth` per i protetti. `201` solo per creazioni (registrazioni
US-02/US-06, invariate); login `200` con `SessioneResponse`
`{ token, ruolo, email }`; reset richiesta `202` con `ResetResponse`
`{ message }`; conferma reset `200` con `{ message }` (nessun token).

### 4.1 Cittadino

| Metodo e path | Auth | Successo | Errori principali |
| :--- | :--- | :--- | :--- |
| `POST /utenti/login` `{email, password}` | pubblica | `200` `SessioneResponse` (`ruolo: cittadino`) | `401 CREDENZIALI_NON_VALIDE`; `403 EMAIL_NON_CONFERMATA` / `ACCOUNT_SOSPESO` (§3.2) |
| `POST /utenti/google/login` `{id_token}` | pubblica (l'`id_token` è la credenziale) | `200` `SessioneResponse` | `401` codici Google US-02; `401 CREDENZIALI_NON_VALIDE` (sub/email incoerenti); `403 REGISTRAZIONE_NECESSARIA` (account inesistente, S09b); `403` stati (§3.2) |
| `GET /utenti/me` | Bearer `cittadino` | `200` `ProfiloCittadino` | `401 NON_AUTENTICATO`; `403 RUOLO_NON_AUTORIZZATO`; `403` stati |
| `PATCH /utenti/me` (sottoinsieme di `nome, cognome, telefono, indirizzo, foto, notifiche_offerte, notifiche_email, notifiche_sms`) | Bearer `cittadino` | `200` `ProfiloCittadino` aggiornato | `400` validazione (`CAMPO_NON_VALIDO` per i campi `MU-Fig.4`)/`EMAIL_NON_MODIFICABILE` atomica; `401`/`403` come sopra |
| `POST /utenti/me/password` `{currentPassword, newPassword}` | Bearer `cittadino` | `200` nuova `SessioneResponse` (§2.3) | `400` policy/mancanti; `401 CREDENZIALI_NON_VALIDE` (attuale errata) |
| `POST /utenti/password-reset` `{email}` | pubblica | **`202` uniforme sempre** (ammessa, email sconosciuta/non attiva, in cooldown — §6) | `400 EMAIL_NON_VALIDA` |
| `POST /utenti/password-reset/conferma` `{token, newPassword}` | pubblica (token nel body) | `200 {message}`; nessun auto-login | `400` policy; `410 LINK_NON_VALIDO` |

### 4.2 Negozio (aggiornamenti a US-06; dettaglio in §9.2)

| Metodo e path | Auth | Successo | Errori principali |
| :--- | :--- | :--- | :--- |
| `POST /negozi/login` (esistente) | pubblica | `200` `{token, ruolo: negoziante, email}` (claim `tv` aggiunto) | `401 CREDENZIALI_NON_VALIDE`; `403 ACCOUNT_SOSPESO` |
| `POST /negozi/me/password` (esistente) | Bearer `negoziante` | `200` nuova `SessioneResponse` — **era `204`** | `400` policy; `401` attuale errata / `NON_AUTENTICATO`; `403 RUOLO_NON_AUTORIZZATO` |
| `POST /negozi/password-reset` `{email}` | pubblica | `202` uniforme | `400` come §4.1 |
| `POST /negozi/password-reset/conferma` `{token, newPassword}` | pubblica | `200 {message}` | `400`/`410 LINK_NON_VALIDO` |

### 4.3 Login Google cittadino: esiti fissati (S07/S07b/S08/S09/S09b)

Verifica dell'`id_token` identica a US-02 (firma, issuer, audience
`GOOGLE_CLIENT_IDS`, scadenza, `email_verified`; `given_name`/`family_name`
non servono al login: non si creano/aggiornano anagrafiche). Poi, nell'ordine:

1. **`google_sub` già collegato** a un cittadino → login su quell'account
   (`attivo`: `200`; non attivo: `403` distinto §3.2). Nessuna verifica email
   aggiuntiva.
2. **Nessun `google_sub`, email Google (verificata dal provider) coincidente
   con un cittadino solo-password esistente** (`pw` impostata,
   `google_sub` NULL) e `attivo` → **collegamento automatico condizionato**:
   `google_sub` è impostato in transazione e il login avviene su quell'account
   (S07b). È l'unico collegamento ammesso in US-01 (`CH-ACC-22` ratificata; registrazione al gate).
3. **Email coincidente ma account `in_attesa`** → `403 EMAIL_NON_CONFERMATA`,
   **nessun collegamento** (il login Google non aggira la conferma email);
   **`sospeso`** → `403 ACCOUNT_SOSPESO`, nessun collegamento.
4. **Email coincidente con `google_sub` diverso** → `401
   CREDENZIALI_NON_VALIDE`, nessuna sovrascrittura.
5. **Nessun account cittadino con quell'email** → `403
   REGISTRAZIONE_NECESSARIA` con invito alla registrazione; **nessun account è
   creato dal login** (S09b): la creazione resta `POST /utenti/google` (US-02
   aggiornata, §9.1).

Google su `/negozi/*` o `/operatori/*`: nessun endpoint — le superfici
business/operatore non espongono login Google (S09).

### 4.4 Operatore

| Metodo e path | Auth | Successo | Errori principali |
| :--- | :--- | :--- | :--- |
| `POST /operatori/login` `{email, password}` | pubblica | `200` `SessioneResponse` (`ruolo: operatore`) | `401 CREDENZIALI_NON_VALIDE`; `403 ACCOUNT_SOSPESO` |
| `POST /operatori/me/password` `{currentPassword, newPassword}` | Bearer `operatore` | `200` nuova `SessioneResponse` | come §4.1 |
| `POST /operatori/password-reset` `{email}` | pubblica | `202` uniforme | `400` come §4.1 |
| `POST /operatori/password-reset/conferma` `{token, newPassword}` | pubblica | `200 {message}` | `400`/`410 LINK_NON_VALIDO` |

Nessun `POST /operatori` di creazione e nessun `GET /operatori/me`
(profilo operatore fuori scope; la login restituisce `email`).

### 4.5 Codici errore nuovi stabili (estensione dell'enum `Errore`, `CH-ACC-11`)

`CREDENZIALI_NON_VALIDE` (401), `EMAIL_NON_CONFERMATA` (403),
`ACCOUNT_SOSPESO` (403), `REGISTRAZIONE_NECESSARIA` (403),
`NON_AUTENTICATO` (401), `RUOLO_NON_AUTORIZZATO` (403),
`EMAIL_NON_MODIFICABILE` (400), `CAMPO_NON_VALIDO` (400, validazione dei
campi profilo `MU-Fig.4`: telefono/indirizzo/foto/preferenze). Gli altri
codici restano quelli di `lib/errori.js` (policy password
`PASSWORD_NON_VALIDA`/`PASSWORD_COMUNE`, `CAMPO_OBBLIGATORIO`,
`LINK_NON_VALIDO` 410, `SERVIZIO_*` 503, `ERRORE_INTERNO` 500, Google US-02).
Nessun endpoint US-01 usa `429`: il cooldown di reset risponde sempre
`202` (§6, decisione C-06). Il codice `TROPPE_RICHIESTE` resta a contratto
per gli endpoint preesistenti fuori US-01 (reinvio verifica US-02) e non è
rimosso dall'enum.

Comuni a tutti gli endpoint US-01: `400 RICHIESTA_NON_VALIDA` (JSON
malformato), `413 RICHIESTA_TROPPO_GRANDE`, `500 ERRORE_INTERNO`; `503
SERVIZIO_EMAIL_NON_DISPONIBILE` se l'accodamento outbox del reset fallisce
(transazione annullata, come per il reinvio verifica US-02);
`503 SERVIZIO_GOOGLE_NON_DISPONIBILE` sui soli endpoint Google.

## 5. Modello dati

Nessuna modifica è applicata da questa sessione: la sezione descrive il target
per `database/schema.sql`, la migration per DB esistenti e il seed, da
realizzare in `/implement` (convenzioni del progetto: schema unificato +
`database/migrations/` con data, come per US-06).

### 5.1 `utente` (cittadino) — esistente, + colonne `token_version` e profilo `MU-Fig.4`

`+ token_version INT NOT NULL DEFAULT 0`. `pw` resta `NULL` ammessa **solo**
per i legacy solo-Google già esistenti (§5.4); per ogni nuova creazione
(password o Google) il check applicativo la richiede sempre impostata.
Invariato il resto (`stato`, `google_sub` univoco, `punti`).

Colonne di profilo dai campi di `MU-Fig.4` (decisione 2026-12-17 su C-03;
`Telefono`/`Indirizzo` già rimandati al profilo da `CH-ACC-04`):

| Colonna | Tipo / vincoli | Campo `MU-Fig.4` |
| :--- | :--- | :--- |
| `telefono` | `VARCHAR(20) NULL` (stessa lunghezza del telefono negozio) | Telefono |
| `indirizzo` | `VARCHAR(255) NULL` — testo libero unico, come il singolo campo «Indirizzo» del mockup (nessuna geocodifica né struttura a quattro campi, che è specifica delle posizioni negozio `CH-ACC-14`) | Indirizzo |
| `foto` | `VARCHAR(255) NULL` — **solo riferimento**: URL `http(s)` assoluto oppure percorso relativo già esistente lato client; mai binario/`data:` URI (vedi sotto) | «Modifica foto» |
| `notifiche_offerte` | `BOOLEAN NOT NULL DEFAULT TRUE` | Notifiche offerte |
| `notifiche_email` | `BOOLEAN NOT NULL DEFAULT TRUE` | Notifiche email |
| `notifiche_sms` | `BOOLEAN NOT NULL DEFAULT FALSE` | Notifiche SMS |

- **Foto senza upload**: nessun endpoint di caricamento binario è nello
  stack (nessun servizio di object storage) e introdurlo eccederebbe US-01.
  `foto` accetta quindi solo un **riferimento già esistente**: URL assoluto
  `http://`/`https://` sintatticamente valido, oppure percorso relativo
  (nessuno schema, nessun `..`, nessuno spazio/controllo), lunghezza ≤ 255.
  Il client mostra il riferimento com'è (con `alt` testuale, gate design);
  la verifica di raggiungibilità dell'URL è fuori scope.
- **Default notifiche**: `offerte`/`email` attive di default (coerenti con
  l'opt-in implicito alla registrazione e con l'email transazionale già
  simulata via outbox), `sms` inattiva di default (nessuna infra SMS e
  consenso esplicito richiesto per un canale a pagamento): scelta di spec
  registrata qui, rivedibile solo con decisione esplicita.
- Migration: colonne `NULL`/con default su righe esistenti (nessuna
  riscrittura dati); seed demo: valori di prova facoltativi per un
  cittadino demo (l'implementazione li dichiara nel seed).

### 5.2 `operatore` — nuova tabella singleton (ratificata `CH-ACC-17`)

| Colonna | Tipo / vincoli |
| :--- | :--- |
| `id_operatore` | `INT` PK, una sola riga: `CHECK (id_operatore = 1)` |
| `email` | `VARCHAR(255) NOT NULL UNIQUE` |
| `pw` | `VARCHAR(255) NOT NULL` (hash scrypt D2) |
| `stato_account` | `ENUM('attivo','sospeso') NOT NULL DEFAULT 'attivo'` (allineato a `negozio`; predisposizione US-10) |
| `token_version` | `INT NOT NULL DEFAULT 0` |
| `data_creazione` | `DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP` |

Provisioning **solo manuale** (inserimento diretto su DB/seed): nessun
endpoint e nessuna UI di creazione; la singolarità è garantita da PK=1 +
assenza di scritture applicative. Seed demo **versionato**: una riga con
segnaposto documentato non reale `operatore@qualit.local` e password demo di
sviluppo dichiarata solo nel commento del seed (come per gli altri account
demo); l'eventuale email personale resta solo in locale, fuori repo (D4-R).
In produzione la riga va provisionata a mano con email reale prima dell'uso.

### 5.3 `token_reset_password` — nuova tabella condivisa per i tre ruoli

Stile analogo a `token_verifica_email` (solo hash SHA-256, mai token in
chiaro in tabella):

| Colonna | Tipo / vincoli |
| :--- | :--- |
| `id_token_reset` | `INT AUTO_INCREMENT` PK |
| `ruolo` | `ENUM('cittadino','negozio','operatore') NOT NULL` |
| `fk_utente` / `fk_negozio` / `fk_operatore` | `INT NULL`, FK alle rispettive tabelle `ON DELETE CASCADE`; **esattamente una** valorizzata, coerente con `ruolo` (esclusività applicativa in transazione — MariaDB rifiuta i `CHECK` sulle colonne FK, come già annotato per `email_outbox`) |
| `token_hash` | `CHAR(64) NOT NULL UNIQUE` (SHA-256 del token, `lib/token.js`) |
| `data_creazione` | `DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP` |
| `data_scadenza` | `DATETIME NOT NULL` = creazione + 1 ora |
| `data_utilizzo` | `DATETIME NULL` (NULL = non usato; valorizzato = usato/sostituito) |

Una sola riga attiva per account: l'emissione di un token ammesso marca
`data_utilizzo = NOW()` su tutti i precedenti non usati dello stesso
account/ruolo. Il cooldown (§6) è derivato dall'ultima `data_creazione`.

### 5.4 `pw` obbligatoria per i nuovi account Google e legacy locali

- Nuove registrazioni Google (US-01, `CH-ACC-19`): `pw` = hash della password
  locale fornita alla creazione, nello stesso `INSERT`; lo schema conserva
  `pw NULL` solo per compatibilità coi legacy.
- **Legacy locali** (righe solo-Google con `pw IS NULL` eventualmente già
  presenti in DB di sviluppo/test US-02): nessun dato reale esiste e nessuna
  migrazione dati è richiesta. Comportamenti fissati: il login Google resta
  ammesso (S07); il cambio password con «attuale» è **negato**
  (`401 CREDENZIALI_NON_VALIDE`, non esiste un segreto da verificare) finché
  non si imposta una password locale; il **reset da link** può impostarla
  (la conferma scrive `pw` anche se NULL e incrementa `token_version`).
  Il seed demo è rigenerato impostando una `pw` demo anche per la riga
  Google di prova, così demo e test esercitano cambio/reset locali.
  **Regola ratificata con decisione stakeholder 2026-12-17 (C-05 chiusa)**:
  il reset crea la password locale per i legacy; prima del reset il cambio
  è negato; il login Google resta sempre ammesso.

### 5.5 `negozio` — esistente, +1 colonna; `email_outbox` — proprietario operatore

- `negozio` `+ token_version INT NOT NULL DEFAULT 0` (default che rende validi
  i token legacy §2.4 senza toccare le righe esistenti).
- `email_outbox` `+ fk_operatore INT NULL` con FK a `operatore` e indice;
  esclusività del proprietario (utente/negozio/operatore) applicativa, come
  oggi. Il `tipo` esistente `reimpostazione_password` è riutilizzato per i
  reset di tutti i ruoli. Il corpo email contiene il link col token in chiaro
  (solo outbox di sviluppo, mai API/log, `CH-ACC-10`); il link è deep link
  `qualit://reimposta-password?token=…` per il cittadino, percorso web con
  token per negozio/operatore (§8) — il token è poi sempre POSTato nel body.

Migration per DB esistenti: colonne `token_version` (default 0) e colonne
profilo `MU-Fig.4` di §5.1 (`NULL`/con default), create
`operatore`/`token_reset_password`, `fk_operatore` su `email_outbox`; nessuna
colonna va resa `NOT NULL` senza default su tabelle popolate.

## 6. Reset password: regole fissate (CLAR-04)

Richiesta (`POST /<risorsa>/password-reset`, `CH-ACC-16`):

- **Ammessa** (token creato + outbox) solo per account **attivo** del ruolo
  della superficie: cittadino `attivo`, negozio `attivo`, operatore attivo.
  Email sconosciuta, account `in_attesa`/`sospeso` ⇒ **stessa risposta `202`
  generica, nessuna scrittura** (S16/S17): per l'`in_attesa` il rimedio resta
  il reinvio di verifica US-02 (S06b); nessun reset «crea» un'attivazione.
- **Cooldown 60 s** per (ruolo, account), derivato dall'ultima
  `data_creazione` in `token_reset_password` (stessa env/finestra del reinvio
  verifica, `CH-ACC-08`): una richiesta entro 60 s da quella ammessa →
  **stessa `202` uniforme** (decisione 2026-12-17 su C-06: zero
  enumerazione, nessun `429`/`Retry-After` sul reset), nessuna nuova
  emissione e **senza** invalidare il token precedente (S20).
- **Durante il cooldown il primo link resta valido**: è invalidato solo da
  una successiva richiesta *ammessa* (oltre cooldown), che lo sostituisce
  marcando `data_utilizzo`, o dall'uso/scadenza (scelta CLAR-04, coerente col
  reinvio verifica US-02).
- Ogni richiesta ammessa invalida i token di reset precedenti non usati (§5.3)
  prima di inserirne uno nuovo; token e outbox nella stessa transazione
  (outbox KO ⇒ rollback, `503`).

Conferma (`POST /<risorsa>/password-reset/conferma` `{token, newPassword}`):

- Token sconosciuto, già usato/sostituito o scaduto (> 1 h) → `410
  LINK_NON_VALIDO`, messaggio identico nei tre casi, password invariata (S19).
- Nuova password fuori policy `CH-ACC-07` → `400` (`PASSWORD_*`); il token
  **non** è consumato (l'utente può riprovare entro la validità).
- Successo (transazione unica): `pw` = nuovo hash (anche da NULL per i legacy
  §5.4), `token_version + 1`, token marcato usato, altri token reset pendenti
  invalidati; risposta `200 {message}`, **nessun JWT** (S18/S22).

Cambio password autenticato (`POST /<risorsa>/me/password`): password attuale
verificata (errata → `401` generico), nuova in policy (`400` altrimenti),
`pw` + `token_version + 1` in transazione, risposta `200` con nuova
`SessioneResponse` (S13/S14/S21). Identica disciplina per i tre ruoli.

## 7. Scenari Given-When-Then (aggiornati alle scelte di spec)

Coprono S01–S24 e SP01–SP04 del refinement; gli identificativi `S**` restano
locali alla refinement/spec. Dove l'endpoint è fissato, è citato.

### 7.1 Login e ruoli — `AC-US01-01`, `AC-US01-02`, `AC-US01-05`

- **S01 — Login cittadino email/password** (`AC-US01-01/02`, `POST /utenti/login`).
  Dato un cittadino attivo, inserisco email/password corrette → `200` con JWT
  `role=cittadino`, `tv` corrente, scadenza 1 h; accedo all'area cittadino.
- **S02 — Login negoziante** (`AC-US01-01/02`, `POST /negozi/login`). Dato un
  negozio attivo, credenziali corrette → `200` come US-06, con claim `tv`;
  stessa sessione valida via middleware comune.
- **S03 — Login operatore singleton** (`AC-US01-01/02`, `POST /operatori/login`).
  Dato l'unico account operatore (seed `operatore@qualit.local`), credenziali
  corrette dalla superficie operatore → `200`, area operatore; non esiste
  registrazione né endpoint di creazione di un secondo operatore.
- **S04 — Stessa email, ruoli indipendenti** (`AC-US01-01/02/05`). Data la
  stessa email con password diverse da cittadino e negoziante, login separati
  dalle due superfici → due sessioni valide e indipendenti (`tv` per tabella);
  ciascuna negata sull'area dell'altro ruolo (S10).
- **S10 — Ruolo diverso dall'area** (`AC-US01-05/02`). Dato un token valido di
  un ruolo, chiamo una rotta di un altro ruolo → `403 RUOLO_NON_AUTORIZZATO`.
- **S11 — Nessuna sessione** (`AC-US01-05`). Senza token, apro una schermata
  riservata → `401 NON_AUTENTICATO` e rinvio al login della superficie di
  quel ruolo.
- **S12 — Ruolo dalla superficie** (`AC-US01-05`). Date credenziali valide per
  più ruoli con la stessa email (S04), accedo da mobile/business/operatore →
  ottengo rispettivamente `cittadino`/`negoziante`/`operatore`, senza scelta
  di ruolo nel form.

### 7.2 Credenziali errate e stati — `AC-US01-03`

- **S05 — Password errata** (`AC-US01-03`). Password sbagliata su qualsiasi
  superficie → `401 CREDENZIALI_NON_VALIDE`, genericità piena.
- **S06 — Email sconosciuta / non attivo senza credenziali valide**
  (`AC-US01-03`). Email mai registrata per quel ruolo, oppure account non
  attivo con password errata → identico `401` di S05; lo stato non è rivelato.
- **S06b — Cittadino `in_attesa`, password corretta** (`AC-US01-03`,
  `CH-ACC-23` ratificata) → `403 EMAIL_NON_CONFERMATA`, nessun JWT; il client
  offre il reinvio verifica US-02 (cooldown vigente).
- **S06c — Cittadino `sospeso`, password corretta** (`AC-US01-03`) → `403
  ACCOUNT_SOSPESO`, nessun JWT, nessun self-service di riattivazione.
- **S06d — Negozio/operatore `sospeso`, credenziali corrette** (allineamento
  `CH-ACC-23` a US-06) → `403 ACCOUNT_SOSPESO` su `POST /negozi/login` /
  `POST /operatori/login`; con password errata resta il `401` di S05.

### 7.3 Google cittadino — `AC-US01-04` (registrazione in §9.1)

- **S07 — Login Google già registrato con Google**. Dato un cittadino creato
  via registrazione Google (con password locale, S07c), login Google senza
  password locale → `200` su quell'account, nessuna verifica aggiuntiva.
- **S07b — Collegamento automatico condizionato** (`CH-ACC-22` ratificata).
  Data un'identità Google valida con email **già verificata** coincidente con
  un cittadino solo-password **attivo** → `google_sub` impostato e `200` su
  quell'account. Fuori dalla condizione attiva: §4.3 punti 3–5 (nessun
  collegamento, nessun bypass di `in_attesa`).
- **S07c — Registrazione Google con password locale** (`CH-ACC-19` ratificata,
  AC-US01-04/06/07). `POST /utenti/google` con `id_token` + `password` in
  policy → account `attivo` con `pw` hash impostata; cambio (S13) e reset
  (S16–S18) locali applicabili; login Google successivo ammesso (S07).
- **S08 — Identità Google non valida** (`AC-US01-04/03`). Token invalido,
  scaduto o email non verificata → `401` (codici Google US-02), nessuna
  sessione.
- **S09 — Google non è accesso per altri ruoli** (`AC-US01-04/05`). Nessun
  endpoint Google su `/negozi`/`/operatori`: l'identità Google non apre le
  aree business/operatore.
- **S09b — Account inesistente al login Google** (`AC-US01-04`). Email Google
  verificata senza alcun cittadino → `403 REGISTRAZIONE_NECESSARIA` con
  invito alla registrazione; nessun account creato/collegato dal login.

### 7.4 Cambio password — `AC-US01-06`

- **S13 — Cambio riuscito con nuova sessione** (tutti i ruoli,
  `POST /<risorsa>/me/password`). Password attuale corretta + nuova in policy
  → `200` con nuovo JWT (`tv` incrementato): la nuova password accede, la
  vecchia no; il client non rifà il login (D5).
- **S14 — Cambio rifiutato** (`AC-US01-06/03`). Attuale errata → `401`
  generico; nuova fuori policy → `400` (`PASSWORD_*`); password invariata.
- **S15 — Cambio senza sessione** (`AC-US01-06/05`). Senza token (o `tv`
  stantio) → `401 NON_AUTENTICATO`, login richiesto.

### 7.5 Reset password — `AC-US01-07` (regole §6)

- **S16 — Richiesta per account attivo** (ciascun ruolo). Richiedo il reset →
  `202` generica; token monouso (hash in DB) + outbox, valido 1 h (per
  l'operatore: destinatario = email della riga, segnaposto nel seed demo).
- **S17 — Email sconosciuta o account non attivo** (`AC-US01-07/03`). Stessa
  `202` uniforme, nessuna scrittura: indistinguibile da S16 (decisione
  C-06, §6).
- **S18 — Conferma entro validità**. Nuova password in policy via link →
  `200`, password aggiornata, token consumato, **nessun auto-login**: si
  accede con la nuova password.
- **S19 — Link scaduto/già usato/sostituito**. → `410 LINK_NON_VALIDO`
  identico nei tre casi, password invariata.
- **S20 — Cooldown**. Seconda richiesta entro 60 s da una ammessa → stessa
  `202` uniforme di S16/S17 (decisione C-06), nessuna nuova emissione e
  **il primo link resta valido** finché una richiesta ammessa successiva
  non lo sostituisce.

### 7.6 Profilo cittadino — AC provvisori `AC-US01-08`…`11` (`CH-ACC-21` ratificata)

Campi del profilo in US-01 = tutti i campi di `MU-Fig.4` diversi
dall'email (decisione 2026-12-17 su C-03; testo aggiornato di
`CH-ACC-21`: «US-01 include consultazione e modifica del profilo del
cittadino autenticato attivo (`GET/PATCH /utenti/me`, `MU-Fig.4`):
aggiornabili nome, cognome, telefono, indirizzo, foto (solo riferimento,
§5.1) e preferenze di notifica offerte/email/SMS; email fissa/non
modificabile»):

- **Aggiornabili** (`PATCH`): `nome`, `cognome`, `telefono` (≤ 20 caratteri,
  soli caratteri da numero telefonico: cifre, spazi, `+` iniziale, `-`,
  `.`, parentesi), `indirizzo` (testo trim 1…255), `foto` (riferimento
  valido §5.1), `notifiche_offerte`, `notifiche_email`, `notifiche_sms`
  (booleani stretti). `telefono`/`indirizzo`/`foto` sono **annullabili**
  con `null` esplicito; stringa vuota dopo trim = campo non valido
  (per azzerare si usa `null`). `nome`/`cognome` non annullabili.
- **In lettura** (`GET`): `id_utente`, `nome`, `cognome`, `email`, `stato`,
  `telefono`, `indirizzo`, `foto`, `notifiche_offerte`, `notifiche_email`,
  `notifiche_sms`.
- **Esclusi**: `pw`, `google_sub`, `punti`, `stato`, `data_verifica_email`,
  `token_version` (mai esposti; presenti nel body sono ignorati come gli
  altri campi sconosciuti).

- **SP01 — Consultazione profilo** (provv. `AC-US01-08`, `GET /utenti/me`).
  Dato un cittadino autenticato attivo, consulto il profilo → i miei dati
  correnti di `MU-Fig.4`, inclusa l'email e le tre preferenze di notifica.
- **SP02 — Modifica campi aggiornabili** (provv. `AC-US01-09`, `PATCH
  /utenti/me`). Modifico uno o più campi aggiornabili validi (per esempio
  nome, telefono, indirizzo, foto-riferimento, una preferenza di notifica)
  e salvo → `200` con profilo aggiornato, rileggibile; l'email resta
  invariata. `telefono`/`indirizzo`/`foto: null` li azzera.
- **SP03 — Email non modificabile e atomicità** (provv. `AC-US01-10`).
  `PATCH` con campo `email` presente (anche identico) → `400
  EMAIL_NON_MODIFICABILE`, **nessuna** modifica applicata (richiesta
  atomica: anche gli altri campi validi non sono salvati), nessuna
  riverifica. Stessa atomicità per ogni altro errore di validazione:
  `nome`/`cognome` → `400 NOME_NON_VALIDO`/`COGNOME_NON_VALIDO`;
  telefono/indirizzo/foto/preferenze non validi → `400 CAMPO_NON_VALIDO`
  (messaggio che nomina il campo); body senza campi aggiornabili → `400
  CAMPO_OBBLIGATORIO`. Campi sconosciuti diversi da quelli noti sono
  ignorati (convenzione US-02).
- **SP04 — Profilo riservato al cittadino** (provv. `AC-US01-11`,
  `AC-US01-02/05`). Token negoziante/operatore → `403
  RUOLO_NON_AUTORIZZATO`; senza token → `401`, login come cittadino.

Impatto dell'estensione C-03 (registrato, chiuso): **schema** — colonne
§5.1 via migration + `schema.sql`; **seed** — valori demo facoltativi per il
cittadino di prova (telefono/indirizzo/foto-riferimento, preferenze ai
default); **Flutter** — schermata profilo `MU-Fig.4` completa (campi,
toggle notifiche, foto da riferimento, email in sola lettura),
`flutter test` dedicati; **test backend** — Jest/Supertest per SP01–SP04
incluse validazioni e atomicità di SP03; **stima** — la restima formale è
al gate con la registrazione delle `CH-ACC` (la spec non assegna punti).

### 7.7 Scenari trasversali

- **S21 — Invalidazione a cambio, con nuova sessione** (`AC-US01-06/02`).
  Dato qualsiasi JWT emesso prima del cambio (incluso quello usato per
  cambiarla), a cambio riuscito tutti sono rifiutati (`401`) e il JWT
  restituito dalla risposta è l'unico valido.
- **S22 — Invalidazione a reset** (`AC-US01-07/02`). A reset confermato i JWT
  precedenti sono rifiutati; nessun auto-login (S18).
- **S23 — Sessione scaduta** (`AC-US01-01/05`). JWT oltre 1 h → `401`, nuovo
  login sulla superficie del ruolo.
- **S24 — Credenziali mai esposte** (`AC-US01-01/03/06/07`, `RNF5/RNF12`).
  In qualsiasi esito, risposte e log non contengono password/hash/token;
  in DB solo hash (`scrypt`, SHA-256 per i token reset).
- **S25 — Token legacy pre-US-01** (CLAR-05, §2.4). Dato un JWT negoziante
  senza `tv` e account mai ruotato → accettato fino a scadenza; dopo un
  cambio/reset dello stesso account → rifiutato.

### 7.8 Mapping AC ↔ scenari

| AC | Scenari |
| :--- | :--- |
| `AC-US01-01` | S01, S02, S03, S04, S23, S24 |
| `AC-US01-02` | S01–S04, S10, S21, S22, SP04 |
| `AC-US01-03` | S05, S06, S06b, S06c, S06d, S08, S14, S17, S24 |
| `AC-US01-04` | S07, S07b, S07c, S08, S09, S09b |
| `AC-US01-05` | S04, S10, S11, S12, S15, S23, SP04 |
| `AC-US01-06` | S07c, S13, S14, S15, S21, S24 |
| `AC-US01-07` | S07c, S16, S17, S18, S19, S20, S22, S24 |
| provv. `AC-US01-08`…`11` | SP01…SP04 |

## 8. Superfici client (flusso, gate esistenti)

Nessun nuovo design system: si riusano componenti/token esistenti. Gate web:
`npm run design:check` + `npm run build` (nessun runner Vue, come da intent);
gate mobile: `flutter test` (+ `flutter analyze` dove già configurato).

### 8.1 Flutter — cittadino (login `MU-Fig.3`, profilo `MU-Fig.4`)

- Schermata login: email/password (`POST /utenti/login`) e pulsante Google
  (**login Google** `POST /utenti/google/login`, distinto dal pulsante di
  registrazione Google). Mappatura dei messaggi su `codice`:
  `EMAIL_NON_CONFERMATA` mostra l'azione di reinvio verifica esistente;
  `ACCOUNT_SOSPESO`, `REGISTRAZIONE_NECESSARIA` (con CTA alla registrazione)
  e generico `401` hanno testi dedicati senza rivelare altro (§3).
- Reset: pagina «password dimenticata» (`password-reset`, messaggio generico
  su `202` uniforme, in ogni caso) e pagina di conferma aperta dal deep link
  `qualit://reimposta-password?token=…` (token POSTato nel body, mai loggato);
  a conferma riuscita si torna al login (nessun auto-login).
- Registrazione Google aggiornata: dopo il sign-in Google il form chiede
  anche la **password locale** e chiama `POST /utenti/google` con
  `{id_token, password}` (§9.1).
- Profilo `MU-Fig.4` collegata per intero (decisione C-03): `GET /utenti/me`
  in lettura; `PATCH` per nome, cognome, telefono, indirizzo, foto
  (riferimento §5.1, mostrata con `alt` testuale) e i tre toggle di
  notifica; email mostrata in sola lettura; cambio password nella
  schermata profilo con sostituzione immediata del token in memoria con
  quello restituito (S13). Lungo il perimetro già esistente:
  registrazione/verifica US-02 non cambiano comportamento visivo salvo il
  punto precedente.

### 8.2 Web business — negoziante

- Login reale esistente (`POST /negozi/login`, token in `localStorage`
  `qualit-token`, D15): invariato nel flusso, ora con risposta che include
  `ruolo` e token con `tv`. La guardia router resta «presenza ruolo+token»;
  l'autorità resta il server (§2.2).
- Cambio password negoziante: la risposta ora è `200` con nuovo token —
  qualunque vista usi `POST /negozi/me/password` deve sostituire il token
  salvato (oggi nessun uso oltre alla chiamata API è previsto).
- Reset: link «password dimenticata» sul login → vista richiesta (`202`
  uniforme in ogni caso) e vista conferma che legge il token dal percorso/link
  email e lo POSTa nel body; a successo, ritorno al login.

### 8.3 Superficie operatore separata (CLAR-03) e `MU-Fig.25`

`MU-Fig.25` mostra un unico form negoziante/operatore, ma `RF2`/`CH-ACC-01`
chiedono superfici di accesso separate per ruolo e il routing web ha già due
percorsi (`/business/login`, `/operatori/login`) sullo stesso componente
`StaffLoginView.vue` (oggi: selettore di ruolo quando il percorso non lo
forza; login operatore **dimostrativo** in `localStorage`, mai collegato).

**Scelta di spec, confermata con decisione stakeholder 2026-12-17 (C-02
chiusa)**: superficie operatore **separata per percorso/pagina dedicata**,
stesso componente visivo riusato:

- `/business/login` forza `negoziante` (nessun selettore);
  `/operatori/login` forza `operatore` (nessun selettore) e chiama
  `POST /operatori/login` — rimosso il bypass locale dimostrativo;
- la guardia rotte operatore richiede ruolo+token presenti (pattern D15);
  a cambio password operatore la vista sostituisce il token come §8.2;
- reset operatore come §8.2, su percorso operatore.

Impatto da gestire in implementazione (non in questa spec): nota in
`frontend/design/MOCKUP-REVIEW.md` per lo scostamento da `MU-Fig.25`
(form unico → due superfici a parità di componente visivo), screenshot di
verifica e gate `design:check`. La registrazione negozi resta solo su
`/business/registrazione`. Vedi C-02.

## 9. Aggiornamenti a contratti esistenti e impatto sui test

L'estensione OAS allegata aggiorna in questa direzione senza rimuovere né
rinominare path esistenti; le due modifiche marcate «breaking»
(`CH-ACC-19`/`CH-ACC-15`) sono **ratificate** (decisione 2026-12-17 su
C-04); registrazione formale delle change al gate della spec.

### 9.1 `POST /utenti/google` (US-02) — password locale obbligatoria

- Body: `{id_token, password}` (`password` ora **richiesta**, policy
  `CH-ACC-07` con contesto email/nome/cognome del provider). Ordine: presenza
  di `password` → `400 CAMPO_OBBLIGATORIO`; verifica identità Google (codici
  US-02 invariati); policy con contesto → `400 PASSWORD_*`; inserimento con
  `pw` hash. Duplicato (email/sub) → `409 ACCOUNT_GIA_ESISTENTE` **senza
  collegamento** (il collegamento è solo del login, §4.3): invariato l'esito
  dello scenario US-02 S18.
- Test US-02 da aggiornare: S16 invia anche `password` e asserisce `pw` NOT
  NULL (hash verificabile) invece di `pw = NULL`; S17 invariato; S18/S19
  inviano una `password` valida e restano `409`; S20 invariato nell'esito.
  Nuovi test US-01: password assente/debole, login Google successivo (S07),
  cambio/reset locali sull'account Google (S07c), messaggi Flutter su
  `flutter test`.

### 9.2 `/negozi/login` e `/negozi/me/password` (US-06)

- `POST /negozi/login`: claim `tv`; risposta `+ ruolo`; errori allineati a
  `{error, codice}` (`401 CREDENZIALI_NON_VALIDE`, `403 ACCOUNT_SOSPESO` per
  negozio sospeso con password corretta — oggi generico). Test
  `negozi.auth.test.js`: aggiunta asserzione su `tv`/`ruolo`; i token
  forgiati dai test restano validi (§2.4) finché la riga seed ha `tv = 0`.
- `POST /negozi/me/password`: **`204` → `200` con `SessioneResponse`**
  (nuova sessione automatica, D5) ed errori con `codice`. Breaking per
  eventuali client che si aspettano il `204`: nel repo l'unico consumatore è
  l'API layer web, aggiornato in §8.2.
- Middleware comune: le rotte `/negozi/me*` e `/prodotti*` conservano i path
  e le risposte di successo; cambia solo l'invalidazione `tv` (§2.2). Test
  US-06 da estendere: token cittadino/operatore su rotta negoziante → `403
  RUOLO_NON_AUTORIZZATO`; token pre-cambio dopo `POST /negozi/me/password`
  → `401`.

### 9.3 OAS

`docs/oas3.yaml` è esteso in questa sessione con i path di §4, gli schemi
`SessioneResponse`/`ProfiloCittadino`/`Reset*`/`Login*` e i codici di §4.5,
e con gli aggiornamenti di §9.1–9.2. I contratti US-02 non toccati
(`POST /utenti`, verifica email e reinvio) e US-06 (`POST /negozi`, profilo,
ricerca, scheda, `/prodotti*`, `/health*`) restano invariati.

## 10. Aree di concern — chiuse con decisione stakeholder (2026-12-17)

Nessuna concern aperta blocca il gate. La prima stesura elencava C-01…C-06;
tutte sono **chiuse/ratificate con decisione umana del 2026-12-17** e
registrate qui con il loro esito. Resta solo la **registrazione formale**
delle `CH-ACC-15`…`CH-ACC-23` in `docs/requirements.md` §8 (con numerazione
definitiva dei nuovi AC del profilo e restima 5 SP in backlog), che avviene
**al gate umano della spec** e non è parte di questa sessione.

- **C-01 — Ratifica `CH-ACC-15`…`CH-ACC-23` → CHIUSA/RATIFICATA.** Le change
  sono ratificate dallo stakeholder. `CH-ACC-22` supera il vincolo «nessun
  collegamento automatico» dell'intent §Vincoli e della spec US-02 §3.3;
  `CH-ACC-19` registra la deviazione D2-R (FU-01 anticipato in US-01). Su
  autorizzazione è stata aggiunta la **nota di aggiornamento 2026-12-17**
  in testa a `specs/accesso-autenticazione/intent.md` (corpo approvato
  invariato), che rinvia a `CH-ACC-22`/`CH-ACC-19` e alle decisioni
  D1–D7/D2-R/D3-R/D4-R/D6-R. Registrazione formale in §8 al gate.
- **C-02 — CLAR-03 superficie operatore vs `MU-Fig.25` → CHIUSA.** Confermata
  §8.3: percorso `/operatori/login` dedicato, stesso componente visivo,
  via selettore di ruolo e bypass dimostrativo. La nota di scostamento in
  `MOCKUP-REVIEW.md` resta attività di implementazione.
- **C-03 — Profilo `MU-Fig.4` esteso → CHIUSA.** Il profilo include tutti i
  campi `MU-Fig.4` diversi dall'email (telefono, indirizzo, foto come solo
  riferimento §5.1, preferenze notifiche offerte/email/SMS), con colonne
  nuove (§5.1), validazioni e atomicità `400` (§7.6/SP01–SP04), testo
  aggiornato di `CH-ACC-21` riportato in §7.6, impatto schema/seed/Flutter/
  test registrato in §7.6 e restima formale rimandata al gate con la
  registrazione delle change (questa spec non assegna punti).
- **C-04 — Breaking contratti US-02/US-06 → CHIUSA/RATIFICATA.** Accettati:
  `password` obbligatoria su `POST /utenti/google` (D2-R/`CH-ACC-19`) e
  `POST /negozi/me/password` `204 → 200` con nuova sessione
  (D5/`CH-ACC-15`). Test US-02 S16–S20 e US-06 da aggiornare in
  implementazione (§9.1–9.2).
- **C-05 — Legacy `pw IS NULL` → CHIUSA/RATIFICATA.** Il reset crea la
  password locale (§5.4); cambio negato finché assente; login Google ammesso.
- **C-06 — Cooldown reset → CHIUSA con `202` uniforme.** Sostituito il
  `429`: in cooldown, come per email sconosciute/non attivi, la risposta è
  sempre `202` generica (§6, S17/S20), zero enumerazione, nessun
  `429`/`Retry-After` sul reset. Nessun altro endpoint US-01 usa `429`;
  `TROPPE_RICHIESTE` resta a contratto solo per endpoint preesistenti fuori
  US-01 (reinvio verifica US-02) e per `/prodotti*`.

## 11. Domande aperte

Nessuna. Tutti i campi di `MU-Fig.4` sono determinati da mockup/requisiti
(`MU-Fig.4` §6, coerenza `CH-ACC-04`) e dalle scelte registrate in §5.1
(foto come solo riferimento; indirizzo come testo unico del mockup; default
notifiche): nessuna domanda residua da C-03 né altrove. Le decisioni
acquisite (D1–D7, D2-R/D3-R/D4-R/D6-R e C-01…C-06 del 2026-12-17) bastano
per il passaggio al gate e, dopo la registrazione formale delle `CH-ACC`
in §8, al plan.
