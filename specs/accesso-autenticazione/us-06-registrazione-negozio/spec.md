# Specifica tecnica - US-06 Registrazione e gestione del profilo negozio

> Spec di target: **implementata e mergiata in `develop` con PR #11** (AC-US06-01…04). Il testo sottostante resta la fotografia di target della sessione TDD.

| Campo | Valore |
| :--- | :--- |
| Area | Accesso e autenticazione (`specs/accesso-autenticazione/intent.md`) |
| User story | `US-06 - Collegamenti: RF1, RF5; UC-07` |
| Acceptance criteria | `AC-US06-01` ... `AC-US06-04` |
| Mockup | `MU-Fig.16` (registrazione), `MU-Fig.19` (dashboard) |
| Fonti | `docs/requirements.md` §2 (`RF1`, `RF5`), §4 (`UC-07`), §5 (`US-06`), §6 (`MU-Fig.16`, `MU-Fig.19`), §8 (`CH-ACC-14`); `database/schema.sql`; `backend/src/routes/negozi.js` |
| Stato | Implementata su `feature/us-06` (sessione TDD US-06, 2026-12-15) |
| Data | 2026-12-09 |

## 1. Scopo e perimetro

La specifica descrive la registrazione di un account negozio e la successiva
consultazione e modifica del relativo profilo, in coerenza con
`RF1`, `RF5` e `UC-07`.

### 1.1 Dentro il perimetro

| AC | Comportamento coperto |
| :--- | :--- |
| `AC-US06-01` | Registrazione con denominazione, indirizzo completo, orari di apertura e recapiti |
| `AC-US06-02` | Verifica dell'univocita dell'indirizzo mediante `via`, `civico`, `comune` e `cap` |
| `AC-US06-03` | Geocoding dell'indirizzo durante la registrazione e salvataggio delle coordinate |
| `AC-US06-04` | Consultazione e modifica del profilo da parte del negozio autenticato |

### 1.2 Fuori perimetro

- Login, emissione JWT e protezione dell'area business (`US-01`).
- Gestione catalogo, promozioni, prenotazioni e dashboard analitica
  (`US-07`, `US-08`).
- Moderazione e sospensione account (`US-10`).
- Elaborazione o persistenza permanente della posizione GPS del cittadino
  (`RNF5`).
- Abbonamento e pagamento della vetrina: il mockup li presenta, ma non sono
  criteri della presente user story.

## 2. Stato attuale e gap

> Nota di allineamento: questa sezione descrive lo stato di partenza per la sessione TDD US-06; i gap elencati sono il lavoro da svolgere, non uno stato già realizzato.

| Elemento | Stato | Gap rispetto a `US-06` |
| :--- | :--- | :--- |
| `POST /negozi` | Implementato | Sessione TDD US-06: campi separati `via`/`civico`/`comune`/`cap`, campo API `password`, geocodifica obbligatoria con coordinate persistite, univocita a quattro campi (`CH-ACC-14`) |
| `GET /negozi/me` | Implementato | Richiede JWT negoziante e restituisce il profilo completo, coordinate incluse |
| `PUT /negozi/me` | Implementato | Aggiorna profilo e posizioni rivalidando indirizzo e geocodifica; duplicato indirizzo -> `409` |
| Tabella `negozio` | Presente | Il profilo ha gia email, password (hash), telefono, tipo e `stato_account` |
| Tabella `pos` | Presente in `schema.sql` | Colonne `via`, `civico`, `comune`, `cap`, `latitudine`, `longitudine`; unica su `via+civico+comune+cap` |
| Frontend `BusinessRegisterView.vue` | Collegato alle API | Form strutturato (indirizzo, tipo, orari per giorno) che invoca `POST /negozi` via `src/api/business.js` e mostra gli errori `400/409/422/503` |
| Dashboard | Prototipo | Mostra dati demo; non e ancora alimentata da `GET /negozi/me` |
| OpenAPI | Presente | Gli endpoint `/negozi` sono documentati in `docs/oas3.yaml` |

## 3. Flussi

### 3.1 Registrazione

1. Il negoziante apre la schermata `MU-Fig.16`.
2. Inserisce denominazione, via, civico, comune, CAP, e-mail, password,
   telefono facoltativo, tipo di negozio e almeno una posizione con orari.
3. Il server normalizza l'email e valida i campi prima di aprire una
   connessione al database.
4. Il server verifica che la combinazione normalizzata di `via`, `civico`,
   `comune` e `cap` non sia gia associata a un altro negozio.
5. Il server invoca il servizio di geocoding configurato con l'indirizzo
   completo. Se il geocoding fallisce o restituisce un risultato ambiguo,
   interrompe la registrazione con `422`.
