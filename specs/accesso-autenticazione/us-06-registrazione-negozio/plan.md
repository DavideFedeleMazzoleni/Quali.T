# Piano di implementazione - US-06 Registrazione e gestione del profilo negozio

> Spec di target: **implementata e mergiata in `develop` con PR #11** (AC-US06-01…04). Il testo sottostante resta la fotografia di target della sessione TDD.

| Campo | Valore |
| :--- | :--- |
| Specifica | `specs/accesso-autenticazione/us-06-registrazione-negozio/spec.md` |
| Intent | `specs/accesso-autenticazione/intent.md` |
| User story | `US-06 - Collegamenti: RF1, RF5; UC-07` |
| Acceptance criteria | `AC-US06-01` ... `AC-US06-04` |
| Branch di lavoro | `feature/us-06` |
| Riferimento estetico | `MU-Fig.16`, `MU-Fig.19` |
| Stato | Completato e mergiato in `develop` con PR #11 (2026-12-16) |
| Data | 2026-12-09 |

> **Perimetro.** Backend, database, contratto OpenAPI e integrazione del
> frontend business esistente. Login, JWT e gestione password restano in
> `US-01`. Il geocoding viene completato con un adapter configurabile lato
> server.

## 1. Decisioni recepite

| ID | Decisione | Effetto |
| :--- | :--- | :--- |
| D1 | Indirizzo modellato con `via`, `civico`, `comune`, `cap` | Schema, validazione e conflitti |
| D2 | Unicita indirizzo su via+civico+comune+CAP | Indice unico e test concorrenti |
| D3 | Geocoding automatico durante registrazione e aggiornamento | Coordinate persistite; esiti `422` e `503` |
| D4 | Provider geocoding tramite adapter e configurazione ambiente | Nessuna chiave nel codice |
| D5 | Email non modificabile da `PUT /negozi/me` | Contratto confermato |
| D6 | Password nel corpo mantiene `pw` per compatibilita; persistenza hashata | Nessun valore in chiaro |
| D7 | P.IVA e referente restano campi UI opzionali finche non vengono normati | Nessuna colonna DB nuova |

## 2. Strategia di implementazione

1. Aggiornare prima contratto, DDL e validazione.
2. Scrivere test mirati prima delle modifiche applicative.
3. Mantenere le transazioni in `backend/src/routes/negozi.js`.
4. Isolare il geocoding in un modulo puro/configurabile.
5. Collegare il frontend esistente al backend senza introdurre nuove librerie.
6. Aggiornare OpenAPI e documentazione dopo gli endpoint.

### 2.1 Grafo delle dipendenze

```text
T-01 Contratto e schema
  -> T-02 Validazione
  -> T-03 Geocoding
  -> T-04 POST /negozi
       -> T-05 GET/PUT /negozi/me
            -> T-06 Suite test
                 -> T-07 OpenAPI
                      -> T-08 Frontend Vue
                           -> T-09 Verifica finale
```

## 3. Prerequisiti

| # | Prerequisito | Verifica | Se manca |
| :--- | :--- | :--- | :--- |
| P1 | MariaDB disponibile | `mariadb --version` | Avviare il servizio |
| P2 | Schema ricreabile su database di test | Permesso `CREATE DATABASE` | Chiedere credenziali DB |
| P3 | JWT negoziante disponibile | `US-01` completata o token di test | Usare token firmato in test |
| P4 | Provider geocoding configurato | Variabile ambiente provider valida | Eseguire test con stub prima del rilascio |
| P5 | Node.js >= 24 e npm | `node -v` | Installare Node 24 LTS |

## 4. Mappa dei task

| ID | Task | Dipende da | AC |
| :--- | :--- | :--- | :--- |
| T-01 | Contratto, schema e seed indirizzo/geocoding | - | tutti |
| T-02 | Validazione indirizzo, orari e aggiornamento | T-01 | 01, 02, 04 |
| T-03 | Adapter geocoding e gestione esiti | T-01 | 03 |
| T-04 | Completare `POST /negozi` | T-02, T-03 | 01, 02, 03 |
| T-05 | Completare `GET/PUT /negozi/me` | T-02, T-03, T-04 | 04 |
| T-06 | Suite test backend e registrazione frontend | T-04, T-05 | tutti |
| T-07 | Aggiornare `docs/oas3.yaml` | T-04, T-05 | tutti |
| T-08 | Collegare Vue alla registrazione e al profilo | T-05, T-07 | tutti |
| T-09 | Verifica finale, changelog e traccia | T-06, T-08 | tutti |

## 5. Fase 1 - Contratto e dati

### T-01 - Allineare contratto e schema

File principali:

- `database/schema.sql`
- `database/seed.sql`
- `docs/requirements.md`, se serve una change approvata

Modifiche:

- aggiungere `civico`, `comune`, `latitudine`, `longitudine` a `pos`;
- introdurre indice unico su `via`, `civico`, `comune`, `cap`;
- mantenere `uk_negozio_email`;
- aggiungere vincoli CHECK per coordinate;
- aggiornare i dati seed con indirizzi completi e coordinate valide.

Casi minimi:

- indirizzo completo salvato;
- coordinate in range;
- indirizzo duplicato bloccato;
- stessa email tra cittadino e negozio consentita.

### T-02 - Aggiornare validazione

File principali:

- `backend/src/negozi/negozio.validation.js`

Modifiche:

- richiedere `via`, `civico`, `comune`, `cap`;
- normalizzare trim e spazi;
- mantenere validazione telefoni, tipo e orari;
- vietare `email` e `pw` in `validateAggiornamento`;
- rifiutare body, array e campi posizioni invalidi.

## 6. Fase 2 - Backend

