# Intent: Gestione accessi e autenticazione
Autore: Team Quali.T. Stato: approvato (sessione di riallineamento SDD, 2026-12-15; decisioni Q1–Q12 del plan US-02 registrate come `CH-ACC-07`…`CH-ACC-13` in `docs/requirements.md` §8).

## Problema

Quali.T deve gestire tre tipologie di account — cittadino, negozio e operatore — ma oggi l'unica parte applicativa presente è un backend parziale: `POST /utenti` crea un account cittadino con sola email e password in chiaro, senza nome, cognome, verifica dell'email, autenticazione, ruoli né interfacce. Mancano JWT, hashing delle password, invio email, accesso con Google, cambio e recupero password, oltre ai client Flutter e Vue.

Di conseguenza:

- il cittadino non può completare una registrazione credibile, confermare l'email, accedere all'app e gestire il proprio profilo;
- il negoziante non può registrare l'attività, accedere alla propria area separata e mantenere aggiornato il profilo del negozio;
- l'operatore non può accedere al pannello di moderazione con l'account condiviso del comune;
- non esiste una separazione affidabile dei ruoli, quindi le funzionalità riservate non sono protette e le stesse credenziali non hanno un comportamento definito quando una email è usata sia come cittadino sia come negozio.

L'epica copre `US-01`, `US-02` e `US-06` e deve colmare questa lacuna con flussi completi, verificabili e separati per ruolo, dall'interfaccia al database.

## Risultato atteso

Al completamento dell'epica il comportamento osservabile è il seguente.

- **Cittadino (app mobile Flutter):** si registra con nome, cognome, email e password oppure con l'identità Google; riceve e conferma l'email (per la registrazione con password); dopo l'attivazione accede all'app; consulta e aggiorna il proprio profilo; cambia la password e, se la dimentica, la reimposta tramite link email. Le funzionalità riservate ai cittadini sono accessibili solo con una sessione valida.
- **Negoziante (web business Vue):** registra il negozio con denominazione, indirizzo univoco (via e civico), orari e recapiti; accede tramite una pagina di login separata da quella dei cittadini; consulta e aggiorna i dati del profilo del negozio. L'email del negozio è indipendente da quella di un eventuale account cittadino con lo stesso indirizzo.
- **Operatore (pannello web):** accede con l'account unico e condiviso del comune tramite una superficie separata e può cambiare la password; l'accesso abilita solo le funzionalità di competenza.
- **Sistema:** ogni superficie di accesso è separata per ruolo; il ruolo autenticato è riconosciuto dal sistema e usato per autorizzare le richieste; le password sono sempre salvate come hash; le sessioni sono token JWT con scadenza; gli errori di autenticazione non rivelano se sia errata l'email o la password; la registrazione con un'email già usata da un altro ruolo è consentita senza ambiguità e senza condividere le credenziali.
- **Valore end-to-end:** ogni user story produce un risultato osservabile per l'utente finale (schermata, API e persistenza), non solo un endpoint backend.

## Attori

- **Cittadino** (principale): si registra, conferma l'email, accede e gestisce il proprio account dall'app mobile.
- **Negoziante** (principale): registra l'attività e accede all'area business da web.
- **Operatore del comune** (principale): usa l'account condiviso per accedere all'area di moderazione.
- **Google** (secondario, sistema esterno): fornisce l'identità per registrazione e accesso dei cittadini.
- **Email Server** (secondario, sistema esterno): recapita le email di conferma e di reimpostazione password.
- **App mobile Flutter, web business Vue e pannello operatore** (canali client): presentano le superfici separate per ruolo.

## Riferimenti

- Requisiti funzionali: `RF1`, `RF2`, `RF4`, `RF5`.
- Requisiti non funzionali: `RNF5`, `RNF6`, `RNF7`, `RNF8`, `RNF10`, `RNF12`.
- Use case: `UC-03`, `UC-04`, `UC-07`.
- User story: `US-01`, `US-02`, `US-06`.
- Acceptance criteria: `AC-US01-01` ... `AC-US01-07`, `AC-US02-01` ... `AC-US02-05`, `AC-US06-01` ... `AC-US06-04`.
- Mockup: `MU-Fig.1b`, `MU-Fig.1c`, `MU-Fig.2`, `MU-Fig.3`, `MU-Fig.4`, `MU-Fig.16`, `MU-Fig.19`, `MU-Fig.25`.
- Change registrate: `CH-ACC-01` ... `CH-ACC-14` (sezione 8 di `docs/requirements.md`).

## Vincoli