6. In una transazione atomica salva negozio, posizioni, orari e coordinate.
7. Risponde `201` con i dati persistiti senza esporre la password.

### 3.2 Consultazione del profilo

1. Il negoziante autenticato invoca `GET /negozi/me`.
2. Il middleware verifica il JWT e il ruolo `negoziante`.
3. Il server restituisce denominazione, recapiti, tipo, posizioni, orari,
   coordinate e stato.

### 3.3 Aggiornamento del profilo

1. Il negoziante invoca `PUT /negozi/me` con i dati modificabili.
2. Il server accetta modifiche a denominazione, telefono, tipo, posizioni
   e orari.
3. Email e password non vengono modificate da questo endpoint.
4. La modifica completa le stesse verifiche di indirizzo e geocoding della
   registrazione. In caso di indirizzo duplicato risponde `409`.
5. Posizioni, orari e coordinate precedenti vengono sostituiti nella stessa
   transazione.

## 4. Endpoint coinvolti

### 4.1 Riepilogo

| Metodo | Path | Stato | AC |
| :--- | :--- | :--- | :--- |
| `POST` | `/negozi` | Esistente da completare | `AC-US06-01`, `AC-US06-02`, `AC-US06-03` |
| `GET` | `/negozi/me` | Esistente da completare | `AC-US06-04` |
| `PUT` | `/negozi/me` | Esistente da completare | `AC-US06-04` |

### 4.2 `POST /negozi`

Body richiesto:

```json
{
  "nome": "Negozio locale",
  "email": "negozio@example.it",
  "pw": "password",
  "telefono": "0461122334",
  "tipo": "permanente",
  "posizioni": [
    {
      "via": "Via Roma",
      "civico": "10",
      "comune": "Trento",
      "cap": "38122",
      "orari": [
        {
          "g_set": "lun",
          "ora_aper": "08:00",
          "ora_chius": "18:00"
        }
      ]
    }
  ]
}
```

Valori attesi:

- `201`: negozio creato; restituisce il profilo persistito;
- `400`: campo obbligatorio, formato o orario non valido;
- `409`: email negozio oppure indirizzo duplicato;
- `422`: geocoding non riuscito o indirizzo ambiguo;
- `500`: errore interno.

Il campo API rimane `pw` finche una change separata non introduce il nome
canonico `password`; la colonna di persistenza resta `pw` con valore hash.
`nome`, `email`, `tipo` e `posizioni` sono obbligatori. `telefono` e un
eventuale campo `referente` sono facoltativi.

### 4.3 `GET /negozi/me`

Richiede `Authorization: Bearer <token>` con claim `role = "negoziante"`.

- `200`: profilo completo;
- `401`: token assente, scaduto o non valido;
- `403`: token di un ruolo diverso;
- `404`: negozio associato al token non trovato.

### 4.4 `PUT /negozi/me`

Accetta gli stessi dati modificabili della registrazione. Non accetta
`email` o `pw`.

- `200`: profilo aggiornato;
- `400`: dati non validi;
- `401`/`403`: autenticazione o ruolo non valido;
- `409`: indirizzo gia registrato da un altro negozio;
- `422`: geocoding non riuscito o ambiguo.

## 5. Modello dati

### 5.1 Tabella `negozio`

Conserva il profilo del negozio: identificatore, denominazione, email,
password hash, telefono, tipo e stato account.

| Campo | Vincolo | US |
| :--- | :--- | :--- |
| `id_negozio` | PK, auto increment | `AC-US06-01` |
| `nome` | `NOT NULL`, massimo 255 caratteri | `AC-US06-01` |
| `email` | `NOT NULL`, unica tra i negozi | `RF1`, `US-06` |
| `pw` | `NOT NULL`, hash scrypt | `RF1`, `RNF12` |
| `telefono` | Nullable, massimo 20 caratteri | `AC-US06-01` |
| `tipo` | `temporaneo` o `permanente` | `AC-US06-01` |
| `stato_account` | `attivo` o `sospeso` | `US-10`, fuori scope |

L'unicita email e limitata alla tabella `negozio`; non e vincolata rispetto
alla tabella `utente`.

### 5.2 Tabella `pos`

La tabella rappresenta un indirizzo fisico normalizzato:

| Campo | Vincolo |
| :--- | :--- |
| `via` | `NOT NULL`, massimo 255 caratteri |
| `civico` | `NOT NULL`, massimo 20 caratteri |
| `comune` | `NOT NULL`, massimo 255 caratteri |
| `cap` | `NOT NULL`, 5 cifre |
| `latitudine` | DECIMAL, vincolata a [-90, 90] |
| `longitudine` | DECIMAL, vincolata a [-180, 180] |

