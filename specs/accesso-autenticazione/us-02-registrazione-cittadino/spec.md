# Specifica tecnica — US-02 Registrazione nuovo cittadino

> Spec di target della sessione TDD US-02 (AC-US02-01…05): **implementata** — sessione TDD 2026-12-15, log di esecuzione e scostamenti in `plan.md`.

| Campo | Valore |
| :--- | :--- |
| Area | Accesso e autenticazione (`specs/accesso-autenticazione/intent.md`) |
| User story | `US-02 — Collegamenti: RF1, RF4; UC-04` |
| Acceptance criteria | `AC-US02-01` … `AC-US02-05` |
| Mockup | `MU-Fig.2` (registrazione), `MU-Fig.4` (profilo, solo per i campi esclusi) |
| Change collegate | `CH-ACC-01`, `CH-ACC-02`, `CH-ACC-04`, `CH-ACC-05`, `CH-ACC-07`…`CH-ACC-13` |
| Fonti | `docs/requirements.md` §2, §4 (`UC-04`), §5, §8; `database/schema.sql`; `backend/src/routes/utenti.js` |
| Stato | Approvata (sessione di riallineamento SDD, 2026-12-15; decisioni Q1–Q12 recepite e registrate come `CH-ACC-07`…`CH-ACC-13`) |
| Data | 2026-12-09 |

> **Nota preliminare sugli identificatori.** La richiesta indica scenari
> collegati ad `AC-US04-xx`, ma `US-04` è la lista della spesa e non ha
> relazione con la registrazione. Questa specifica usa quindi
> `AC-US02-01` … `AC-US02-05`, gli unici acceptance criteria di `US-02`.
> L'ipotesi va confermata (vedi `C-01`).

---

## 1. Scopo e perimetro

La specifica descrive la registrazione di un nuovo account **cittadino**
tramite modulo (nome, cognome, email, password) e tramite identità Google,
inclusi la verifica dell'email e i relativi effetti sul modello dati.

### 1.1 Dentro il perimetro

| AC | Comportamento coperto |
| :--- | :--- |
| `AC-US02-01` | Modulo con nome, cognome, email e password |
| `AC-US02-02` | Validazione dei campi obbligatori e unicità dell'email tra i cittadini |
| `AC-US02-03` | Stessa email già usata da un negozio: il profilo cittadino viene comunque creato, con credenziali indipendenti |
| `AC-US02-04` | Invio email di verifica, accesso consentito solo dopo la conferma, reinvio |
| `AC-US02-05` | Registrazione con identità Google ed email considerata già verificata |

### 1.2 Fuori perimetro

- Login, emissione/verifica JWT, cambio e recupero password (`US-01`,
  `AC-US01-01` … `AC-US01-07`). Questa specifica definisce solo le
  **precondizioni** che il login dovrà rispettare.
- Registrazione e login del negozio (`US-06`).
- Accesso operatore (`US-01`, `CH-ACC-06`).
- Profilo cittadino, modifica dati, telefono e indirizzo (`MU-Fig.4`,
  `CH-ACC-04`).
- Invio SMTP reale, template email definitivi, provider e rate limiting
  infrastrutturale (intent, domanda aperta 5).
- Sospensione account (`US-10`): lo stato `sospeso` viene solo previsto nello
  schema, senza flusso applicativo.

---

## 2. Stato attuale e gap

| Elemento | Stato | Gap rispetto a `US-02` |
| :--- | :--- | :--- |
| `POST /utenti` | Implementato in `backend/src/routes/utenti.js` | Accetta solo `{ email, pw }`, salva la password **in chiaro**, non ha nome/cognome, non invia email, non gestisce Google |
| Tabella `utente` | `id_utente`, `email`, `punti`, `pw` | Mancano `nome`, `cognome`, stato, data di verifica, identità Google e token |
| `PATCH /utenti`, `PATCH /utenti/:id_utente` | Implementati, non autenticati | Scrivono `pw` in chiaro; accettano `id_utente` dal body. In conflitto con l'invariante "password sempre hash" (vedi `C-06`) |
| `database/seed.sql` | Inserisce password in chiaro | Da riscrivere con hash e nome/cognome (vedi `C-19`) |
| JWT / Google / test | Dichiarati nello stack, assenti nel repository | Nessuna dipendenza installata, nessuno script di test (`C-20`, `C-09`) |
| `docs/oas3.yaml` | Segnaposto | Da compilare con il contratto di questa specifica |
| Email | Nessun componente | Serve un meccanismo di outbox per lo sviluppo (intent) |

Il gap è quindi ampio: la rotta esistente non va estesa, ma **riscritta**,
perché il contratto attuale contraddice più vincoli dell'epica.

---

## 3. Flussi

### 3.1 Registrazione con password

1. Il client invia `POST /utenti` con `nome`, `cognome`, `email`, `password`.
2. Il server normalizza l'email (trim + minuscolo) e valida tutti i campi.
3. Il server calcola l'hash `scrypt` della password e genera un token di
   verifica casuale (32 byte), salvandone solo l'hash SHA-256 (nella tabella
   dei token) con scadenza a 24 ore.
4. In un'unica transazione: inserisce l'account in stato `in_attesa`,
   invalida eventuali token attivi precedenti, inserisce il nuovo token e
   accoda l'email di verifica nell'outbox.
5. Risponde `201` **senza** emettere alcun JWT: l'accesso resta negato finché
   l'email non è confermata (`AC-US02-04`).
6. In caso di email già associata a un account cittadino risponde `409`; se la
   stessa email appartiene a un negozio, l'inserimento avviene comunque nella
   tabella `utente` (`AC-US02-03`).

### 3.2 Verifica dell'email

1. Il link nell'email contiene il token monouso.
2. Il client invoca `POST /utenti/verifica-email` con `{ token }`.
3. Il server cerca il token per hash, verifica che non sia scaduto né usato,
   lo marca come utilizzato e porta l'account da `in_attesa` ad `attivo`
   nella stessa transazione.
4. Risponde `200`; da quel momento il login (US-01) è ammesso.
5. Se il token è scaduto, già usato o sconosciuto, risponde `410` con lo stesso
   messaggio generico; l'account resta `in_attesa` e il reinvio è possibile.