### T-03 - Implementare adapter geocoding

File suggerito:

- `backend/src/negozi/geocoding.js`

Requisiti:

- costruire una query completa da via/civico/comune/CAP;
- esporre una funzione testabile che restituisce latitudine e longitudine;
- restituire esiti distinti: successo, indirizzo ambiguo/non trovato,
  provider non disponibile;
- evitare log di query contenenti dati personali inutili;
- non includere credenziali nel repository.

Test:

- indirizzo valido con singolo risultato;
- zero risultati;
- risultato ambiguo;
- timeout/errori provider;
- coordinate fuori range.

### T-04 - Completare registrazione

File principale:

- `backend/src/routes/negozi.js`

Modifiche:

- eseguire la validazione prima della connessione;
- normalizzare dati indirizzo ed email;
- geocodificare prima della transazione;
- hashare la password;
- salvare posizioni, orari e coordinate in una transazione;
- distinguere conflitti email e indirizzo;
- restituire `201` senza password.

Test:

- registrazione valida;
- campi mancanti;
- email duplicata negozio;
- indirizzo duplicato;
- email condivisa con cittadino;
- geocoding fallito;
- provider indisponibile;
- rollback da errore database.

### T-05 - Completare consultazione e aggiornamento

File principali:

- `backend/src/routes/negozi.js`
- `backend/src/negozi/negozio-context.js`

Modifiche:

- restituire indirizzo completo e coordinate;
- verificare il ruolo in ogni rotta protetta;
- sostituire posizioni e orari in modo atomico;
- geocodificare ogni indirizzo modificato;
- vietare modifica di email e password;
- eliminare posizioni orfane senza toccare posizioni condivise.

Test:

- lettura profilo autorizzata;
- token cittadino respinto;
- aggiornamento valido;
- modifica di email/password respinta;
- indirizzo duplicato;
- geocoding fallito;
- rollback.

## 7. Fase 3 - Test e contratto

### T-06 - Suite backend

File suggeriti:

- `backend/test/negozi.registration.test.js`
- `backend/test/negozio.validation.test.js`
- nuovo test per geocoding e rotte protette

Obiettivo: coprire tutti gli scenari S01-S15. Usare mock del provider e del
pool quando il test non richiede MariaDB reale.

### T-07 - Aggiornare OpenAPI

File:

- `docs/oas3.yaml`

Documentare:

- `POST /negozi`;
- `GET /negozi/me`;
- `PUT /negozi/me`;
- schemi indirizzo, orari e coordinate;
- risposte `400`, `401`, `403`, `409`, `422`, `503`;
- bearer authentication.

## 8. Fase 4 - Frontend Vue

### T-08 - Collegare `BusinessRegisterView.vue`

File:

- `frontend/src/view/business/BusinessRegisterView.vue`
- `frontend/src/view/business/BusinessDashboardView.vue`

Modifiche:

- separare via, civico, comune e CAP nel modulo;
- inviare i dati in formato coerente con `POST /negozi`;
- mostrare indirizzo e dati dal profilo;
- gestire messaggi per validazione, duplicato, geocoding e servizio offline;
- mantenere P.IVA e referente solo se approvati separatamente;
- preservare accessibilita e design responsivo esistente.

Test manuali minimi:

- registrazione riuscita e reindirizzamento;
- indirizzo duplicato;
- campo incompleto;
- provider geocoding indisponibile;
- consultazione e modifica profilo.

## 9. Fase 5 - Chiusura

### T-09 - Verifica finale

Eseguire:

```powershell
cd backend
npm test
```

e verificare manualmente:

- registrazione Vue;
- lettura/modifica profilo;
- mockup desktop;
- WCAG 2.1 AA;
- Chrome, Firefox, Safari ed Edge se disponibili.

Aggiornare:

- specifica;
- requisiti/section 8 solo per change approvate;
- matrice di tracciabilita;
- changelog o issue/PR se la change modifica la baseline.

## 10. Matrice test -> acceptance criteria

| AC | Test |
| :--- | :--- |
| `AC-US06-01` | S01, S02, S04, S05, S07, S15 |
| `AC-US06-02` | S03, S06 |
| `AC-US06-03` | S01, S08, S09, S10 |
| `AC-US06-04` | S11, S12, S13, S14, S15 |

## 11. Rischi e mitigazioni

| Rischio | Impatto | Mitigazione |
| :--- | :--- | :--- |
| Provider geocoding assente o senza credenziali | Blocco AC03 | Adapter stub e configurazione test, fallback senza persistenza solo in test |
| Indirizzo duplicato rilevato solo da vincolo DB | Risposta generica o race | Matching normalizzato e mapping specifico su errore database |
| Schema attuale usa solo `via/cap` | Migrazione incompleta | Riscrivere schema in accordo con US-02/US-06 e aggiornare seed |
| Prototipo Vue non usa API | Registrazione demo | Integration test e sostituzione del draft con fetch |
| Coordinate errate dal provider | Negozio su mappa sbagliata | Ammettere solo match deterministico e risultati in range |

## 12. Definition of Done (specifica US-06)

Questa sezione estende, non sostituisce, la Definition of Done di progetto
(`.github/pull_request_template.md`): prima di chiudere l'issue vanno
verificate entrambe.

- tutti i quattro AC hanno almeno uno scenario e un test;
- registrazione, lettura e aggiornamento funzionano end-to-end;
- indirizzo duplicato e email duplicata producono `409`;
- geocoding riuscito persiste coordinate;
- geocoding fallito non crea dati parziali;
- password mai in chiaro;
- OpenAPI e database sono allineati;
- frontend usa il backend e mostra messaggi comprensibili;
- nessun segreto provider entra nel repository o nei log.