La chiave unica e composta da `via`, `civico`, `comune` e `cap`. Prima
dell'inserimento le parti testuali vengono normalizzate con trim e spazi
interni coerenti. L'indirizzo normalizzato non distingue negozi diversi nello
stesso edificio: tale caso richiede una change aggiuntiva con interno/lotto.

### 5.3 Tabelle `pos_neg` e `orario_gior`

- `pos_neg` collega una posizione a un negozio;
- `orario_gior` contiene un solo intervallo per giorno e posizione;
- la combinazione `(fk_pos, g_set)` e unica;
- `ora_aper < ora_chius`.

## 6. Regole trasversali

### 6.1 Validazione

- `nome`, `via`, `civico`, `comune` e `cap` sono obbligatori;
- email valida e normalizzata con trim e minuscolo;
- password e hashata con scrypt prima della persistenza;
- il telefono e opzionale e ha massimo 20 caratteri;
- `tipo` puo essere solo `temporaneo` o `permanente`;
- ogni posizione richiede almeno un orario valido;
- i giorni ammessi sono `lun`, `mar`, `mer`, `gio`, `ven`, `sab`, `dom`;
- gli orari accettano `HH:mm` o `HH:mm:ss`;
- un indirizzo duplicato viene rilevato con indice database e controllato anche
  prima della chiamata di geocoding.

### 6.2 Geocoding

Il geocoding avviene dal server con un indirizzo completo:
`via + civico + comune + CAP`.

- il provider e configurato tramite variabile d'ambiente;
- la richiesta usa solo i dati necessari alla geolocalizzazione;
- il risultato deve essere deterministico o presentare un solo match affidabile;
- latitudine e longitudine vengono persistite solo dopo esito positivo;
- un errore del provider fa fallire la richiesta con `503`;
- un indirizzo non trovato o ambiguo fa fallire la registrazione con `422`;
- chiavi e credenziali del provider non entrano nel codice o nei log.

### 6.3 Password e sicurezza

- nessuna password in chiaro nel database o nei log;
- token JWT accettati solo con ruolo `negoziante`;
- sali casuali e hash scrypt per ogni password;
- nessuna modifica di email o password tramite `PUT /negozi/me`;
- risposte di errore JSON nella forma `{ "error": "..." }`.

### 6.4 Transazioni e concorrenza

Registrazione e aggiornamento sono operazioni transazionali. Il server deve
gestire `ER_DUP_ENTRY` distinguendo email e indirizzo. Due richieste concorrenti
con lo stesso indirizzo possono produrre una sola registrazione.

## 7. Scenari Given-When-Then

### S01 - Registrazione valida

**AC:** `AC-US06-01`, `AC-US06-03`

- **Dato** un modulo compilato con tutti i dati obbligatori;
- **Quando** il server riceve `POST /negozi`;
- **Allora** geocodifica l'indirizzo, salva negozio e posizioni in una
  transazione e restituisce `201` con coordinate.

### S02 - Campi obbligatori mancanti

**AC:** `AC-US06-01`

- **Dato** un body privo di nome, indirizzo, email, password o orari;
- **Quando** viene inviata la registrazione;
- **Allora** risponde `400` prima di accedere al database.

### S03 - Indirizzo duplicato

**AC:** `AC-US06-02`

- **Dato** un negozio gia registrato allo stesso `via/civico/comune/cap`;
- **Quando** viene inviato un secondo negozio con lo stesso indirizzo;
- **Allora** risponde `409` con errore indirizzo e non modifica i dati.

### S04 - Email duplicata tra negozi

**AC:** `AC-US06-01`

- **Dato** un indirizzo valido ma un'email gia associata a un negozio;
- **Quando** viene inviata la registrazione;
- **Allora** risponde `409` con errore email.

### S05 - Email gia usata da un cittadino

**AC:** `AC-US06-01`, `RF1`

- **Dato** la stessa email associata a un cittadino;
- **Quando** un negozio usa quella email;
- **Allora** la registrazione negozio viene comunque consentita perche
  l'unicita e separata per ruolo.

### S06 - Conflitto via/CAP

**AC:** `AC-US06-02`

- **Dato** uno stesso civico ma due vie differenti;
- **Quando** viene registrato un negozio;
- **Allora** l'indirizzo e valido e distinto se via/comune/CAP differiscono.

### S07 - Orario invalido

**AC:** `AC-US06-01`

- **Dato** un orario con giorno duplicato o chiusura precedente all'apertura;
- **Quando** viene inviata la registrazione;
- **Allora** risponde `400`.

### S08 - Geocoding riuscito

**AC:** `AC-US06-03`

- **Dato** un indirizzo completo associato a un unico risultato geografico;
- **Quando** il provider restituisce latitudine e longitudine;
- **Allora** le coordinate vengono salvate con il negozio.