### 3.3 Registrazione con Google

1. Il client ottiene un `id_token` da Google e lo invia a
   `POST /utenti/google`.
2. Il server verifica firma, issuer, audience, scadenza ed `email_verified`.
3. Se l'account non esiste, crea il cittadino con nome, cognome ed email del
   provider, `pw = NULL`, `google_sub` valorizzato e stato `attivo`;
   **non** invia email di verifica.
4. Se esiste già un account (Google o locale) con la stessa email, risponde
   `409` senza collegare automaticamente le identità (vincolo dell'intent).
5. Se l'email appartiene a un negozio, crea normalmente il cittadino
   (`AC-US02-03` + `AC-US02-05`).

---

## 4. Endpoint coinvolti

Tutti gli endpoint di questa specifica sono **pubblici**: non richiedono
`Authorization: Bearer`, perché servono proprio a creare l'identità. L'unico
limite applicativo è il cooldown di reinvio basato su database (§4.4); il rate
limiting per IP resta a carico dell'infrastruttura (`C-12`, `C-27`).

### 4.1 Riepilogo

| Metodo | Path | Auth | Successo | Errori previsti |
| :--- | :--- | :--- | :--- | :--- |
| `POST` | `/utenti` | Nessuna | `201` | `400`, `409`, `500`, `503` |
| `POST` | `/utenti/verifica-email` | Nessuna (il token è la credenziale) | `200` | `400`, `410`, `500` |
| `POST` | `/utenti/verifica-email/reinvio` | Nessuna | `202` | `400`, `429`, `500` |
| `POST` | `/utenti/google` | Nessuna (l'`id_token` è la credenziale) | `201` | `400`, `401`, `409`, `500`, `503` |

Formato errori: `{ "error": "<messaggio in italiano>", "codice": "<CODICE_STABILE>" }`.
Il campo `codice` è in maiuscolo snake case, stabile e indipendente dalla
lingua, così il client multilingua può tradurre senza dipendere dal testo
italiano e i test possono distinguere i casi (`C-14`, `CH-ACC-11`). Nelle
tabelle seguenti, per brevità, è riportato solo il messaggio: ogni risposta di
errore include anche il campo `codice`.

### 4.2 `POST /utenti` — registrazione con password

**Auth:** nessuna. **Content-Type:** `application/json`.

| Campo | Tipo | Obbligatorio | Regole |
| :--- | :--- | :--- | :--- |
| `nome` | string | sì | Trim; 1–100 caratteri; lettere Unicode, spazi, apostrofi e trattini; non solo spazi |
| `cognome` | string | sì | Come `nome` |
| `email` | string | sì | Trim + minuscolo; massimo 255 caratteri; forma `locale@dominio.tld` |
| `password` | string | sì | 8–128 caratteri (Unicode e spazi ammessi, nessun trim); **nessun** requisito di composizione; rifiutate le password comuni, quelle compromesse note e quelle uguali a email, nome o cognome; vedi §6.1 e §6.2 |

`conferma_password` non è un campo del contratto API: il confronto è lato
client (`MU-Fig.2`), salvo diversa decisione (`C-16`).

**201 Created**

```json
{
  "id_utente": 42,
  "nome": "Mario",
  "cognome": "Rossi",
  "email": "mario.rossi@email.it",
  "stato": "in_attesa"
}
```

Non vengono restituiti `pw`, hash, token o JWT.

| Status | Codice | Caso | Corpo / messaggio |
| :--- | :--- | :--- | :--- |
| `400` | `CAMPO_OBBLIGATORIO` | Campo obbligatorio assente o vuoto | `{ "error": "nome obbligatorio" }` e analoghi per `cognome`, `email`, `password` |
| `400` | `NOME_NON_VALIDO` / `COGNOME_NON_VALIDO` | Anagrafica fuori regola | `{ "error": "<campo> non valido" }` |
| `400` | `EMAIL_NON_VALIDA` | Email malformata o troppo lunga | `{ "error": "email valida obbligatoria" }` |
| `400` | `PASSWORD_NON_VALIDA` / `PASSWORD_COMUNE` | Password fuori policy | `{ "error": "<motivo sintetico>" }` |
| `409` | `EMAIL_GIA_REGISTRATA` | Email già associata a un account **cittadino** | `{ "error": "email gia registrata" }` |
| `500` | `ERRORE_INTERNO` | Errore inatteso | `{ "error": "Errore interno del server" }` |
| `503` | `SERVIZIO_EMAIL_NON_DISPONIBILE` | Accodamento email non riuscito, transazione annullata | `{ "error": "servizio email non disponibile" }` |

Nessun `429` su questo endpoint: l'unico limite applicativo di US-02 è il
cooldown di reinvio (§4.4); il rate limiting per IP è infrastrutturale (`C-27`).

**Regole di risposta**

- Un'email già usata da un negozio **non** produce `409`: la verifica
  dell'unicità avviene solo nella tabella `utente`.
- La risposta `201` implica che account, token e voce di outbox sono stati
  scritti insieme; non esiste uno stato "account creato ma email non
  accodata" (vedi `C-17`).
- La normalizzazione dell'email è parte del contratto: `" Mario.Rossi@Email.IT "`
  viene salvata come `mario.rossi@email.it`.

### 4.3 `POST /utenti/verifica-email` — conferma dell'indirizzo

**Auth:** nessuna; il token monouso è la credenziale.

```json
{ "token": "<token base64url>" }
```

**200 OK**

```json
{ "email": "mario.rossi@email.it", "stato": "attivo" }
```

| Status | Codice | Caso | Corpo / messaggio |
| :--- | :--- | :--- | :--- |
| `400` | `TOKEN_OBBLIGATORIO` | `token` assente o non stringa | `{ "error": "token obbligatorio" }` |
| `410` | `LINK_NON_VALIDO` | Token sconosciuto, scaduto o già utilizzato | `{ "error": "link di verifica non valido o scaduto" }` |
| `500` | `ERRORE_INTERNO` | Errore inatteso | `{ "error": "Errore interno del server" }` |

**Regole di risposta**

- I tre casi di `410` sono volutamente indistinguibili, per non rivelare
  l'esistenza o lo stato di un account.
- La conferma è idempotente solo nel senso che un secondo tentativo **non**
  modifica lo stato e restituisce `410`: il token resta monouso
  (`AC-US02-04`).
- La risposta non contiene il token né dati anagrafici eccedenti.

### 4.4 `POST /utenti/verifica-email/reinvio` — nuovo link di conferma

**Auth:** nessuna.

```json
{ "email": "mario.rossi@email.it" }
```

**202 Accepted** (per ogni email ben formata, anche se sconosciuta o già
verificata)

```json
{ "message": "Se l'indirizzo e' registrato e non ancora verificato, riceverai una nuova email." }
```

| Status | Codice | Caso | Corpo / messaggio |
| :--- | :--- | :--- | :--- |
| `400` | `CAMPO_OBBLIGATORIO` | Email assente o vuota | `{ "error": "email obbligatoria" }` |
| `400` | `EMAIL_NON_VALIDA` | Email malformata | `{ "error": "email valida obbligatoria" }` |
| `429` | `TROPPE_RICHIESTE` | Reinvio entro il cooldown di 60 s (`REINVIO_ATTESA_SECONDI`) | `{ "error": "troppe richieste, riprova piu tardi" }` |
| `500` | `ERRORE_INTERNO` | Errore inatteso | `{ "error": "Errore interno del server" }` |

**Regole di risposta**

- Per ogni email ben formata la risposta di successo è sempre `202`, per
  impedire l'enumerazione degli account.
- Un nuovo token invalida il precedente ancora attivo; il link vecchio smette
  di funzionare.
- Per account Google (già `attivo` senza verifica email) non viene inviato
  nulla.

### 4.5 `POST /utenti/google` — registrazione con identità Google

**Auth:** nessuna; l'`id_token` Google è la credenziale.

```json
{ "id_token": "<JWT firmato da Google>" }
```

**201 Created**

```json
{
  "id_utente": 43,
  "nome": "Giulia",
  "cognome": "Bianchi",
  "email": "giulia.bianchi@gmail.com",
  "stato": "attivo"
}
```

| Status | Codice | Caso | Corpo / messaggio |
| :--- | :--- | :--- | :--- |
| `400` | `ID_TOKEN_OBBLIGATORIO` | `id_token` assente o non stringa | `{ "error": "id_token obbligatorio" }` |
| `401` | `IDENTITA_GOOGLE_NON_VALIDA` | Firma, issuer, audience o scadenza non validi | `{ "error": "identita Google non valida" }` |
| `401` | `EMAIL_GOOGLE_NON_VERIFICATA` | `email_verified` assente o falso | `{ "error": "email Google non verificata" }` |
| `401` | `DATI_GOOGLE_INSUFFICIENTI` | `given_name`/`family_name` mancanti e non ricavabili | `{ "error": "dati anagrafici Google insufficienti" }` (`C-25`) |
| `409` | `ACCOUNT_GIA_ESISTENTE` | Esiste già un account cittadino (Google o locale) con la stessa email | `{ "error": "account gia esistente" }` |
| `500` | `ERRORE_INTERNO` | Errore inatteso | `{ "error": "Errore interno del server" }` |
| `503` | `SERVIZIO_GOOGLE_NON_DISPONIBILE` | Chiavi pubbliche Google non raggiungibili | `{ "error": "servizio Google non disponibile" }` |

**Regole di risposta**

- L'email del provider è normalizzata e considerata verificata:
  `stato = "attivo"` e `data_verifica_email` valorizzata subito.
- Nessun collegamento automatico a un account locale con la stessa email
  (intent, vincolo Google): l'esistenza produce `409`.
- Il login di un account Google già registrato appartiene a `US-01`
  (`AC-US01-04`), non a questo endpoint.

### 4.6 Endpoint impattati ma fuori perimetro

| Endpoint | Proprietario | Effetto di `US-02` |
| :--- | :--- | :--- |
| `POST /auth/login` (nome da definire in US-01) | `US-01` | Deve rifiutare con `403` gli account in stato `in_attesa` e consentire solo `attivo` |
| `PATCH /utenti`, `PATCH /utenti/:id_utente` | `US-01` / profilo | Non devono più accettare password in chiaro né essere pubblici; oggi violano l'invariante di hashing (`C-06`) |
| Registrazione negozio (`US-06`) | `US-06` | Deve mantenere l'unicità email **solo** nella tabella `negozio`, senza vincoli incrociati con `utente` |

---

## 5. Modifiche al modello dati

Lo schema è di proprietà dell'epica: sono ammesse nuove tabelle e colonne,
senza obbligo di compatibilità con i dati di prototipo (intent). `schema.sql`
va quindi riscritto, non solo integrato.

### 5.1 Tabella `utente` (cittadino)

```sql
CREATE TABLE utente (
    id_utente INT AUTO_INCREMENT,
    nome VARCHAR(100) NOT NULL,
    cognome VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL,
    pw VARCHAR(255) NULL,                    -- hash scrypt; NULL per account solo Google
    google_sub VARCHAR(255) NULL,            -- claim "sub" di Google
    stato ENUM('in_attesa', 'attivo', 'sospeso') NOT NULL DEFAULT 'in_attesa',
    data_registrazione DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_verifica_email DATETIME NULL,
    punti INT NOT NULL DEFAULT 0,

    PRIMARY KEY (id_utente),
    UNIQUE KEY uk_utente_email (email),
    UNIQUE KEY uk_utente_google_sub (google_sub),

    CONSTRAINT chk_utente_punti
        CHECK (punti >= 0),
    CONSTRAINT chk_utente_credenziali
        CHECK (pw IS NOT NULL OR google_sub IS NOT NULL)
) ENGINE=InnoDB;
```

| Colonna | Modifica | Motivo |
| :--- | :--- | :--- |
| `nome`, `cognome` | Nuove, `NOT NULL` | `AC-US02-01`, `RF4` |
| `pw` | Da `NOT NULL` a `NULL` | Un account solo Google non ha password locale; il valore resta l'hash, mai la password |
| `google_sub` | Nuova, `NULL`, univoca | Identifica l'identità Google e impedisce doppi account Google |
| `stato` | Nuova, enum | Distingue non verificato, attivo e (per `US-10`) sospeso |
| `data_registrazione` | Nuova | Traccia temporale, utile a supporto e audit |
| `data_verifica_email` | Nuova | Prova della conferma; per Google è valorizzata alla creazione |
| `punti` | Invariata | Default `0` per i nuovi cittadini |
| `uk_utente_email` | Invariato | Unicità **solo** tra i cittadini; nessun vincolo verso `negozio` |

**Invarianti**

1. L'email è unica solo all'interno di `utente`. La tabella `negozio` ha la
   propria unicità: nessuna constraint o query deve imporre l'unicità
   incrociata (`AC-US02-03`).
2. `stato = 'attivo'` è l'unica condizione che abilita il login (regola
   applicata da `US-01`). Un account con password nasce `in_attesa`; uno
   Google nasce `attivo`.
3. `data_verifica_email` è valorizzata se e solo se l'email è considerata
   verificata (conferma o provider).
4. `pw` contiene sempre e solo un hash `scrypt`; non esiste un percorso che vi
   scriva testo in chiaro.
5. Un account ha almeno una credenziale: password oppure `google_sub`.

> **Stato vs `email_verificata`.** Si è scelto un unico campo `stato` più
> `data_verifica_email`, evitando due flag ridondanti. La decisione dipende
> dalla domanda aperta 4 dell'intent (`C-04`).

### 5.2 Tabella `token_verifica_email`

```sql
CREATE TABLE token_verifica_email (
    id_token INT AUTO_INCREMENT,
    fk_utente INT NOT NULL,
    token_hash CHAR(64) NOT NULL,            -- SHA-256 esadecimale del token
    data_creazione DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_scadenza DATETIME NOT NULL,         -- creazione + 24 ore
    data_utilizzo DATETIME NULL,             -- NULL finché non consumato

    PRIMARY KEY (id_token),
    UNIQUE KEY uk_token_verifica_hash (token_hash),
    KEY idx_token_verifica_utente (fk_utente),

    CONSTRAINT fk_token_verifica_utente
        FOREIGN KEY (fk_utente)
        REFERENCES utente(id_utente)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) ENGINE=InnoDB;
```

- Il token in chiaro esiste solo nel messaggio email simulato (outbox); nella
  tabella `token_verifica_email` c'è solo l'hash.
- Un solo token attivo per utente: al reinvio i precedenti vengono marcati
  con `data_utilizzo = NOW()` prima di inserire il nuovo.
- La scadenza è calcolata in UTC a partire da `data_creazione`.
- MariaDB non supporta indici parziali: l'unicità del token attivo è garantita
  dalla transazione applicativa, non da una constraint.

### 5.3 Tabella `email_outbox` (solo sviluppo)

```sql
CREATE TABLE email_outbox (
    id_email INT AUTO_INCREMENT,
    tipo ENUM('verifica_email', 'reimpostazione_password') NOT NULL,
    destinatario VARCHAR(255) NOT NULL,
    oggetto VARCHAR(255) NOT NULL,
    corpo TEXT NOT NULL,
    data_creazione DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_invio DATETIME NULL,

    PRIMARY KEY (id_email),
    KEY idx_outbox_destinatario (destinatario)
) ENGINE=InnoDB;
```

Rappresenta l'invio simulato previsto dall'intent ("outbox/log"). Non è il
meccanismo di produzione: SMTP reale e template sono fuori scope. Contiene il
link con il token in chiaro, quindi è un **segreto persistente di sviluppo** e
non va confuso con i log applicativi (`C-07`).

### 5.4 Aggiornamenti a `schema.sql` e `seed.sql`

- `database/schema.sql`: nuova definizione di `utente` e creazione delle due
  nuove tabelle.
- `database/seed.sql`: aggiungere `nome`, `cognome`, `stato`,
  `data_verifica_email` e sostituire le password in chiaro con hash `scrypt`
  equivalenti. Le email di prova esistenti possono restare.
- Non serve alcuna migrazione dei dati di prototipo; in un ambiente con dati
  reali servirebbe un backfill di `nome`/`cognome` prima di applicare
  `NOT NULL` (`C-18`).

---

## 6. Regole trasversali

### 6.1 Validazione e normalizzazione

| Dato | Regola |
| :--- | :--- |
| `nome`, `cognome` | `trim`; lunghezza 1–100; lettere Unicode, spazi, `'`, `-`; rifiuto di soli spazi |
| `email` | `trim` + `toLowerCase()`; massimo 255; espressione semplice `^[^\s@]+@[^\s@]+\.[^\s@]+$`; nessuna risoluzione DNS |
| `password` | Non viene mai trimmata; 8–128 caratteri; nessun requisito di maiuscole, cifre o simboli; rifiuto di password comuni e di password uguali a email/nome/cognome |
| `id_token` | Stringa non vuota; verifica crittografica prima di qualunque accesso al database |

La validazione restituisce il primo errore incontrato, nell'ordine dei campi
(`nome`, `cognome`, `email`, `password`). Il formato multi-errore è oggetto di
decisione (`C-14`).

### 6.2 Hashing delle password

- Algoritmo: `crypto.scrypt` di `node:crypto` (nessuna dipendenza nuova).
- Salt casuale di 16 byte per utente (`crypto.randomBytes`).
- Parametri proposti e documentati: `N = 16384`, `r = 8`, `p = 1`,
  `keylen = 64`, `maxmem = 64 MiB`.
- Formato salvato in `pw`: `scrypt$16384$8$1$<salt_base64>$<hash_base64>`
  (circa 150 caratteri, compatibile con `VARCHAR(255)`).
- Confronto con `crypto.timingSafeEqual`.
- La password in chiaro non deve mai comparire in risposte, log, messaggi di
  errore o tabelle.

**Standard di riferimento.** La policy segue **OWASP ASVS 5.0 Level 2, V6**:
minimo 8 caratteri, massimo 128, nessuna regola di composizione, nessuna
scadenza periodica, blocco delle password comuni/compromesse tramite elenco
locale (nessuna chiamata di rete), Unicode e spazi ammessi. Le basi normative
sono GDPR art. 5, 25 e 32 e, ove applicabile, NIS2 (UE) 2022/2555 art. 21
(`CH-ACC-07`).

I parametri sono una proposta: l'intent richiede che siano documentati, non
fornisce valori (`C-03`).

### 6.3 Token di verifica

- Generazione: `crypto.randomBytes(32).toString("base64url")`.
- Persistenza: solo `SHA-256` esadecimale.
- Scadenza: 24 ore esatte dalla creazione.
- Monouso: `data_utilizzo` impostata alla prima conferma valida.
- Reinvio: invalida tutti i token attivi dell'utente e ne crea uno nuovo.
- Messaggio di errore identico per token sconosciuto, scaduto e già usato.

### 6.4 Google

- Verificare `iss` in `accounts.google.com` / `https://accounts.google.com`,
  `aud` tra i client ID configurati, `exp`/`iat`, `email_verified = true`.
- Acquisire solo `sub`, `email`, `given_name`, `family_name` (minimizzazione,
  `RNF12`); nessun altro claim.
- Il client ID per piattaforma è configurazione esterna: nuova variabile
  `GOOGLE_CLIENT_IDS` (elenco separato da virgole) in `.env.example`.
- La verifica può usare `google-auth-library` oppure JWKS + `node:crypto`:
  la scelta è una decisione architetturale (`C-09`).

### 6.5 Transazioni e concorrenza

- Registrazione: `INSERT utente` + token + outbox in un'unica transazione.
- Verifica: `SELECT ... FOR UPDATE` sul token, aggiornamento token e utente,
  `COMMIT`.
- Duplicati concorrenti sulla stessa email: la `UNIQUE KEY` produce
  `ER_DUP_ENTRY`; il server risponde `409` e non lascia righe parziali.
- Errori `ER_DUP_ENTRY` vanno distinti per nome della constraint
  (`uk_utente_email` vs `uk_utente_google_sub`).

### 6.6 Log e privacy

- Mai loggare `password`, hash, `id_token` Google o token di verifica.
- I messaggi di errore non devono rivelare se un'email esiste, tranne dove
  l'AC lo richiede esplicitamente (`409` sulla registrazione).
- La risposta di errore di Express per JSON malformato va intercettata per
  mantenere il formato `{ "error": "..." }` (oggi l'app non ha un error
  handler).

---

## 7. Scenari Given-When-Then

Gli identificativi `S01`…`S22` sono locali a questa specifica; ogni scenario
indica gli acceptance criteria coperti.

### S01 — Registrazione valida con password
**AC:** `AC-US02-01`, `AC-US02-02`, `AC-US02-04`

- **Given** non esiste alcun account cittadino con `mario.rossi@email.it`
- **When** invio `POST /utenti` con nome `Mario`, cognome `Rossi`, email
  `Mario.Rossi@Email.IT` e una password conforme
- **Then** ricevo `201` con `id_utente`, `stato = "in_attesa"` e email
  normalizzata `mario.rossi@email.it`
- **And** nel database la password è un hash `scrypt`, non il testo inviato
- **And** esiste un token di verifica con scadenza a 24 ore e una voce in
  `email_outbox`
- **And** la risposta non contiene alcun JWT

### S02 — Campi obbligatori mancanti
**AC:** `AC-US02-01`, `AC-US02-02`

- **Given** un payload privo di `nome`, oppure di `cognome`, oppure di
  `email`, oppure di `password`
- **When** invio `POST /utenti`
- **Then** ricevo `400` con il messaggio del primo campo mancante
- **And** non viene creato alcun account, token o messaggio in outbox

### S03 — Email malformata
**AC:** `AC-US02-02`

- **Given** i valori `mario`, `mario@`, `@email.it`, `mario@@email.it` o una
  stringa di 256 caratteri
- **When** invio `POST /utenti` con gli altri campi validi
- **Then** ricevo `400` con `email valida obbligatoria`
- **And** nessun account viene creato

### S04 — Password non conforme alla policy
**AC:** `AC-US02-02`

- **Given** una password di 7 caratteri, di 129 caratteri, una password comune
  (es. `password123`), oppure una password uguale all'email o a nome+cognome
- **When** invio `POST /utenti` con gli altri campi validi
- **Then** ricevo `400` con `codice` coerente (`PASSWORD_NON_VALIDA` o
  `PASSWORD_COMUNE`)
- **And** nessun account viene creato

> La policy non impone lettere, cifre o simboli: `aaaaaaaa` è formalmente
> valida se non compare nell'elenco delle password comuni. La regola è
> deliberata e deriva da ASVS 5.0 V6 (`CH-ACC-07`).

### S05 — Email già usata da un cittadino
**AC:** `AC-US02-02`

- **Given** esiste un account cittadino con `mario.rossi@email.it`
- **When** invio `POST /utenti` con la stessa email (in qualunque
  combinazione di maiuscole/minuscole)
- **Then** ricevo `409` con `email gia registrata`
- **And** il numero di righe in `utente` resta invariato
- **And** non viene creato un nuovo token né una nuova email

### S06 — Stessa email già usata da un negozio
**AC:** `AC-US02-03`

- **Given** esiste un negozio con email `mario.rossi@email.it` e una password
  propria
- **When** invio `POST /utenti` con la stessa email e una password diversa
- **Then** ricevo `201` e il profilo cittadino viene creato
- **And** esistono due record indipendenti (uno in `negozio`, uno in `utente`)
  con la stessa email e password differenti
- **And** nessuna constraint incrociata impedisce l'operazione

### S07 — Normalizzazione dell'email
**AC:** `AC-US02-02`, `AC-US02-03`

- **Given** esiste un account cittadino con `mario.rossi@email.it`
- **When** invio `POST /utenti` con `"  MARIO.ROSSI@EMAIL.IT  "`
- **Then** ricevo `409`, perché l'email normalizzata coincide
- **And** la stessa normalizzazione vale quando l'email appartiene a un
  negozio: il cittadino viene creato con l'email minuscola

### S08 — Registrazioni concorrenti con la stessa email
**AC:** `AC-US02-02`

- **Given** non esiste alcun account con `mario.rossi@email.it`
- **When** due richieste `POST /utenti` partono contemporaneamente
- **Then** una riceve `201` e l'altra `409`
- **And** nel database esiste esattamente una riga per quell'email

### S09 — Conferma dell'email con token valido
**AC:** `AC-US02-04`

- **Given** un account in stato `in_attesa` e un token valido non scaduto
- **When** invio `POST /utenti/verifica-email` con il token
- **Then** ricevo `200` con `stato = "attivo"`
- **And** `stato` passa ad `attivo`, `data_verifica_email` viene valorizzata e
  `data_utilizzo` del token viene impostata
- **And** il login (US-01) è ora consentito

### S10 — Token scaduto
**AC:** `AC-US02-04`

- **Given** un token con `data_creazione` di 25 ore fa
- **When** invio `POST /utenti/verifica-email` con quel token
- **Then** ricevo `410` con il messaggio generico
- **And** l'account resta `in_attesa`
- **And** il reinvio di un nuovo link è possibile e funzionante

### S11 — Token già utilizzato
**AC:** `AC-US02-04`

- **Given** un token già consumato con successo
- **When** lo invio una seconda volta
- **Then** ricevo `410`
- **And** lo stato dell'account non cambia

### S12 — Token sconosciuto o malformato
**AC:** `AC-US02-04`

- **Given** un token casuale, vuoto o non esistente
- **When** invio `POST /utenti/verifica-email`
- **Then** ricevo `400` se manca il campo, altrimenti `410`
- **And** il messaggio non distingue token inesistente, scaduto o già usato

### S13 — Reinvio del link di verifica
**AC:** `AC-US02-04`

- **Given** un account `in_attesa` con un token ancora valido
- **When** invio `POST /utenti/verifica-email/reinvio` con la sua email
- **Then** ricevo `202`
- **And** il vecchio token non è più utilizzabile
- **And** il nuovo token funziona e produce una nuova voce in outbox

### S14 — Reinvio per email sconosciuta o già verificata
**AC:** `AC-US02-04`

- **Given** un'email non registrata, oppure un account già `attivo`
- **When** invio `POST /utenti/verifica-email/reinvio`
- **Then** ricevo comunque `202` con il messaggio generico
- **And** non viene inviata alcuna email

### S15 — Accesso prima della conferma
**AC:** `AC-US02-04`

- **Given** un account con password in stato `in_attesa`
- **When** tenta il login tramite l'endpoint di `US-01`
- **Then** l'accesso è negato (`403`) senza JWT
- **And** il client può richiedere il reinvio del link

> L'endpoint di login è di `US-01`; qui si fissa solo la precondizione che
> deve rispettare.

### S16 — Registrazione con Google
**AC:** `AC-US02-05`

- **Given** un `id_token` Google valido con email verificata, nome e cognome
- **When** invio `POST /utenti/google`
- **Then** ricevo `201` con `stato = "attivo"`
- **And** l'account ha `pw = NULL`, `google_sub` valorizzato e
  `data_verifica_email` impostata
- **And** non viene inviata alcuna email di verifica

### S17 — Identità Google non valida
**AC:** `AC-US02-05`

- **Given** un `id_token` con firma errata, issuer errato, audience non
  configurata, scaduto, oppure con `email_verified = false`
- **When** invio `POST /utenti/google`
- **Then** ricevo `401` con un messaggio generico
- **And** nessun account viene creato

### S18 — Google con email già usata da un account cittadino locale
**AC:** `AC-US02-05`, `AC-US02-02`

- **Given** esiste un account cittadino con password e email
  `mario.rossi@email.it`
- **When** invio `POST /utenti/google` con un token Google per la stessa email
- **Then** ricevo `409`
- **And** l'account esistente non viene modificato (`google_sub` resta `NULL`,
  la password resta invariata)