- **Modello account:** tre tipologie separate (`cittadino`, `negozio`, `operatore`) con credenziali proprie. L'email è unica all'interno della stessa tipologia, mentre la stessa email è ammessa tra cittadino e negozio senza unicità incrociata; le password dei due profili sono indipendenti. L'operatore è unico e condiviso. Il ruolo deriva dalla superficie e dall'endpoint di accesso, non da una scelta ambigua nello stesso form.
- **Separazione UX:** pagine di login e schermate riservate distinte per cittadino, negozio e operatore, coerentemente con `MU-Fig.3` (mobile) e `MU-Fig.25` (business/operatore).
- **Stack:** backend Node.js, Express 5, ES Modules e MariaDB secondo le convenzioni esistenti; app mobile Flutter; web business e pannello operatore in Vue.js. Il web Vue esiste già in `frontend/` (mock in collegamento alle API, registrazione negozio collegata su `feature/us-06`); l'app mobile Flutter (`mobile/`) è introdotta dall'epica con US-02 e resta da realizzare.
- **Password:** hash con `crypto.scrypt` di `node:crypto`, salt casuale per utente, formato con parametri codificati `scrypt$16384$8$1$<salt>$<hash>` (decisione D2 in `AGENTS.md` §11); nessuna password in chiaro e nessun segreto nei log.
- **Sessione:** JWT firmato, access token inviato come `Authorization: Bearer`, claim con soggetto e tipologia di account, scadenza di 1 ora, nessun refresh token; logout lato client; endpoint protetti con verifica del ruolo. L'eventuale invalidazione dei token dopo cambio o reset password è demandata alla specifica.
- **Verifica email:** obbligatoria prima del primo accesso per gli account con password; token monouso con scadenza di 24 ore e possibilità di reinvio. In sviluppo l'invio è simulato (outbox/log); SMTP reale e template definitivi sono fuori scope.
- **Google:** registrazione e accesso riservati ai cittadini; l'email fornita da Google è considerata verificata; nessun collegamento automatico a un account locale esistente con la stessa email. Client ID e segreti per piattaforma sono configurazione esterna al codice.
- **Cambio e recupero password:** il cambio richiede la password attuale; il recupero avviene tramite link monouso inviato all'email associata; entrambi applicano le stesse regole di robustezza della registrazione.
- **Privacy e sicurezza:** minimizzazione dei dati, da Google si acquisiscono solo i dati necessari (nome, cognome, email), nessuna profilazione, token e password esclusi dai log (`RNF5`, `RNF12`).
- **Accessibilità e localizzazione:** WCAG 2.1 AA, italiano predefinito con inglese e tedesco per l'app mobile e cambio lingua immediato, Android 10+ e iOS 15+, browser desktop per il web (`RNF6`, `RNF7`, `RNF8`, `RNF10`).
- **Convenzioni esistenti:** un router per risorsa, query parametrizzate, errori JSON nella forma `{ "error": "..." }`, messaggi in italiano e citazione degli identificatori nei commenti.
- **Schema dati:** l'epica è proprietaria dello schema; sono ammesse nuove tabelle e colonne e la ristrutturazione delle tabelle esistenti, mantenendo naming italiano e senza vincoli di compatibilità con i dati di prototipo.
- **Documentazione:** `docs/oas3.yaml` va compilato come contratto delle API dell'epica; ogni modifica normativa è tracciata nella sezione 8 di `docs/requirements.md`.
- **Definition of done specifica dell'epica (aggiuntiva rispetto alla DoD di progetto in `.github/pull_request_template.md`):** test di integrazione Jest e Supertest per ogni acceptance criterion backend; verifica delle schermate rispetto ai mockup e ai criteri di accessibilità. Il tooling di test frontend non è ancora dichiarato nello stack.
- **Fuori scope:** moderazione e sospensione account (`US-10`), eliminazione account, 2FA, login social diversi da Google, collegamento Google/account locale, refresh token e revoca centralizzata delle sessioni, invio SMTP reale, provisioning self-service dell'operatore e funzionalità di ruoli non previsti.

## Domande aperte

1. **Google per i negozianti:** l'epica limita Google ai cittadini. Se deve valere anche per i negozi serve una change e una diversa gestione dei dati obbligatori dell'attività.
2. **Invalidazione sessione:** dopo cambio o reset password occorre invalidare i JWT già emessi? La risposta determina se introdurre un versionamento del token o un timestamp della password.
3. **Policy password (chiusa):** OWASP ASVS 5.0 Level 2 V6 — minimo 8, massimo 128 caratteri, nessuna regola di composizione, blocco delle password comuni (`CH-ACC-07`); la scadenza del link di reset resta da quantificare in US-01.
4. **Stato account (chiusa):** enum `in_attesa`/`attivo`/`sospeso` per il cittadino (`CH-ACC-09`); per il negozio US-06 nasce `attivo` alla registrazione (decisione sulla issue #2, 2026-12-15), nessun flusso di verifica email per il negozio in questa epica.
5. **Email:** provider, template e limiti di reinvio/rate limiting dipendono da una decisione infrastrutturale non ancora presa.
6. **Dati negozio e geocoding (chiusa per US-06):** campi `via`/`civico`/`comune`/`cap`, orari e recapiti; univocità a quattro campi e geocodifica server-side obbligatoria con coordinate persistite (`CH-ACC-14`, spec US-06). P.IVA e referente restano fuori dall'API finché non normati.
7. **Test frontend:** per l'app Flutter il tooling è deciso nel plan US-02 (`flutter_test` + test di accessibilità); per il web Vue non è ancora dichiarato nello stack e va deciso prima della chiusura dell'epica.
8. **Conflitto mockup/requisiti:** `MU-Fig.2` è stata allineata a `US-02` (nome e cognome obbligatori, via spostata al profilo); resta da confermare con il team che il mockup originale non debba essere rigenerato.
