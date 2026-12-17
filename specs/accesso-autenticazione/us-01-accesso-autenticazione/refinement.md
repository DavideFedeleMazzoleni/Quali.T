# Refinement — US-01 Accesso e autenticazione utenti, negozianti e operatore

| Campo | Valore |
| :--- | :--- |
| Area | Accesso e autenticazione (`specs/accesso-autenticazione/intent.md`) |
| User story | `US-01` — Accesso e autenticazione utenti, negozianti e operatore |
| Collegamenti | `RF1`, `RF2`, `RF4`; `UC-03` (come da scheda in `docs/requirements.md` §5 e traceability §7) |
| Acceptance criteria | `AC-US01-01` … `AC-US01-07` (esistenti, non rinominati); nuovi AC per il profilo cittadino solo come identificativi **provvisori** `AC-US01-08`… (numerazione definitiva assegnata/ratificata al gate in `docs/requirements.md`) |
| Stato | approvato |
| Data | 2026-12-17 |
| Autore | `requirements-engineer` |
| Fonti | `docs/requirements.md` (`RF1`, `RF2`, `RF4`, `RNF5`, `RNF7`, `RNF8`, `RNF12`, `UC-03`, `US-01`, §8 `CH-ACC-01`…`CH-ACC-14`); `docs/backlog.md`; `specs/accesso-autenticazione/intent.md`; spec US-02 e US-06; `docs/oas3.yaml` e `database/schema.sql` (stato corrente, soli letti); risposte stakeholder D1–D7 e decisioni umane sulle residue D2-R/D3-R/D4-R/D6-R registrate in §6 (2026-12-17) |
| Esito refinement | **pronto per il gate** — nessuna domanda aperta bloccante (§6: D1–D7 e residue D2-R/D3-R/D4-R/D6-R chiuse); restano solo CLAR-03/04/05, non bloccanti e rimandati alla spec. `Stato: bozza` finché l'umano non esegue `/gate` (il passaggio ad `approvato` è solo dell'umano con `/gate`) |

> Questo documento è una **bozza** di refinement (Definition of Ready). Non modifica
> `docs/requirements.md`: le proposte di change in §7 sono soggette a gate umano
> (`/gate`) e vanno registrate in §8 solo dopo l'approvazione.

---

## 1. Scheda US

> Come cittadino, negoziante o operatore registrato, voglio autenticarmi tramite
> le mie credenziali (o tramite Google se sono un cittadino), per poter accedere
> alle funzionalità riservate al mio ruolo.
>
> — scheda `US-01` in `docs/requirements.md` §5 (testo invariato).

### 1.1 Perimetro di US-01 (handoff umano 2026-12-17, aggiornato con risposte stakeholder D1–D7 e decisioni sulle residue D2-R/D3-R/D4-R/D6-R)

Dentro il perimetro:

- login cittadino con email/password e con Google (account già registrato);
- registrazione Google del cittadino **con password locale obbligatoria già
  alla creazione** (FU-01 anticipato in US-01 per decisione D2-R; `CH-ACC-19`,
  §7): i nuovi account Google creati in US-01 dispongono subito di password
  locale — deviazione esplicita rispetto alla decisione 2 dell'handoff
  2026-12-17, che relegava FU-01 a follow-up US-02 separato, da registrare con
  `CH-ACC-19` al gate (vedi §1.2 riga 2, GAP-02/CLAR-06 chiusi);
- collegamento automatico Google↔account cittadino solo-password esistente,
  **solo** se l'email Google è già verificata dal provider e coincide con un
  account cittadino solo-password esistente (D3/D3-R; `CH-ACC-22`, §7, che
  registrata al gate supera il vincolo dell'intent/spec US-02 «nessun
  collegamento automatico» — §3.1 S07b, GAP-03 chiuso). Se l'account cittadino
  non esiste: accesso negato con invito alla registrazione; la creazione resta
  solo via registrazione Google (US-02, ora con password locale per D2-R),
  mai dal flusso di login (S09b);
- login negoziante, già presente da US-06, da allineare al meccanismo di
  autenticazione/autorizzazione comune;
- login operatore da superficie separata e cambio password dell'operatore;
- ruoli e autorizzazione per ruolo; sessione con scadenza di 1 ora; errori
  generici che non rivelano quale dato sia errato, **salvo** il messaggio
  distinto per il login cittadino con account `in_attesa` (D6, §3.1 S06b) o
  `sospeso` (D6-R, §3.1 S06c), con codici stabili dedicati (`CH-ACC-23`);
- cambio password con password attuale e reset tramite link monouso;
- invalidazione dei token già emessi a seguito di cambio/reset password, con
  **nuova sessione automatica** subito dopo un cambio riuscito (D5);
- tabella `operatore` dedicata (singleton), seed demo versionato con il
  segnaposto documentato non reale `operatore@qualit.local` (placeholder che
  non riceve nulla; eventuale email personale dello stakeholder solo in locale,
  fuori dal repo — D4/D4-R, `CH-ACC-17`) e provisioning manuale in produzione
  fuori dall'app, senza endpoint di creazione;
- profilo cittadino `GET/PATCH /utenti/me`: **confermato in US-01** (D1):
  consultazione e aggiornamento di tutti i campi esistenti **tranne l'email,
  che resta fissa/non modificabile**, secondo i dati di `MU-Fig.4`; i nuovi AC
  richiedono la change `CH-ACC-21` (§7), con numerazione definitiva al gate.

Fuori da US-01 (decisioni ratificate, follow-up separati — §8):

- registrazione Google dei negozi (follow-up US-06, FU-02). Resta l'unico
  follow-up Google separato; FU-01 (password locale in registrazione Google
  cittadino) è **assorbito** in US-01 per D2-R (§8).

### 1.2 Decisioni ratificate recepite (handoff 2026-12-17) e risposte stakeholder D1–D7

Le decisioni seguenti sono **acquisite** (handoff) e non sono più domande
aperte. Per ciascuna è formalizzata una proposta `CH-ACC` in §7, soggetta a
gate umano. Le risposte stakeholder D1–D7 (2026-12-17, testuali in §6) sono
recepite nelle righe indicate; le decisioni umane sulle residue D2-R/D3-R/
D4-R/D6-R (registrate in §6) chiudono le ambiguità residue — GAP-02/03/04 e
CLAR-02/06 sono chiusi (§4–§5).