- **And** non viene creato un secondo account

### S19 — Google con email già usata da un negozio
**AC:** `AC-US02-03`, `AC-US02-05`

- **Given** esiste un negozio con email `mario.rossi@email.it`
- **When** invio `POST /utenti/google` con un token Google per la stessa email
- **Then** ricevo `201` e viene creato il cittadino
- **And** il negozio resta invariato

### S20 — Registrazione con password dopo un account Google
**AC:** `AC-US02-02`, `AC-US02-05`

- **Given** esiste un account cittadino creato con Google per
  `mario.rossi@email.it`
- **When** invio `POST /utenti` con la stessa email e una password
- **Then** ricevo `409` e nessun secondo account viene creato
- **And** all'account Google non viene aggiunta una password

### S21 — Nessun segreto esposto
**AC:** `AC-US02-01`, `AC-US02-02`, `AC-US02-04`

- **Given** una registrazione completata e una verifica effettuata
- **When** esamino risposte HTTP, log applicativi e tabelle
- **Then** non trovo mai la password in chiaro né l'hash nelle risposte
- **And** i log non contengono password, token o `id_token`
- **And** nel database il token di verifica è presente solo come hash

### S22 — Errore di accodamento dell'email
**AC:** `AC-US02-04`

- **Given** l'outbox non è scrivibile
- **When** invio una registrazione valida
- **Then** ricevo `503`
- **And** la transazione viene annullata: nessun account, token o voce parziale