### S09 - Geocoding fallito

**AC:** `AC-US06-03`

- **Dato** un indirizzo non trovato o ambiguo;
- **Quando** il provider restituisce esito negativo;
- **Allora** la registrazione resta non confermata e risponde `422`;
  nessun negozio viene creato.

### S10 - Provider indisponibile

**AC:** `AC-US06-03`

- **Dato** un provider di geocoding non raggiungibile;
- **Quando** viene inviata la registrazione;
- **Allora** risponde `503` senza salvataggi parziali.

### S11 - Consultazione profilo

**AC:** `AC-US06-04`

- **Dato** un negozio autenticato;
- **Quando** invoca `GET /negozi/me`;
- **Allora** riceve `200` con dati, posizioni, orari e coordinate.

### S12 - Profilo di altro ruolo

**AC:** `AC-US06-04`

- **Dato** un token cittadino;
- **Quando** invoca una rotta `/negozi`;
- **Allora** riceve `403`.

### S13 - Aggiornamento valido

**AC:** `AC-US06-04`

- **Dato** un negozio autenticato;
- **Quando** invia `PUT /negozi/me` con dati validi;
- **Allora** aggiorna denominazione, recapiti, posizioni e orari e risponde
  `200`.

### S14 - Modifica email o password

**AC:** `AC-US06-04`

- **Dato** un body che contiene `email` o `pw`;
- **Quando** viene invocato `PUT /negozi/me`;
- **Allora** risponde `400` e non modifica i dati sensibili.

### S15 - Nessun segreto esposto

**AC:** `AC-US06-01`, `AC-US06-04`

- **Dato** una registrazione o una consultazione riuscita;
- **Quando** viene costruita la risposta;
- **Allora** password hash, token e credenziali geocoding non sono esposti.

## 8. Tracciabilita

| AC | Scenari | Endpoint |
| :--- | :--- | :--- |
| `AC-US06-01` | S01, S02, S04, S05, S07, S15 | `POST /negozi` |
| `AC-US06-02` | S03, S06 | `POST /negozi`, `PUT /negozi/me` |
| `AC-US06-03` | S01, S08, S09, S10 | `POST /negozi`, `PUT /negozi/me` |
| `AC-US06-04` | S11, S12, S13, S14, S15 | `GET /negozi/me`, `PUT /negozi/me` |

**Definition of done backend (specifica US-06, aggiuntiva rispetto alla DoD di progetto):** test node/Jest per validazione, conflitti,
geocoding, transazioni e autorizzazione; nessun test deve usare una password
in chiaro nel database.

**Definition of done frontend (specifica US-06, aggiuntiva rispetto alla DoD di progetto):** schermata coerente con `MU-Fig.16`,
validazione locale, gestione degli stati `400/409/422/503`, esito positivo,
accessibilita WCAG 2.1 AA e localizzazione in italiano.

## 9. Aree di concern

| ID | Tipo | Descrizione | Decisione |
| :--- | :--- | :--- | :--- |
| `C-US06-01` | Schema | Via e civico erano precedentemente concatenati nel campo `via`. | Separare `via`, `civico`, `comune`, `cap` |
| `C-US06-02` | Geocoding | Il requisito chiede coordinate ma non un provider. | Usare adapter server configurabile; implementazione concreta da configurare |
| `C-US06-03` | Mockup | `MU-Fig.16` mostra P.IVA e referente, mentre gli AC non li richiedono esplicitamente. | Campi opzionali UI; nessun vincolo DB fino a change dedicata |
| `C-US06-04` | Contratto | Il backend usa `pw`, mentre il frontend usa `password`. | Conservare `pw` per compatibilita e tracciare una change in revisione |
| `C-US06-05` | Login | `POST /negozi` non definisce se emetta un JWT. | Nessun auto-login; il login resta in `US-01` |
| `C-US06-06` | Indirizzo | Piu negozi nello stesso edificio non sono distinguibili dalla sola via/civico/CAP. | Fuori scope finche non esiste un campo interno/lotto |

## 10. Impatti sugli artefatti

- `docs/requirements.md`: non aggiungere requisiti nuovi; registrare le
  decisioni normative che estendono la baseline nella sezione 8;
- `database/schema.sql` e `database/seed.sql`: aggiungere dati indirizzo
  normalizzati e coordinate;
- `backend/src/routes/negozi.js`: completare geocoding e campi indirizzo;
- `backend/src/negozi/negozio.validation.js`: aggiornare i vincoli;
- `frontend/src/view/business/BusinessRegisterView.vue`: sostituire il draft
  locale con chiamata API;
- `docs/oas3.yaml`: aggiungere endpoint `/negozi`, `/negozi/me`;
- Test backend: aggiungere gli scenari S01-S15.