| # | Decisione | Effetto sul refinement |
| :--- | :--- | :--- |
| 1 | Google ammesso anche in registrazione negozio, ma come change separata con follow-up US-06; non entra in US-01. | Google resta solo cittadino in US-01 (scenario AC-US01-04); registrazione negozio invariata. Chiude la domanda 1 dell'intent. |
| 2 | Per l'account Google la password è obbligatoria già in registrazione Google. **Risposta D2:** «Un cittadino solo-Google deve comunque creare una password locale alla creazione dell'account.» **Decisione umana D2-R:** D2 intende **anticipare FU-01 dentro US-01** — la password locale è obbligatoria già in registrazione Google del cittadino nel perimetro US-01. | **Deviazione esplicita dalla decisione 2 dell'handoff** (che relegava FU-01 a follow-up US-02 separato fuori da US-01), effetto della decisione umana D2-R, da registrare con `CH-ACC-19` al gate: `CH-ACC-19` non è più un follow-up separato ma entra nel perimetro US-01 (FU-01 assorbito, §8), con impatto su contratto `POST /utenti/google`, schema `pw` (impostata alla creazione anche per gli account Google, non più `NULL` per i nuovi), seed, Flutter, test US-02 S16–S20 e OAS. GAP-02 e CLAR-06 chiusi (S07c). |
| 3 | Invalidazione di tutti i token emessi a cambio/reset password, per tutti i ruoli (cittadino, negozio, operatore). Meccanismo consigliato: token version o timestamp della password. **Aggiornamento D5:** a cambio riuscito, nuova sessione automatica. | Scenari trasversali S13/S21/S22 in §3; proposta `CH-ACC-15`. Chiude la domanda 2 dell'intent e CLAR-01. |
| 4 | Reset password: link monouso valido 1 ora, cooldown 60 s, risposta generica anche per email sconosciute, invalidazione dei token di reset precedenti. Vale per tutti i ruoli. | Scenari AC-US01-07 in §3.1; proposta `CH-ACC-16`. |
| 5 | Account operatore: tabella `operatore` dedicata, singleton, credenziali separate; seed demo + provisioning manuale in produzione; nessuna registrazione self-service. **Risposta D4:** nessuna mail di dominio esiste; per il test locale si userebbe l'email personale dello stakeholder. **Decisione umana D4-R:** nel seed demo **versionato** si usa il segnaposto documentato non reale `operatore@qualit.local` (placeholder che non riceve nulla); l'eventuale email personale resta solo in locale, fuori dal repo (seed/env locale non versionato); in produzione provisioning manuale fuori dall'app, nessun endpoint di creazione. Nessun indirizzo personale è scritto in questo file. | Scenari AC-US01-01/02/05 (S03, S16); proposta `CH-ACC-17`. GAP-04 chiuso. |
| 6 | Mockup `MU-Fig.2` (domanda 8/Q8 dell'intent): chiusa da `C-26`/Q12 del plan US-02, già allineata, nessuna rigenerazione. | Nessun lavoro mockup in US-01; proposta di registrazione `CH-ACC-20`. |

Già chiuse in precedenza e recepite per riferimento: Q3/Q4/Q5/Q7 dell'intent da
`CH-ACC-07`…`CH-ACC-13` (policy password ASVS 5.0 L2, stato account
`in_attesa`/`attivo`/`sospeso`, email simulata via outbox con cooldown di
reinvio 60 s, formato errori `{error, codice}`, Jest/Supertest + `flutter test`);
Q6 da `CH-ACC-14` (indirizzo negozio a quattro campi, geocodifica obbligatoria).

Ulteriori risposte stakeholder e decisioni sulle residue recepite in questa
revisione: **D1** (profilo cittadino in US-01, email fissa, tutti gli altri
campi aggiornabili, nuovi AC approvati dallo stakeholder — `CH-ACC-21`
attivata); **D3 + decisione D3-R** (collegamento automatico Google solo con
email Google già verificata coincidente con account cittadino solo-password
esistente; se l'account non esiste, accesso negato con invito alla
registrazione e creazione mai dal login — `CH-ACC-22`); **D6 + decisione
D6-R** (messaggio distinto per `in_attesa` e anche per `sospeso`, codici
stabili dedicati — `CH-ACC-23`); **D2 + decisione D2-R** (FU-01 anticipato in
US-01, password locale obbligatoria in registrazione Google — `CH-ACC-19`);
**D4 + decisione D4-R** (segnaposto `operatore@qualit.local` nel seed demo
versionato — `CH-ACC-17`); **D7** (restima a **5 SP**, da recepire in backlog
al gate).

### 1.3 Verifica INVEST, dipendenze e stima

| Criterio | Esito | Nota |
| :--- | :--- | :--- |
| **Independent** | Sì, con nota | Le dipendenze dichiarate in backlog, US-02 e US-06, sono entrambe **Completate** in `develop` (PR #9 e PR #11): esistono già registrazione/verifica cittadino, registrazione negozio, login negoziante con JWT da 1 ora e cambio password negozio. US-01 li estende e li allinea, non li presuppone mancanti. A valle, US-04 e US-09 dipendono da US-01. |
| **Negotiable** | Sì | Perimetro, profilo cittadino (D1), password locale in registrazione Google (D2/D2-R, FU-01 anticipato), collegamento automatico condizionato (D3/D3-R), email operatore segnaposto (D4/D4-R), sessione post-cambio (D5), messaggi distinti `in_attesa`/`sospeso` (D6/D6-R) e stima (D7) sono tutti chiusi dalle risposte stakeholder e dalle decisioni sulle residue: nessuna domanda bloccante resta aperta. Restano solo i chiarimenti non bloccanti CLAR-03/04/05, rimandati alla spec. |
| **Valuable** | Sì | Sblocca ogni funzionalità riservata per ruolo (prenotazioni, area business, moderazione US-10) e chiude il percorso account iniziato con US-02/US-06. |
| **Estimable** | Sì — **5 SP** (D7) | Restima stakeholder a **5 SP** (in luogo dei 3 SP in `docs/backlog.md`), da recepire in backlog al gate (il backlog non è modificato da questo refinement). Lo scope confermato include il profilo cittadino (D1), FU-01 anticipato (D2-R) e tre superfici (Flutter, web business, pannello operatore) più backend/schema/OAS/test. |
| **Small** | Parziale | Come le US-02/US-06, US-01 è una storia verticale multi-superficie: non è atomica. La stima è stata portata a 5 SP (D7); nessuno split è deciso in questo refinement. |
| **Testable** | Sì | Ogni AC esistente e i nuovi AC provvisori del profilo hanno scenari in §3 verificabili con Jest/Supertest (backend), `flutter test` (mobile) e gate `design:check` + `build` (web, nessun test runner Vue — come da intent), inclusi gli edge prima residui: registrazione Google con password locale (S07c), collegamento automatico condizionato e diniego se l'account non esiste (S07b/S09b), messaggi distinti `in_attesa`/`sospeso` (S06b/S06c). |

**Dipendenze:** US-02 (Completata) fornisce account cittadino, stato
`attivo`/`in_attesa`, hash `scrypt` parametrico (D2/`CH-ACC-07`), registrazione
Google (oggi con `pw = NULL` ammessa per i soli-Google sul contratto corrente —
US-01 la porta a password locale obbligatoria alla creazione, `CH-ACC-19`),
outbox email e formato errori `{error, codice}`.
US-06 (Completata) fornisce account negozio con `stato_account = 'attivo'`,
login JWT negoziante (1 h) e cambio password negozio. Entrambe le dipendenze
sono quindi **chiuse**; US-01 deve allinearle (middleware comune per tutti i
ruoli, invalidazione token anche su `POST /negozi/me/password` esistente).

---

## 2. Criteri di accettazione esistenti

Testi invariati da `docs/requirements.md` §5 (nessun ID rinominato o inventato):

- `AC-US01-01`: L'utente inserisce le proprie credenziali per accedere al sistema.
- `AC-US01-02`: A seguito dell'autenticazione riuscita, il sistema abilita l'accesso alle funzionalità previste per il ruolo dell'account (cittadino, negoziante o operatore).
- `AC-US01-03`: In caso di credenziali errate, il sistema mostra un messaggio di errore e blocca l'accesso, chiedendo un nuovo inserimento delle credenziali.
- `AC-US01-04`: Per gli account cittadino, l'utente può autenticarsi anche tramite la propria identità Google.
- `AC-US01-05`: Le pagine di accesso e le schermate riservate sono separate per tipologia di account; l'accesso a una funzionalità riservata a un ruolo diverso da quello autenticato è negato.
- `AC-US01-06`: L'utente autenticato può cambiare la propria password inserendo quella attuale.
- `AC-US01-07`: L'utente che ha smarrito la password può reimpostarla tramite un link monouso inviato all'indirizzo email associato.

Nuovi AC per il profilo cittadino (D1): proposti in §3.2 con identificativi
provvisori `AC-US01-08`… La numerazione definitiva è assegnata/ratificata al
gate in `docs/requirements.md` (procedura `CH-ACC-21`); gli identificativi
provvisori qui usati **non** sono ID normativi già registrati.

---

## 3. Scenari utente (Given-When-Then, senza HTTP)

Gli identificativi `S01`… sono locali a questo refinement. Ogni scenario cita
gli AC coperti. I comportamenti decisi ma non letteralmente enunciati negli AC
(invalidazione token, reset per tutti i ruoli, account operatore) sono marcati
come copertura aggiuntiva e rinviati alle proposte `CH-ACC` in §7.

### 3.1 Scenari per AC

#### AC-US01-01 — Accesso con le proprie credenziali

**S01 — Login cittadino con email e password**
**AC:** `AC-US01-01`, `AC-US01-02`
- **Dato** un account cittadino attivo registrato con email e password
- **Quando** inserisco email e password corrette nella superficie di accesso cittadino
- **Allora** entro nell'area riservata ai cittadini
- **E** la sessione ha una scadenza di 1 ora

**S02 — Login negoziante con email e password**
**AC:** `AC-US01-01`, `AC-US01-02`
- **Dato** un negozio registrato e attivo (contratto già fornito da US-06)
- **Quando** inserisco email e password corrette nella superficie di accesso business
- **Allora** entro nell'area riservata ai negozianti con gli stessi effetti del login già esistente, allineato al meccanismo comune di autenticazione

**S03 — Login operatore con l'account unico condiviso**
**AC:** `AC-US01-01`, `AC-US01-02` *(decisione 5; `CH-ACC-06` esistente, proposta `CH-ACC-17`; risposte D4/D4-R)*
- **Dato** l'unico account operatore esistente (seed demo versionato con il segnaposto documentato non reale `operatore@qualit.local`, che non riceve nulla; l'eventuale email personale dello stakeholder resta solo in locale, fuori dal repo, in seed/env non versionato — provisioning manuale in produzione fuori dall'app)
- **Quando** inserisco le sue credenziali nella superficie di accesso operatore separata
- **Allora** entro nell'area riservata all'operatore
- **E** non esiste alcuna possibilità di registrare un secondo account operatore
- **E** non esiste alcun endpoint/applicazione di creazione di account operatore (provisioning manuale fuori dall'app)

**S04 — Stessa email, credenziali indipendenti per ruolo**
**AC:** `AC-US01-01`, `AC-US01-02`, `AC-US01-05` (`RF1`)
- **Dato** la stessa email associata sia a un account cittadino sia a un account negozio, con password diverse
- **Quando** accedo come cittadino dalla superficie mobile e, separatamente, come negoziante dalla superficie business
- **Allora** entrambe le sessioni sono valide e indipendenti
- **E** nessuna delle due credenziali abilita l'accesso all'area dell'altro ruolo

#### AC-US01-03 — Credenziali errate, errore generico (eccezioni: messaggio distinto per `in_attesa`, D6, e per `sospeso`, D6-R)

**S05 — Password errata**
**AC:** `AC-US01-03`
- **Dato** un account registrato valido in una qualsiasi delle tre superfici
- **Quando** inserisco la password sbagliata
- **Allora** l'accesso è bloccato e vedo un messaggio di errore generico, che chiede un nuovo inserimento senza indicare quale dato sia errato

**S06 — Email sconosciuta e account non attivo (escluse le eccezioni `in_attesa`/`sospeso`): stesso esito osservabile**
**AC:** `AC-US01-03`
- **Dato** un'email mai registrata per quel ruolo, oppure un account non attivo diverso dai casi `in_attesa` (S06b) e `sospeso` (S06c)
- **Quando** tento l'accesso da quella superficie
- **Allora** ricevo lo stesso messaggio generico di S05 e nessun accesso è consentito
- **E** il messaggio non rivela se l'email esista, se la password sia errata o quale sia lo stato dell'account

**S06b — Login cittadino `in_attesa`: messaggio distinto con reinvio verifica**
**AC:** `AC-US01-03` *(decisione D6; allineamento alla spec US-02 S15; proposta di clarification `CH-ACC-23`)*
- **Dato** un account cittadino registrato con email/password, ancora in stato `in_attesa` (email non confermata)
- **Quando** tento l'accesso con le credenziali corrette prima della conferma dell'email
- **Allora** l'accesso è negato con un **messaggio distinto** dagli altri errori di autenticazione, che indica che l'email deve essere confermata
- **E** posso richiedere il reinvio del link di verifica secondo la spec US-02 (S15, cooldown di reinvio vigente)
- **E** nessuna sessione è creata finché l'account non è `attivo`

**S06c — Login cittadino `sospeso`: messaggio distinto**
**AC:** `AC-US01-03` *(decisione D6-R, allineata a S06b; proposta di clarification `CH-ACC-23` estesa anche a `sospeso`)*
- **Dato** un account cittadino esistente in stato `sospeso`
- **Quando** tento l'accesso con le credenziali corrette
- **Allora** l'accesso è negato con un **messaggio distinto** dagli altri errori di autenticazione, allineato a quello del caso `in_attesa` (S06b), con codice stabile dedicato nel contratto
- **E** nessuna sessione è creata e non è offerto alcun flusso self-service di riattivazione in questa epica (sospensione/riattivazione restano di US-10, `CH-ACC-09`)

> Regole adottate (D6 + D6-R): per il cittadino `in_attesa` vale il messaggio
> distinto con possibilità di reinvio verifica (S06b) e per il cittadino
> `sospeso` vale un messaggio distinto allineato a quello di `in_attesa`
> (S06c), entrambi in deroga mirata al principio generale del messaggio
> generico di `AC-US01-03` (S05/S06). Allineamento necessario di comportamento
> e codici stabili dedicati del contratto (`CH-ACC-11`, `CH-ACC-23`) —
> incluso il login negoziante US-06 per gli account non attivi — con impatto
> su OAS e test.

#### AC-US01-04 — Accesso cittadino con Google

**S07 — Login Google di un cittadino già registrato con Google**
**AC:** `AC-US01-04`, `AC-US01-02` (`CH-ACC-02`; decisione D2-R/`CH-ACC-19` per la password locale alla registrazione Google)
- **Dato** un account cittadino creato tramite registrazione Google (email già verificata dal provider; in US-01 l'account dispone anche di una password locale impostata alla creazione, S07c)
- **Quando** accedo con la mia identità Google dalla superficie cittadino, senza inserire la password locale
- **Allora** entro nell'area riservata ai cittadini, senza verifica email aggiuntiva

**S07b — Login Google con collegamento automatico condizionato a un account cittadino solo-password esistente** *(D3 + decisione D3-R; proposta `CH-ACC-22`)*
**AC:** `AC-US01-04`, `AC-US01-02`
- **Dato** un'identità Google valida **la cui email è già verificata dal provider** e coincide con quella di un account cittadino solo-password esistente
- **Quando** accedo con Google dalla superficie cittadino
- **Allora** avviene il collegamento automatico tra l'identità Google e l'account cittadino esistente ed entro nell'area riservata ai cittadini su quell'account
- **E** il collegamento avviene **solo** in questa condizione: email Google già verificata coincidente con account cittadino solo-password esistente; fuori da questa condizione il collegamento non avviene (per l'account inesistente vedi S09b; per identità non valida/non verificata vedi S08)

**S07c — Registrazione Google con password locale obbligatoria e successivi cambio/reset locali** *(decisione D2-R: FU-01 anticipato in US-01; `CH-ACC-19`)*
**AC:** `AC-US01-04`, `AC-US01-06`, `AC-US01-07`
- **Dato** un cittadino che si registra con Google in US-01
- **Quando** completo la registrazione Google impostando anche una password locale alla creazione dell'account
- **Allora** l'account cittadino è creato con email già verificata dal provider **e** password locale impostata (hash, policy vigente)
- **E** successivamente posso cambiare la password locale con quella attuale (S13) e reimpostarla tramite link monouso (S16–S18) come gli altri account cittadini
- **E** il login Google successivo resta ammesso allo stesso account (S07)

**S08 — Identità Google non valida**
**AC:** `AC-US01-04`, `AC-US01-03`
- **Dato** un'identità Google non valida, scaduta o con email non verificata dal provider
- **Quando** tento l'accesso Google come cittadino
- **Allora** l'accesso è negato con un messaggio generico e nessuna sessione viene creata

**S09 — Google non è un accesso per gli altri ruoli**
**AC:** `AC-US01-04`, `AC-US01-05`
- **Dato** un'identità Google valida
- **Quando** tento di usarla per entrare nell'area business o nell'area operatore
- **Allora** l'accesso è negato: Google in US-01 vale solo per i cittadini (registrazione Google dei negozi è follow-up US-06, decisione 1)

**S09b — Login Google con account cittadino inesistente: accesso negato** *(decisione D3-R)*
**AC:** `AC-US01-04`
- **Dato** un'identità Google valida la cui email non corrisponde ad alcun account cittadino esistente
- **Quando** tento l'accesso Google dalla superficie cittadino (senza passare dalla registrazione Google di US-02)
- **Allora** l'accesso è negato con invito alla registrazione
- **E** nessun account viene creato né collegato dal flusso di login: la creazione resta solo via registrazione Google (US-02, in US-01 ora con password locale obbligatoria alla creazione per D2-R/S07c)

> Le risposte D3/D3-R superano — con la proposta `CH-ACC-22` (§7), registrata
> al gate — il vincolo dell'intent (§Vincoli, Google: «nessun collegamento
> automatico a un account locale esistente con la stessa email») e della spec
> US-02 §3.3 per la registrazione. Il superamento non è applicato qui a
> `docs/requirements.md`, intent o spec US-02. Condizione del collegamento ed
> esito per account inesistente sono fissate da D3-R (S07b/S09b); GAP-03 chiuso.

#### AC-US01-05 — Separazione superfici e autorizzazione per ruolo

**S10 — Ruolo diverso dall'area richiesta: accesso negato**
**AC:** `AC-US01-05`, `AC-US01-02`
- **Dato** una sessione valida di un ruolo (per esempio cittadino)
- **Quando** tento di accedere a una funzionalità riservata a un altro ruolo (per esempio area business o pannello operatore)
- **Allora** l'accesso è negato e resto nel perimetro del mio ruolo

**S11 — Nessuna sessione: accesso negato**
**AC:** `AC-US01-05`
- **Dato** nessun accesso effettuato
- **Quando** tento di aprire una schermata riservata di uno qualsiasi dei tre ruoli
- **Allora** mi viene richiesto di autenticarmi sulla superficie corrispondente a quel ruolo

**S12 — Il ruolo deriva dalla superficie usata**
**AC:** `AC-US01-05` (`CH-ACC-01`)
- **Dato** credenziali valide per più di un ruolo con la stessa email (S04)
- **Quando** accedo dall'app mobile cittadino, dalla web business o dal pannello operatore
- **Allora** il ruolo ottenuto è quello della superficie utilizzata, senza dover scegliere il ruolo in modo ambiguo nello stesso form

#### AC-US01-06 — Cambio password con password attuale

**S13 — Cambio password riuscito (tutti i ruoli), con nuova sessione automatica**
**AC:** `AC-US01-06` *(decisione 3; policy `CH-ACC-07`; risposta D5: «Nuova sessione automatica»)*
- **Dato** un utente autenticato (cittadino, negoziante o operatore) che conosce la propria password attuale
- **Quando** inserisco la password attuale e una nuova password conforme alla policy vigente
- **Allora** la password è aggiornata: la nuova password consente l'accesso successivo e quella precedente no
- **E** ricevo automaticamente una nuova sessione valida, senza dover rifare il login con la nuova password
- **E** le sessioni emesse prima del cambio, incluso il token usato per effettuare il cambio, non sono più utilizzabili (S21)

**S14 — Cambio password rifiutato**
**AC:** `AC-US01-06`, `AC-US01-03`
- **Dato** un utente autenticato
- **Quando** inserisco una password attuale errata, oppure una nuova password fuori policy (troppo corta/lunga o comune)
- **Allora** il cambio è rifiutato, la password resta invariata e il motivo indicato non rivela dati oltre quelli necessari alla correzione

**S15 — Cambio password senza sessione**
**AC:** `AC-US01-06`, `AC-US01-05`
- **Dato** nessun accesso effettuato
- **Quando** tento di cambiare la password
- **Allora** l'operazione è negata e mi viene richiesto di autenticarmi

> Per gli account creati con Google in US-01 la password locale è obbligatoria
> già alla creazione (D2-R/`CH-ACC-19`, FU-01 anticipato): il cambio con
> password attuale si applica come per gli altri account cittadini (S07c/S13).

#### AC-US01-07 — Reset password tramite link monouso

**S16 — Richiesta di reset per un'email registrata**
**AC:** `AC-US01-07` *(decisioni 4; estensione a tutti i ruoli in `CH-ACC-16`; per l'operatore vale la regola D4/D4-R: indirizzo della riga operatore = segnaposto `operatore@qualit.local` nel seed demo versionato — in sviluppo invio simulato via outbox e nulla è ricevuto; eventuale email personale solo in locale non versionata)*
- **Dato** un account attivo con un'email associata, in una qualsiasi delle tre superfici
- **Quando** richiedo la reimpostazione della password dimenticata
- **Allora** ricevo una conferma generica di presa in carico e un link di reimpostazione monouso viene inviato all'email associata, valido 1 ora

**S17 — Reset per email sconosciuta: stessa conferma generica**
**AC:** `AC-US01-07`, `AC-US01-03` *(decisione 4)*
- **Dato** un'email non registrata per quella superficie
- **Quando** richiedo la reimpostazione
- **Allora** ricevo la stessa conferma generica di S16, nessun link viene inviato e non è possibile distinguere se l'account esista

**S18 — Uso del link entro la validità**
**AC:** `AC-US01-07`
- **Dato** un link di reimpostazione ricevuto e non ancora usato, entro 1 ora
- **Quando** impongo una nuova password conforme alla policy tramite quel link
- **Allora** la password è aggiornata e posso accedere con la nuova; il link non è più utilizzabile

**S19 — Link scaduto, già usato o sostituito**
**AC:** `AC-US01-07` *(decisione 4: una nuova richiesta invalida i link precedenti)*
- **Dato** un link scaduto oltre 1 ora, già usato, oppure sostituito da una richiesta successiva valida
- **Quando** tento di usarlo per reimpostare la password
- **Allora** l'operazione è rifiutata con un messaggio generico e la password resta invariata

**S20 — Cooldown tra richieste di reset**
**AC:** `AC-US01-07` *(decisione 4: cooldown 60 s)*
- **Dato** una richiesta di reset appena effettuata per la stessa email
- **Quando** ne richiedo una seconda entro 60 secondi
- **Allora** la seconda richiesta è rinviata con l'indicazione di riprovare più tardi, senza rivelare se l'account esista

> Cosa accade al primo link mentre vige il cooldown è lasciato alla spec
> (CLAR-04): default atteso, primo link ancora valido finché non viene
> sostituito da una richiesta ammessa.

### 3.2 Profilo cittadino in US-01 (confermato da D1; nuovi AC provvisori, `CH-ACC-21`)

Risposta D1: il profilo cittadino rientra in US-01; i campi aggiornabili sono
tutti quelli esistenti che non sono l'email; l'email rimane fissa per
l'account; il cambiamento è approvato dallo stakeholder con nuovi AC. La
proposta condizionata `CH-ACC-21` è pertanto **attivata** (è un cambiamento
approvato dallo stakeholder, da registrare in `docs/requirements.md` §8 solo
al gate). Gli identificativi seguenti sono **provvisori** (`AC-US01-08`…):
la numerazione definitiva è assegnata/ratificata al gate in
`docs/requirements.md` — non sono ID normativi già registrati. I campi
aggiornabili sono quelli esistenti secondo i dati attuali e `MU-Fig.4`
(nome, cognome, telefono, indirizzo, foto e preferenze di notifica; l'elenco
esatto per colonna/schermata è demandato alla spec sulla base dei dati
esistenti, senza inventare campi nuovi).

**SP01 — Consultazione del proprio profilo cittadino** *(nuovo AC provvisorio `AC-US01-08`)*
- **Dato** un cittadino autenticato con account attivo
- **Quando** consulto il mio profilo (`MU-Fig.4`)
- **Allora** vedo i miei dati correnti, inclusa l'email associata all'account

**SP02 — Modifica dei campi aggiornabili del profilo (email esclusa)** *(nuovo AC provvisorio `AC-US01-09`)*
- **Dato** un cittadino autenticato con account attivo
- **Quando** modifico uno o più campi aggiornabili esistenti diversi dall'email (per esempio nome, cognome, telefono, indirizzo e le altre informazioni previste da `MU-Fig.4`/dati esistenti) e salvo
- **Allora** le modifiche sono salvate e rileggibili alla successiva consultazione del profilo
- **E** l'email dell'account resta invariata

**SP03 — Email non modificabile** *(nuovo AC provvisorio `AC-US01-10`)*
- **Dato** un cittadino autenticato con account attivo
- **Quando** tento di modificare l'email del mio profilo
- **Allora** la modifica dell'email è rifiutata/ignorata: l'email resta fissa per l'account e gli altri campi eventualmente aggiornabili non risultano compromessi
- **E** non avviene alcuna riverifica dell'email, perché l'email non è modificabile in US-01 (D1)

**SP04 — Profilo cittadino riservato al ruolo cittadino** *(nuovo AC provvisorio `AC-US01-11`; `AC-US01-02`, `AC-US01-05`)*
- **Dato** una sessione valida di un altro ruolo (negozio/operatore), oppure nessun accesso effettuato
- **Quando** tento di consultare o modificare il profilo cittadino
- **Allora** l'accesso è negato (per il caso senza sessione: mi viene richiesto di autenticarmi come cittadino)

Impatto da recepire in spec (nota per `CH-ACC-21`): contratto con consultazione
e aggiornamento del profilo del cittadino autenticato (`GET/PATCH /utenti/me`),
schermata Flutter `MU-Fig.4` collegata, validazione dei campi aggiornabili,
email fissa esclusa dall'aggiornamento, e test Jest/Supertest + `flutter test`
per SP01–SP04. Nessun endpoint di questo tipo esiste oggi nel contratto:
l'aggiunta è interamente a carico di questa change, approvata al gate.

### 3.3 Scenari trasversali decisi (copertura aggiuntiva dei medesimi AC)

**S21 — Invalidazione dei token emessi prima di un cambio password, con nuova sessione automatica**
**AC:** `AC-US01-06`, `AC-US01-02` *(decisione 3, `CH-ACC-15`; risposta D5)*
- **Dato** una o più sessioni aperte emesse prima del cambio password, per lo stesso account e ruolo, inclusa la sessione usata per effettuare il cambio
- **Quando** il cambio password riesce (S13)
- **Allora** le sessioni emesse prima del cambio non sono più utilizzabili per le funzionalità riservate
- **E** ricevo automaticamente una nuova sessione valida (nuova sessione automatica, D5), senza re-login obbligatorio con la nuova password

**S22 — Invalidazione dei token emessi prima di un reset password**
**AC:** `AC-US01-07`, `AC-US01-02` *(decisioni 3 e 4, `CH-ACC-15`/`CH-ACC-16`)*
- **Dato** una o più sessioni aperte emesse prima della reimpostazione
- **Quando** la password viene reimpostata tramite link (S18)
- **Allora** le sessioni precedenti non sono più utilizzabili e l'accesso richiede la nuova password
- **E** dopo il reset non avviene auto-login: accedo con la nuova password (S18)

**S23 — Sessione scaduta**
**AC:** `AC-US01-01`, `AC-US01-05`
- **Dato** una sessione emessa più di 1 ora prima
- **Quando** tento di proseguire in un'area riservata
- **Allora** l'accesso è negato come da sessione non valida e mi viene richiesto un nuovo accesso sulla superficie del mio ruolo

**S24 — Le credenziali non sono mai esposte**
**AC:** `AC-US01-01`, `AC-US01-03`, `AC-US01-06`, `AC-US01-07` (`RNF5`, `RNF12`)
- **Dato** qualsiasi login, cambio o reset riusciti o falliti
- **Quando** esamino messaggi mostrati, risposte e registri applicativi
- **Allora** password in chiaro, hash e token di sessione/reset non compaiono mai; nel database le password sono solo hash e i token di reset/email sono conservati solo come impronta

> Deciso (D5/CLAR-01 chiuso): dopo un cambio password riuscito il client
> riceve una nuova sessione automatica (S13/S21); i token precedenti restano
> invalidati. Dopo un reset da link resta escluso l'auto-login (S18/S22).

---

## 4. GAP — informazione mancante

1. **GAP-01 — Profilo cittadino (`GET/PATCH /utenti/me`) in US-01.** [CHIUSO da D1]
   Risposta stakeholder: il profilo rientra in US-01; aggiornabili tutti i
   campi esistenti tranne l'email, che rimane fissa; cambiamento approvato con
   nuovi AC. Effetti: perimetro confermato (§1.1, §3.2 SP01–SP04, AC provvisori
   `AC-US01-08`…), proposta `CH-ACC-21` attivata (§7), impatto su OAS
   (`GET/PATCH /utenti/me`), Flutter (`MU-Fig.4`) e test. La numerazione
   definitiva dei nuovi AC è ratificata al gate in `docs/requirements.md`.

2. **GAP-02 — Account cittadino solo-Google e password locale in US-01.** [CHIUSO da D2 + decisione D2-R]
   Risposta stakeholder (D2): «Un cittadino solo-Google deve comunque creare
   una password locale alla creazione dell'account.»
   **Decisione umana D2-R:** la risposta D2 intende **anticipare FU-01 dentro
   US-01** — la password locale è obbligatoria già in registrazione Google del
   cittadino nel perimetro US-01. È una **deviazione esplicita** rispetto alla
   decisione 2 dell'handoff 2026-12-17 (che relegava FU-01 a follow-up US-02
   separato), effetto della decisione D2-R da registrare con `CH-ACC-19` al
   gate. Effetti: perimetro aggiornato (§1.1–§1.2), `CH-ACC-19` entra in US-01
   (§7), FU-01 assorbito (§8), scenario S07c riscritto (account Google creato
   in US-01 dispone già di password locale; cambio/reset locali applicabili;
   login Google successivo ammesso). Impatto recepito in spec: contratto
   `POST /utenti/google`, schema `pw` impostata alla creazione anche per gli
   account Google, seed, Flutter, test US-02 S16–S20, OAS.

3. **GAP-03 — Login Google fuori dal caso già registrato con Google / collegamento automatico.** [CHIUSO da D3 + decisione D3-R]
   Risposta stakeholder (D3): «Può avvenire un collegamento automatico.»
   **Decisione umana D3-R (collegamento condizionato):** il collegamento
   automatico (`CH-ACC-22`) avviene **solo** se l'email Google è già verificata
   dal provider e coincide con un account cittadino solo-password esistente
   (S07b). Se l'account cittadino non esiste: accesso negato con invito alla
   registrazione; la creazione resta solo via registrazione Google (US-02, ora
   con password locale per D2-R), mai dal flusso di login (S09b). Il vincolo
   dell'intent/spec US-02 «nessun collegamento automatico a un account locale
   esistente» è superato dalla proposta `CH-ACC-22` (§7), da registrare al gate
   (ID impattati e impatto su registrazione/login Google, schema e test US-02
   in §7). Scenari Google aggiornati con esito fissato (S07b/S09b).

4. **GAP-04 — Account operatore: email per il reset e provisioning in produzione.** [CHIUSO da D4 + decisione D4-R]
   Risposta stakeholder (D4): idealmente servirebbe una mail di dominio, ma
   non esiste; per il test locale si userebbe l'email personale dello
   stakeholder.
   **Decisione umana D4-R (segnaposto in repo, personale solo locale):** nel
   seed demo **versionato** si usa il segnaposto documentato non reale
   `operatore@qualit.local` (placeholder che non riceve nulla, non è una mail
   di dominio reale); l'eventuale email personale dello stakeholder resta solo
   in locale, fuori dal repo (seed/env locale non versionato) — **nessun
   indirizzo personale è scritto in questo file**. In produzione: provisioning
   manuale fuori dall'app, nessun endpoint di creazione; reset operatore verso
   l'indirizzo della riga, con invio simulato via outbox in sviluppo
   (`CH-ACC-10`). La tabella `operatore` è singleton con credenziali separate;
   scenari operatore aggiornati (S03, S16); proposta `CH-ACC-17` (§7).

5. **GAP-05 — Stima e dimensione (INVEST).** [CHIUSO da D7]
   Risposta stakeholder: restima a **5 SP**. La stima di 5 SP è registrata come
   decisione stakeholder da recepire in `docs/backlog.md` al gate (il backlog
   non è modificato da questo refinement); §1.3 INVEST e la DoR sono aggiornati
   di conseguenza. La voce backlog attuale (3 SP) va riallineata al gate
   (FU-03, §8).

---

## 5. CLAR — punti ambigui o in conflitto

1. **CLAR-01 — Sessione subito dopo un cambio password riuscito.** [CHIUSO da D5]
   Decisione stakeholder: «Nuova sessione automatica». Dopo un cambio riuscito
   il client riceve una nuova sessione automatica; i token precedenti restano
   invalidati (S21). Aggiornati S13/S21 e How to Demo. Resta escluso
   l'auto-login dopo un reset da link (S18/S22).

2. **CLAR-02 — Login cittadino non attivo vs messaggio generico.** [CHIUSO da D6 per `in_attesa` e da decisione D6-R per `sospeso`]
   Decisione stakeholder per `in_attesa`: «Messaggio distinto». Regola adottata:
   messaggio distinto per il cittadino `in_attesa` con possibile reinvio del
   link di verifica (S06b, spec US-02 S15), in deroga mirata al messaggio
   generico di S06/`AC-US01-03`; gli altri casi (email sconosciuta, password
   errata) restano sul messaggio generico.
   **Decisione umana D6-R (`sospeso` con messaggio distinto):** anche per un
   login cittadino con account `sospeso` vale un messaggio distinto, allineato
   a quello di `in_attesa` (S06c), con codici stabili dedicati nel contratto;
   nessun flusso self-service di riattivazione in questa epica (`CH-ACC-09`).
   Impatto: enumerazione degli account, UX di conferma email, codici errore
   stabili del contratto (`CH-ACC-11`) e allineamento con il login negoziante
   US-06 per gli account non attivi, con impatto su OAS/test. Proposta di
   clarification in §7: `CH-ACC-23` (estesa anche al caso `sospeso`).

3. **CLAR-03 — Superficie operatore separata e `MU-Fig.25`.** [non bloccante se chiarita in spec; invariato — nessuna risposta stakeholder]
   `RF2`/`CH-ACC-01` chiedono superfici di accesso separate per ruolo, ma
   `MU-Fig.25` mostra un'unica schermata di login per negozianti e operatore.
   *Impatto:* AC-US01-05, revisione mockup (`MOCKUP-REVIEW.md`), routing web.
   **Decisione richiesta (proposta non assunta):** separazione per percorso/
   pagina dedicata all'operatore (stesso componente visivo, superficie distinta),
   coerente con la separazione già realizzata per il login negoziante?

4. **CLAR-04 — Effetti collaterali del cooldown di reset.** [non bloccante, da fissare in spec; invariato — nessuna risposta stakeholder]
   La decisione 4 fissa il cooldown di 60 s, ma non dice se durante il
   cooldown il link precedentemente emesso resti valido (atteso: sì, finché
   una nuova richiesta ammessa non lo sostituisce, come per il reinvio di
   verifica US-02 con `CH-ACC-08`) né se il reset sia ammesso per account
   non attivi. È un dettaglio osservabile da chiudere in spec con i test di
   S19/S20, senza nuova decisione di dominio se si conferma il default sopra.

5. **CLAR-05 — Compatibilità dei token negoziante già emessi.** [tecnico, per la spec; invariato — nessuna risposta stakeholder]
   Il meccanismo di invalidazione (token version vs timestamp di cambio
   password) e i claim sono decisione di spec, ma va fissato che i token
   negoziante già emessi (senza claim di versione) scadono entro 1 ora:
   accettarli fino a scadenza naturale oppure invalidarli al rilascio?
   *Impatto:* middleware comune, migrazione schema, test US-06 esistenti.
   La scelta non cambia gli scenari S21–S23, solo la finestra transitoria.

6. **CLAR-06 — Perimetro della password locale per i cittadini solo-Google (conflitto D2 vs decisione 2/FU-01).** [CHIUSO da decisione D2-R]
   La risposta D2 («Un cittadino solo-Google deve comunque creare una password
   locale alla creazione dell'account») era leggibile in due modi: (a)
   anticipazione in US-01 di FU-01/`CH-ACC-19` oppure (b) conferma del follow-up
   US-02 separato.
   **Decisione umana D2-R:** vale la lettura (a) — FU-01 è **anticipato dentro
   US-01**: la password locale è obbligatoria già in registrazione Google del
   cittadino nel perimetro US-01 (S07c), con aggiornamento di perimetro,
   `CH-ACC-19` (non più follow-up separato) e FU-01 (assorbito, §8), contratto
   di registrazione Google US-02, schema `pw`, seed, Flutter, test US-02
   S16–S20 e OAS. È una deviazione esplicita dalla decisione 2 dell'handoff
   2026-12-17, effetto della decisione D2-R da registrare con `CH-ACC-19` al
   gate. Nessun residuo su questo punto.

---

## 6. Domande aperte

Le risposte testuali dello stakeholder (2026-12-17) e le decisioni umane sulle
domande residue D2-R/D3-R/D4-R/D6-R sono registrate sotto ciascuna domanda:
**nessuna domanda aperta bloccante resta** — D1–D7 e le residue sono tutte
chiuse. Lo `Stato` resta `bozza`: il passaggio ad `approvato` è solo
dell'umano con `/gate`. Restano aperti solo CLAR-03/04/05 (§5), non bloccanti
per il refinement e rimandati alla spec.

- **D1 (GAP-01) — Profilo cittadino in US-01?** [CHIUSO]
  Domanda originaria: il profilo cittadino (`GET/PATCH /utenti/me`, `MU-Fig.4`)
  entra in US-01? Se sì: quali campi aggiornabili, email modificabile con
  riverifica?, e si approva la change con nuovi AC (`CH-ACC-21`)? Se no:
  quale contenitore lo traccia?
  **Risposta stakeholder (testuale):** «Il profilo cittadino rientra in US-01.
  I campi aggiornabili sono tutti quelli che non sono l'email, che rimane fissa
  per l'account. Si approva il cambiamento con nuovi AC.»
  *Esito:* profilo in US-01; email fissa non modificabile (nessuna riverifica);
  tutti gli altri campi esistenti aggiornabili secondo `MU-Fig.4`/dati esistenti;
  `CH-ACC-21` attivata (§7), nuovi AC provvisori `AC-US01-08`… con numerazione
  definitiva al gate. Nessuna domanda residua su D1.

- **D2 (GAP-02) — Password locale per i cittadini solo-Google.** [CHIUSO — decisione D2-R]
  Domanda originaria: per un cittadino solo-Google senza password locale, US-01
  esclude cambio/reset locale, oppure il reset può creare la password locale
  (con successivo login Google ancora ammesso)? Domanda residua D2-R: D2
  anticipa FU-01 in US-01 o resta un follow-up US-02 separato?
  **Risposta stakeholder (testuale):** «Un cittadino solo-Google deve comunque
  creare una password locale alla creazione dell'account.»
  **Decisione umana D2-R (registrata):** la risposta D2 intende **anticipare
  FU-01 dentro US-01**: la password locale è obbligatoria già in registrazione
  Google del cittadino nel perimetro US-01. Deviazione esplicita dalla
  decisione 2 dell'handoff 2026-12-17 (follow-up separato), effetto della
  decisione D2-R da registrare con `CH-ACC-19` al gate.
  *Esito:* GAP-02 e CLAR-06 chiusi; aggiornati §1.1/§1.2, S07c (account Google
  creato in US-01 dispone già di password locale; cambio/reset locali
  applicabili; login Google successivo ammesso), `CH-ACC-19` (§7, non più
  follow-up separato) e FU-01 assorbito (§8). Nessuna domanda residua su D2.

- **D3 (GAP-03) — Collegamento automatico Google.** [CHIUSO — decisione D3-R]
  Domanda originaria: login Google con email di un account cittadino
  solo-password, o con account inesistente: accesso negato senza
  creazione/collegamento automatici (invito alla registrazione nel secondo caso)?
  Domande residue D3-R: (a) condizione del collegamento; (b) esito se
  l'account cittadino non esiste.
  **Risposta stakeholder (testuale):** «Può avvenire un collegamento automatico.»
  **Decisione umana D3-R (registrata):** il collegamento automatico avviene
  **solo** se l'email Google è già verificata dal provider e coincide con un
  account cittadino solo-password esistente. Se l'account cittadino non esiste:
  accesso negato con invito alla registrazione; la creazione resta solo via
  registrazione Google (US-02, ora con password locale per D2-R), mai dal
  flusso di login.
  *Esito:* GAP-03 chiuso; aggiornati S07b (condizionato, esito fissato) e S09b
  (negato con invito, nessuna creazione dal login) e il testo di `CH-ACC-22`
  (§7), che al gate supera il vincolo dell'intent/spec US-02. Nessuna domanda
  residua su D3.

- **D4 (GAP-04) — Email dell'account operatore.** [CHIUSO — decisione D4-R]
  Domanda originaria: quale email ha la riga `operatore` nel seed demo e in
  produzione, dove si documenta il provisioning manuale, e il reset operatore
  usa quell'indirizzo (con invio simulato in sviluppo)? Domanda residua
  operativa D4-R: valore concreto/placeholder per il seed demo e conferma del
  provisioning manuale di produzione.
  **Risposta stakeholder (testuale):** «idealmente bisognerebbe creare una mail
  di dominio, ma non esiste. Utilizzerei, a scopo di test locale, la mia mail
  personale»
  **Decisione umana D4-R (registrata):** nel seed demo **versionato** si usa un
  segnaposto documentato non reale — `operatore@qualit.local` come valore
  placeholder del seed demo (non è una mail di dominio reale e non riceve
  nulla); l'eventuale email personale dello stakeholder resta solo in locale,
  fuori dal repo (seed/env locale non versionato). In produzione: provisioning
  manuale fuori dall'app, nessun endpoint di creazione.
  *Esito:* GAP-04 chiuso; aggiornati S03/S16 e `CH-ACC-17` (§7). Nessun
  indirizzo personale è scritto in questo file. Nessuna domanda residua su D4.

- **D5 (CLAR-01) — Sessione post-cambio password.** [CHIUSO]
  Domanda originaria: dopo un cambio password riuscito: nuova sessione
  automatica o re-login obbligatorio con la nuova password?
  **Risposta stakeholder (testuale):** «Nuova sessione automatica»
  *Esito:* CLAR-01 chiuso; aggiornati S13/S21 (nuova sessione automatica, token
  precedenti invalidati) e How to Demo. Nessuna domanda residua su D5.

- **D6 (CLAR-02) — Messaggio per login cittadino `in_attesa`/`sospeso`.** [CHIUSO — decisione D6-R]
  Domanda originaria: login cittadino `in_attesa`: messaggio generico come gli
  altri errori (AC-US01-03) oppure messaggio distinto con reinvio verifica?
  Stessa regola per `sospeso`? Domanda residua D6-R: regola per `sospeso` e
  codici allineati al contratto/login negoziante US-06.
  **Risposta stakeholder (testuale):** «Messaggio distinto»
  **Decisione umana D6-R (registrata):** anche per un login cittadino con
  account `sospeso` vale un messaggio distinto, allineato a quello di
  `in_attesa`, con codici stabili dedicati nel contratto.
  *Esito:* CLAR-02 chiuso per entrambi i casi; aggiornati S06 (escluse le due
  eccezioni), S06b (`in_attesa`, reinvio verifica) e nuovo S06c (`sospeso`),
  con allineamento necessario di comportamento/codici (`CH-ACC-11`) e impatto
  su OAS/test; `CH-ACC-23` (§7) estesa anche al caso `sospeso`. Nessuna domanda
  residua su D6.

- **D7 (GAP-05) — Stima.** [CHIUSO]
  Domanda originaria: si conferma la stima di 3 SP del backlog, anche con
  l'eventuale profilo cittadino in US-01, o serve restima/split al gate?
  **Risposta stakeholder (testuale):** «restima a 5 SP»
  *Esito:* stima di US-01 portata a **5 SP** come decisione stakeholder, da
  recepire in `docs/backlog.md` al gate (FU-03); aggiornati §1.3 INVEST e DoR.
  Nessuna domanda residua su D7.

Decisioni già chiuse e **non** riaperte qui: decisioni 1–6 in §1.2 (con le
integrazioni D1–D7 e le decisioni D2-R/D3-R/D4-R/D6-R sopra);
`CH-ACC-01`…`CH-ACC-14` esistenti. **Domande residue bloccanti:** nessuna —
D2-R, D3-R, D4-R e D6-R sono chiuse. Restano aperti solo CLAR-03/04/05 (§5),
non bloccanti per il refinement e rimandati alla spec. Esito: **pronto per il
gate** (lo `Stato` resta `bozza` finché l'umano non esegue `/gate`).

---

## 7. Proposte di change `CH-ACC` (soggette a gate umano)

> **Proposte.** Numerazione da `CH-ACC-15` (successiva a `CH-ACC-14`, ultima
> registrata). Nessuna è ancora registrata in `docs/requirements.md` §8: la
> registrazione è un gate umano. Tutte richiedono impact analysis su OAS,
> schema, test e backlog esistenti.

| ID proposto | Tipo | Testo sintetico proposto | Fonte | ID impattati |
| :--- | :--- | :--- | :--- | :--- |
| `CH-ACC-15` | Requirement Change | A seguito di cambio password riuscito o di reimpostazione tramite link, tutti i token già emessi per quell'account e ruolo sono invalidati, per tutti i ruoli (cittadino, negozio, operatore). Meccanismo (token version o timestamp della password) demandato alla spec; vale anche per il cambio password negoziante già esistente da US-06. Dopo un cambio riuscito il client riceve una **nuova sessione automatica** (D5); dopo un reset da link nessun auto-login. | Handoff umano 2026-12-17, decisione 3; risposta D5 | `RF2`, `RF4`, `UC-03`, `US-01`, `AC-US01-02`, `AC-US01-06`, `AC-US01-07`; US-06 (`POST /negozi/me/password`); schema (colonna di versione/timestamp per ruolo), middleware di autenticazione, OAS, test Jest/Supertest |
| `CH-ACC-16` | Requirement Change | Il reset password avviene tramite link monouso valido 1 ora, con cooldown di 60 s tra richieste, risposta generica anche per email sconosciute (nessuna enumerazione) e invalidazione dei token di reset precedenti a ogni nuova richiesta ammessa. Vale per tutti i ruoli, non solo per il cittadino come detto in `RF4`. Token conservati solo come hash SHA-256; invio simulato via outbox in sviluppo (`CH-ACC-10`). | Handoff 2026-12-17, decisione 4 | `RF1`, `RF2`, `RF4`, `UC-03` (estensione 2), `US-01`, `AC-US01-07`, `AC-US01-03`; schema (tabella token reset per tutti i ruoli, proprietario `operatore` in outbox), OAS, Flutter, web |
| `CH-ACC-17` | Clarification | L'account operatore è modellato in una tabella dedicata `operatore`, con una sola riga (singleton) e credenziali separate dagli altri ruoli; nessuna registrazione self-service. Nel seed demo **versionato** la riga usa il segnaposto documentato non reale `operatore@qualit.local` (placeholder che non riceve nulla; non è una mail di dominio reale); l'eventuale email personale dello stakeholder resta solo in locale, fuori dal repo (seed/env locale non versionato) — nessun indirizzo personale in repo o in questo file. In produzione il provisioning è manuale fuori dall'app, senza endpoint di creazione; reset operatore verso l'indirizzo della riga (invio simulato via outbox in sviluppo). Estende `CH-ACC-06` (superficie separata, già registrata). | Handoff 2026-12-17, decisione 5; risposte D4 e decisione D4-R | `RF1`, `RF2`, `RF15`, `UC-03`, `US-01`, `AC-US01-01`, `AC-US01-02`, `AC-US01-05`, `AC-US01-07`, `MU-Fig.25`; schema/seed demo versionato (segnaposto) e locale non versionato, outbox (proprietario `operatore`), OAS (login/cambio/reset operatore), pannello web |
| `CH-ACC-18` | Requirement Change (follow-up, fuori US-01) | La registrazione e l'accesso Google sono ammessi anche per i negozi, in un follow-up separato di US-06 con gestione dedicata dei dati obbligatori dell'attività e della geocodifica. Non entra in US-01, dove Google resta solo cittadino. | Handoff 2026-12-17, decisione 1 (chiude domanda 1 intent) | `RF1`, `RF2`, `RF5`, `UC-03`, `UC-07`, `US-06` (nuovi AC da approvare al gate del follow-up); oggi solo backlog/issue |
| `CH-ACC-19` | Requirement Change (**in US-01** — FU-01 anticipato per decisione D2-R; non più follow-up US-02 separato) | Per un cittadino registrato tramite Google è obbligatoria una password locale, richiesta già in registrazione (`POST /utenti/google`): l'account Google creato in US-01 dispone subito di password locale (hash, policy vigente), applicabile a cambio/reset locali, con login Google successivo ammesso allo stesso account. **Deviazione esplicita** dalla decisione 2 dell'handoff 2026-12-17 (che relegava questo cambiamento a follow-up US-02 separato), effetto della decisione umana D2-R, da registrare con questa change al gate; FU-01 è assorbito in US-01 (§8). | Handoff 2026-12-17, decisione 2 (superata nel perimetro); risposta D2 e decisione D2-R (chiude GAP-02/CLAR-06) | `RF2`, `RF4`, `UC-03`, `UC-04`, `US-01`, `US-02`, `AC-US01-04`, `AC-US01-06`, `AC-US01-07`, `AC-US02-05` (e S16–S20 della spec US-02); contratto `POST /utenti/google`, schema `pw` (impostata alla creazione anche per gli account Google), seed, app Flutter (registrazione Google con password locale), test Jest/Supertest US-02 + `flutter test`, OAS |
| `CH-ACC-20` | Clarification | `MU-Fig.2` è considerata già allineata a US-02 (nome/cognome obbligatori, via/telefono al profilo): la domanda 8 dell'intent si chiude senza rigenerare il mockup. Registra in §8 l'esito già assunto in `C-26`/Q12 del plan US-02. | Handoff 2026-12-17, decisione 6; spec US-02 `C-26` | `RF4`, `UC-04`, `US-02`, `MU-Fig.2`; nessun impatto su codice/test |
| `CH-ACC-21` | Requirement Change **attivata** (cambiamento approvato dallo stakeholder con D1; registrazione in §8 solo al gate) | US-01 include consultazione e modifica del profilo del cittadino autenticato attivo (`GET/PATCH /utenti/me`, mockup `MU-Fig.4`, coerenza con `CH-ACC-04`): aggiornabili tutti i campi esistenti **tranne l'email, che resta fissa/non modificabile** (nessuna riverifica). Nuovi AC con identificativi provvisori `AC-US01-08`… (consultazione profilo; modifica campi non-email; email non modificabile; accesso riservato al ruolo cittadino): la numerazione definitiva è assegnata/ratificata al gate in `docs/requirements.md`, non inventata qui come già registrata. | Risposta stakeholder D1 («Si approva il cambiamento con nuovi AC»); backlog (nota US-01), spec US-02 (rimando profilo a US-01), `RF4` | `RF4`, `UC-03`/`UC-04`, `US-01`, nuovi AC provvisori `AC-US01-08`… (`AC-US01-02`, `AC-US01-05` per la riservatezza di ruolo); endpoint `GET/PATCH /utenti/me`, OAS, schermata Flutter `MU-Fig.4`, schema (soli dati esistenti), test Jest/Supertest + `flutter test` |
| `CH-ACC-22` | Requirement Change (nuova; registrazione in §8 solo al gate) | Per i cittadini, a login Google avviene un **collegamento automatico condizionato** tra l'identità Google e un account cittadino solo-password esistente, **solo** se l'email Google è già verificata dal provider e coincide con un account cittadino solo-password esistente, **superando** il vincolo dell'intent (§Vincoli, Google: «nessun collegamento automatico a un account locale esistente con la stessa email») e della spec US-02 §3.3. Se l'account cittadino non esiste: accesso negato con invito alla registrazione; la creazione resta solo via registrazione Google (US-02, ora con password locale per `CH-ACC-19`/D2-R), mai dal flusso di login (S09b). | Risposta stakeholder D3 («Può avvenire un collegamento automatico») e decisione D3-R (chiude GAP-03); intent §Vincoli (Google), spec US-02 §3.3 | `RF2`, `RF4`, `UC-03`, `UC-04`, `US-01`, `US-02`, `AC-US01-04`, `AC-US02-05`; intent/spec US-02 (vincolo da superare); registrazione/login Google (contratti `POST /utenti/google` e login Google), schema (eventuale marcatore/stato di collegamento, da spec), OAS, Flutter, test US-02 (S16–S20 e scenari di collegamento/diniego) + Jest/Supertest |
| `CH-ACC-23` | Clarification (nuova; registrazione in §8 solo al gate) | Per il login cittadino con account in stato `in_attesa` vale un **messaggio distinto** rispetto al messaggio generico di `AC-US01-03`, che indica la conferma email mancante e abilita il reinvio del link di verifica (spec US-02 S15, cooldown vigente). Anche per il login cittadino con account in stato `sospeso` vale un **messaggio distinto**, allineato a quello di `in_attesa`, con codici stabili dedicati nel contratto (decisione D6-R); nessun flusso self-service di riattivazione in questa epica. Gli altri errori di autenticazione restano generici. Allineamento necessario di comportamento e codici stabili del contratto (`CH-ACC-11`), incluso il login negoziante US-06 per gli account non attivi, con impatto su OAS e test. | Risposta stakeholder D6 («Messaggio distinto») e decisione D6-R (chiude CLAR-02 anche per `sospeso`); spec US-02 S15 | `RF2`, `RF4`, `UC-03`, `UC-04`, `US-01`, `US-02`, `AC-US01-03`, `AC-US02-03`/`AC-US02-04`; OAS (codici/messaggi login per `in_attesa` e `sospeso`), Flutter, comportamento/codici del contratto (`CH-ACC-11`), test Jest/Supertest + `flutter test`, allineamento login negoziante US-06 |

Nessuna proposta di change è necessaria per login email/password, separazione
delle superfici e messaggi generici (fuori dalle eccezioni `in_attesa`/`sospeso`
di `CH-ACC-23`): già coperti da `CH-ACC-01`, `CH-ACC-03`, `CH-ACC-06`,
`CH-ACC-09` e `CH-ACC-11`. La restima a 5 SP (D7) non è una change normativa:
è recepita in backlog al gate (FU-03).

### 7.1 Note tecniche per la fase di spec (non decisioni di dominio)

- Generalizzare `backend/src/auth/authenticate.js`, oggi limitato a
  `role: "negoziante"`, a tutti i ruoli con verifica del claim di ruolo e,
  dopo la change, del meccanismo di invalidazione (CLAR-05).
- Allineare anche `POST /negozi/me/password` (US-06): policy già allineata a
  `CH-ACC-07`, manca l'invalidazione dei token precedenti (`CH-ACC-15`) e la
  nuova sessione automatica post-cambio (`CH-ACC-15` aggiornata con D5).
- Tabella token di reset per tutti i ruoli: hash SHA-256, monouso, scadenza
  1 ora, invalidazione dei precedenti; outbox con proprietario anche
  `operatore` (indirizzo operatore nel seed demo versionato: segnaposto
  `operatore@qualit.local`, D4-R; eventuale email personale solo in locale non
  versionata, mai in repo).
- Registrazione Google del cittadino aggiornata in US-01 (`CH-ACC-19`/D2-R,
  FU-01 anticipato): `POST /utenti/google` richiede anche la password locale,
  schema `pw` impostata alla creazione, seed e Flutter allineati; restano
  invariati in US-01 gli altri endpoint di registrazione US-02/US-06.
- OAS da estendere in spec: login cittadino (email/password e Google, incluso
  il collegamento automatico condizionato di `CH-ACC-22` con le condizioni
  D3-R e il diniego con invito alla registrazione se l'account non esiste),
  registrazione Google con password locale (`CH-ACC-19`), messaggi/codici
  distinti per `in_attesa`/`sospeso` (`CH-ACC-23`), cambio/reset password per
  i tre ruoli, login/cambio operatore, e — confermato da D1 —
  consultazione/modifica del profilo cittadino (`GET/PATCH /utenti/me`,
  `CH-ACC-21`).
- Test attesi in spec: Jest/Supertest per ogni scenario backend/deciso
  (inclusi S06b/S06c messaggi distinti, S07c registrazione Google con password
  locale, S07b/S09b collegamento condizionato/diniego, S13/S21 nuova sessione,
  SP01–SP04 profilo); `flutter test` per registrazione/login/reset/profilo
  mobile e per i messaggi distinti `in_attesa`/`sospeso`; web con
  `design:check` + `build` (nessun runner Vue, come da intent). RNF di misura
  completi (SUS, accessibilità) restano di US-11/US-14.

---

## 8. Follow-up separati da annotare (non implementare in US-01)

| ID locale | Contenuto | Contenitore proposto |
| :--- | :--- | :--- |
| FU-01 | Password obbligatoria in registrazione Google del cittadino: contratto `POST /utenti/google`, schema/check credenziali (`pw` impostata alla creazione), seed, Flutter, test US-02 S16–S20, OAS. Proposta `CH-ACC-19`. **Stato dopo D2-R:** **assorbito in US-01** — la decisione umana D2-R anticipa FU-01 nel perimetro US-01 (deviazione dalla decisione 2 dell'handoff, da registrare con `CH-ACC-19` al gate); non è più un follow-up US-02 separato. | Assorbito in US-01 (`CH-ACC-19`) |
| FU-02 | Registrazione (e accesso) Google dei negozi, con dati obbligatori dell'attività e geocodifica. Proposta `CH-ACC-18`. | Follow-up US-06 (voce backlog/issue a cura del gate umano) |
| FU-03 | Registrazione in `docs/requirements.md` §8 delle `CH-ACC` approvate al gate (§7, incluse `CH-ACC-21` attivata, `CH-ACC-22` e `CH-ACC-23` nuove), ratifica della numerazione definitiva dei nuovi AC del profilo, recepimento in `docs/backlog.md` della restima a 5 SP (D7) e impatto su OAS/artefatti esistenti. | Gate umano / sessione successiva |
| FU-04 | Profilo cittadino, **solo** se D1 ne avesse deciso l'esclusione da US-01. **Non applicabile:** D1 ha confermato il profilo in US-01 (`CH-ACC-21` attivata); questa voce decade. | — (decaduta con D1) |

---

## Definition of Ready

| Voce DoR | Esito | Evidenza |
| :--- | :--- | :--- |
| US e AC esistenti ripresi senza rinominare ID | ✅ | §2: `US-01`, `AC-US01-01`…`07` invariati da `docs/requirements.md` §5; nuovi AC profilo solo provvisori `AC-US01-08`… (numerazione definitiva al gate) |
| AC tradotti in scenari utente Given-When-Then | ✅ | §3.1 + profilo §3.2 (SP01–SP04, email fissa) + scenari trasversali §3.3 (S21 nuova sessione automatica, S06b/S06c messaggi distinti `in_attesa`/`sospeso`, S07b/S09b collegamento Google condizionato/diniego, S07c registrazione Google con password locale), senza HTTP, per ruolo e flusso deciso |
| INVEST verificato | ⚠️ parziale | §1.3: Independent/Negotiable/Valuable/Testable ✅; Estimable ✅ a 5 SP (D7); Small parziale (storia multi-superficie, nessuno split deciso) — la parzialità di Small non blocca il refinement |
| Stima presente | ✅ (decisione stakeholder) | Restima a **5 SP** (D7), da recepire in `docs/backlog.md` al gate; il backlog corrente (3 SP) non è modificato da questo refinement |
| Dipendenze chiuse | ✅ | US-02 e US-06 Completate in `develop`; precondizioni (stato account, hash, JWT negoziante) richiamate in §1.3 |
| Decisioni ratificate, risposte stakeholder e decisioni sulle residue recepite | ✅ | §1.2 (decisioni 1–6 + integrazioni D1–D7 + decisioni D2-R/D3-R/D4-R/D6-R) con proposte `CH-ACC-15`…`23` in §7 (`CH-ACC-21` attivata da D1; `CH-ACC-19` anticipata in US-01 da D2-R; nuove `CH-ACC-22`, `CH-ACC-23`) |
| Change normative proposte, non applicate | ✅ | §7, soggette a gate umano; `docs/requirements.md`, intent, spec US-02 e `docs/backlog.md` non modificati |
| Domande aperte chiuse | ✅ | §6: D1–D7 e residue D2-R, D3-R, D4-R, D6-R tutte chiuse, nessuna domanda bloccante residua. CLAR-03/04/05 restano aperti ma **non bloccanti**, esplicitamente rimandati alla spec (§5) |
| **DoR complessiva** | ✅ **soddisfatta per il gate** | Esito **pronto per il gate**: nessuna domanda bloccante; il refinement può passare a spec dopo `/gate` umano. `Stato: bozza` finché l'umano non esegue `/gate` (non `approvato` da questo file) |

---

## How to Demo

Dimostrazione end-to-end prevista a fine US-01 (account demo da seed; email
simulata via outbox in sviluppo, `CH-ACC-10`; riga operatore del seed demo
versionato con segnaposto `operatore@qualit.local` — D4-R):

1. **Cittadino (mobile):** login con email/password di un cittadino attivo →
   accesso all'area cittadino; logout e nuovo login con password errata →
   messaggio generico identico a quello per email sconosciuta; login con un
   cittadino ancora `in_attesa` → **messaggio distinto** «email da confermare»
   con possibilità di reinvio del link di verifica (S06b), nessun accesso;
   login con un cittadino `sospeso` → messaggio distinto allineato (S06c),
   nessun accesso.
2. **Cittadino con Google:** registrazione Google con creazione anche della
   password locale (D2-R/S07c) e login Google successivo senza inserirla →
   accesso su quell'account, con cambio/reset locali applicabili; login Google
   con email **già verificata dal provider** di un account cittadino
   solo-password esistente → collegamento automatico condizionato e accesso su
   quell'account (S07b, `CH-ACC-22`); login Google con account cittadino
   inesistente → accesso negato con invito alla registrazione, nessun account
   creato dal login (S09b); identità Google non valida/non verificata →
   accesso negato; Google su area business/operatore → accesso negato.
3. **Negoziante (web business):** login con le credenziali già esistenti da
   US-06 → area business; con la stessa email usata come cittadino le due
   sessioni restano indipendenti e il token di un ruolo non apre l'area
   dell'altro.
4. **Operatore (web):** login dall'area operatore con l'unico account da seed
   demo versionato (segnaposto `operatore@qualit.local`, che non riceve nulla —
   D4-R; eventuale email personale solo in locale non versionata) → pannello
   riservato; nessuna via di registrazione/creazione di un secondo operatore e
   nessun endpoint di creazione (provisioning manuale fuori dall'app).
5. **Cambio password:** da autenticato, cambio con password attuale errata →
   rifiuto; cambio valida → **nuova sessione automatica** senza re-login (D5),
   la vecchia password non accede più e i token emessi prima del cambio
   (incluso quello usato per il cambio) risultano invalidati (S13/S21).
6. **Reset password:** richiesta reset → conferma generica anche con email
   sconosciuta; dal link ricevuto via outbox entro 1 ora si imposta una nuova
   password (nessun auto-login: si accede con la nuova password); riuso dello
   stesso link e link sostituito/scaduto sono rifiutati; seconda richiesta
   entro 60 s è rinviata; dopo il reset i token precedenti sono invalidati.
7. **Separazione ruoli:** con una sessione valida di un ruolo si tenta una
   funzionalità riservata a un altro ruolo → accesso negato; sessione scaduta
   (oltre 1 ora) → nuovo login richiesto sulla superficie corretta.
8. **Profilo cittadino (confermato da D1):** da cittadino attivo autenticato,
   consultazione del proprio profilo (`MU-Fig.4`) e modifica dei campi
   aggiornabili diversi dall'email, con esito rileggibile; tentativo di
   modificare l'email → rifiutato/ignorato, email invariata (SP01–SP04);
   con sessione di altro ruolo o senza sessione → accesso negato.