> Il comportamento dipende dalla decisione `C-17`.

---

## 8. Tracciabilità

| AC | Scenari | Endpoint |
| :--- | :--- | :--- |
| `AC-US02-01` | S01, S02, S21 | `POST /utenti` |
| `AC-US02-02` | S01–S08, S18, S20, S21 | `POST /utenti` |
| `AC-US02-03` | S06, S07, S19 | `POST /utenti`, `POST /utenti/google` |
| `AC-US02-04` | S01, S09–S15, S21, S22 | `POST /utenti`, `POST /utenti/verifica-email`, `POST /utenti/verifica-email/reinvio` |
| `AC-US02-05` | S16–S20 | `POST /utenti/google`, `POST /utenti` |

**Definition of done backend (specifica US-02, aggiuntiva rispetto alla DoD di progetto):** un test di integrazione Jest + Supertest per
ogni scenario, con database MariaDB di test e reset tra i casi. Le dipendenze
di test e lo script `test` non esistono ancora (`C-20`).

**Definition of done frontend (specifica US-02, aggiuntiva rispetto alla DoD di progetto):** schermata `MU-Fig.2` con validazione locale,
gestione dei `409`, messaggio "controlla la tua email", schermata di esito
verifica e pulsante di reinvio; conformità WCAG 2.1 AA e localizzazione
it/en/de. Il tooling di test frontend non è dichiarato nell'intent.

---

## 9. Aree di concern

Le voci con **Bloccante = sì** vanno decise prima di implementare, perché
cambiano contratto, schema o test.

| ID | Tipo | Descrizione e impatto | Default proposto | Bloccante |
| :--- | :--- | :--- | :--- | :--- |
| `C-01` | Ambiguità | La richiesta cita `AC-US04-xx`, ma `US-04` è la lista della spesa. Gli AC pertinenti sono `AC-US02-01…05`. | Usare `AC-US02-xx` | No, confermare |
| `C-02` | Convenzione | `AGENTS.md` prevede `specs/accesso-autenticazione/us-02-registrazione-cittadino/`; la specifica è stata richiesta in `specs/registrazione-cittadino/`. | Mantenere il path richiesto e aggiungere un rimando nell'area | No |
| `C-03` | Requisito mancante | L'intent (domanda 3) non quantifica la robustezza della password né la scadenza del link di reset. Senza policy i test di S04 non sono deterministici. | Min 8, max 128, almeno una lettera e una cifra; link reset fuori scope | **Sì** |
| `C-04` | Requisito mancante | L'intent (domanda 4) chiede se modellare subito lo stato account. La scelta cambia lo schema e la precondizione del login. | Enum `in_attesa/attivo/sospeso`, senza flusso di sospensione | **Sì** |
| `C-05` | Conflitto di contratto | L'endpoint esistente usa `pw`; la specifica propone `password` nel body e mantiene `pw` come colonna hash. `AGENTS.md` vieta rinomini non richiesti. | `password` nel contratto API, `pw` nel database; breaking change accettato perché non esistono client | **Sì** |
| `C-06` | Conflitto di sicurezza | `PATCH /utenti` è pubblico e scrive `pw` in chiaro. Resta un percorso che aggira l'invariante "password sempre hash" e l'autorizzazione per ruolo. | Rimuovere o riscrivere la rotta in `US-01`/profilo prima del rilascio | **Sì** |
| `C-07` | Conflitto diretto | L'intent vuole l'invio email simulato (outbox/log) ma vieta token e password nei log. Un outbox che contiene il link è un segreto persistente. | Outbox solo in sviluppo, mai loggata, esclusa dalla produzione; in alternativa il token è restituito solo con flag `DEV` | **Sì** |
| `C-08` | Ambiguità | Il link di verifica viene aperto da un client email: serve `GET` (deep link o pagina web) o `POST`? Un token in query string finisce in log e referrer. | `POST` con token nel body + deep link `qualit://verifica-email`; pagina web fuori scope | **Sì** |
| `C-09` | Dipendenza assente | La verifica dei token Google e gli audience per piattaforma non sono nello stack; `google-auth-library` non è installata e non esiste `GOOGLE_CLIENT_IDS`. | Aggiungere la libreria e la variabile, con audience multiple | **Sì** |
| `C-10` | Ambiguità | Per un account Google già esistente questo endpoint deve rispondere `409` o autenticare? Il login Google è di `US-01`. | `409`; il login è `US-01` | No |
| `C-11` | Ambiguità | Dopo registrazione o conferma non viene emesso alcun JWT (`AC-US02-04` impone la conferma prima dell'accesso). | Nessun auto-login; il client porta alla schermata di login | No |
| `C-12` | Requisito mancante | Limiti di reinvio e rate limiting non sono definiti (intent, domanda 5). Servono per `429` e per evitare abusi. | 1 reinvio/60 s per email; limite per IP in memoria solo in sviluppo | No |
| `C-13` | Fuori scope ma impattante | Provider SMTP, template e coda reale non sono decisi. L'outbox è solo una simulazione. | Outbox DB in sviluppo, invio reale fuori scope | No |
| `C-14` | Ambiguità di contratto | La convenzione prevede solo `{ "error": "..." }`, senza codici. Un client multilingua (RNF8) non può tradurre messaggi italiani e i test non possono distinguere i casi in modo stabile. | Aggiungere `codice` stabile accanto a `error`, oppure mappare i messaggi lato client | **Sì** |
| `C-15` | Ambiguità dati | La collation `utf8mb4_unicode_ci` è case- e accent-insensitive: `josé@x.it` e `jose@x.it` collidono. | Normalizzare minuscolo + trim e documentare la collisione per accenti | No |
| `C-16` | Ambiguità UX/API | `MU-Fig.2` include "Confirm Password", ma il server non lo richiede. | Solo validazione client; il server ignora campi sconosciuti | No |
| `C-17` | Ambiguità transazionale | Se l'accodamento email fallisce, la registrazione deve fallire o restare valida con reinvio? | Fallire con rollback e `503` | No |
| `C-18` | Migrazione dati | La tabella attuale non ha `nome`/`cognome`: `NOT NULL` non è applicabile senza backfill. | Riscrivere `schema.sql` e azzerare i dati di prototipo (consentito dall'intent) | **Sì** |
| `C-19` | Conflitto nei dati di prova | `seed.sql` contiene password in chiaro, incompatibili con l'hashing e con il login. | Riscrivere il seed con hash e nome/cognome | **Sì** |
| `C-20` | Lacuna di tooling | Jest/Supertest sono nello stack ma assenti da `package.json`; non esiste script `test` né database di test. La DoD richiede test di integrazione per ogni AC. | Introdurre dipendenze, script e setup DB di test | **Sì** |
| `C-21` | Documentazione | `docs/oas3.yaml` è un segnaposto e la sezione 8 dei requisiti non contiene ancora queste decisioni. Ogni scelta normativa va registrata come `CH-ACC-07+`, non applicata in silenzio. | Aggiornare OAS e registrare le change dopo approvazione | No |
| `C-22` | Conflitto futuro | Un account solo Google ha `pw = NULL`: non può usare il cambio password di `US-01`, che richiede la password attuale. Il reset potrebbe crearla, ma non è specificato. | Rinviare a `US-01`; lo schema consente già `pw` NULL | No |
| `C-23` | Privacy | La registrazione con email duplicata risponde `409` e quindi rivela l'esistenza di un account cittadino; il reinvio invece è generico. | Accettare il `409` perché richiesto da `AC-US02-02` | No |
| `C-24` | Validazione | Regole di `nome`/`cognome` (cifre, lunghezza, caratteri Unicode) non sono specificate nei requisiti. | 1–100 caratteri, lettere/spazi/apostrofi/trattini | No |
| `C-25` | Ambiguità Google | `given_name`/`family_name` possono mancare o essere assenti per scope ridotti. | Richiedere lo scope `profile`; in assenza, `401` senza creare l'account | **Sì** |
| `C-26` | Mockup | `MU-Fig.2` include "Confirm Password" e il pulsante Google; `CH-ACC-04` ha spostato via/telefono al profilo. Va confermato che il mockup sia già allineato (intent, domanda 8). | Considerare `MU-Fig.2` allineata; nessuna rigenerazione | No |
| `C-27` | Dipendenza infrastrutturale | HTTPS/TLS 1.3, header di sicurezza e rate limiting per IP dipendono dal deployment, non dal codice Express. | Demandare all'infrastruttura; documentare in OAS | No |
| `C-28` | Errore JSON | Express 5, con body JSON malformato, restituisce una risposta HTML predefinita: viola la convenzione `{ "error": "..." }`. | Aggiungere un error handler JSON dedicato | No |

### 9.1 Sintesi delle decisioni bloccanti

1. Policy password (`C-03`).
2. Modellazione dello stato account (`C-04`).
3. Nome del campo API e compatibilità con `pw` (`C-05`).
4. Destino di `PATCH /utenti` in chiaro (`C-06`).
5. Gestione del token nell'outbox di sviluppo (`C-07`).
6. Trasporto del link di verifica (`C-08`).
7. Verifica Google: libreria, audience, variabili (`C-09`, `C-25`).
8. Formato errori e codici per la localizzazione (`C-14`).
9. Migrazione/azzeramento dati e seed (`C-18`, `C-19`).
10. Tooling di test (`C-20`).

### 9.2 Esiti di chiusura (task T-01 del plan, sessione di riallineamento 2026-12-15)

I default storici della tabella §9 sono superati dalle decisioni Q1–Q12 del
plan, registrate in `docs/requirements.md` §8 come `CH-ACC-07`…`CH-ACC-13`
(stato "Locale — DONE"). In particolare:

| Concern | Esito |
| :--- | :--- |
| `C-03` | **Chiuso da `CH-ACC-07`**: policy OWASP ASVS 5.0 L2 — min 8, max 128, nessuna composizione (la regola "almeno una lettera e una cifra" della tabella è superata), blocco password comuni. |
| `C-04` | **Chiuso da `CH-ACC-09`**: enum `in_attesa`/`attivo`/`sospeso`, nessun flusso di sospensione. |
| `C-05` | **Chiuso da `CH-ACC-12`**: body `password`, colonna DB `pw`. |
| `C-06` | **Chiuso da `CH-ACC-12`**: rimozione dei `PATCH` pubblici (task T-10). |
| `C-07`, `C-08` | **Chiusi da `CH-ACC-10`**: outbox solo sviluppo, `POST` + deep link, nessun endpoint di debug. |
| `C-09`, `C-25` | **Chiusi** (Q6 del plan): `google-auth-library`, `GOOGLE_CLIENT_IDS`, `given_name`/`family_name` obbligatori; task T-09. |
| `C-12` | **Chiuso da `CH-ACC-08`**: solo cooldown reinvio 60 s su DB; §4.1/§4.2 non prevedono più `429` generico. |
| `C-14` | **Chiuso da `CH-ACC-11`**: campo `codice` in tutte le tabelle errori di §4. |
| `C-18`, `C-19` | **Chiusi** (Q8): `schema.sql`/`seed.sql` riscritti senza migrazione; task T-04/T-05. |
| `C-20` | **Chiuso** (Q9, D1 in `AGENTS.md` §11): Jest + Supertest + `cross-env`; task T-03. |
| `C-01`, `C-02`, `C-10`, `C-11`, `C-13`, `C-15`, `C-16`, `C-17`, `C-21`, `C-22`, `C-23`, `C-24`, `C-26`, `C-27`, `C-28` | **Chiusi con i default non bloccanti** accettati in Q12 (detaglio nel plan §1). |

---

## 10. Impatti sugli artefatti

| Artefatto | Intervento |
| :--- | :--- |
| `backend/src/routes/utenti.js` | Riscrittura di `POST /utenti`, nuove rotte di verifica e Google, rimozione/scrittura protetta del `PATCH` |
| Nuovi moduli backend | Hashing `scrypt`, token, client Google, outbox: da collocare secondo le convenzioni esistenti, senza introdurre livelli non decisi |
| `database/schema.sql` | Nuova tabella `utente`, `token_verifica_email`, `email_outbox` |
| `database/seed.sql` | Dati con hash, nome, cognome, stato |
| `backend/.env.example` | `GOOGLE_CLIENT_IDS` (e in futuro i segreti JWT di `US-01`) |
| `backend/package.json` | Dipendenze Google e Jest/Supertest, script `test` |
| `docs/oas3.yaml` | Contratto dei quattro endpoint, schemi ed errori |
| `docs/requirements.md` §8 | Registrazione delle decisioni come `CH-ACC-07+` |
| `AGENTS.md` | Aggiornare lo stato di `specs/` e le dipendenze effettivamente introdotte |
