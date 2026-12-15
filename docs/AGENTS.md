# AGENTS.md — Contesto per le sessioni OpenCode

Questo file descrive il contesto operativo del progetto **Quali.T** per le sessioni
future. Va letto insieme a `README.md` e `docs/requirements.md`. Se un'informazione
qui riportata entra in conflitto con i requisiti, prevalgono i requisiti.

---

## 1. Cos'è Quali.T

Applicazione mobile per la scoperta dei migliori prodotti locali nella città di
Trento: permette di cercare prodotti, trovare chi li vende e prenotarli per il
ritiro in negozio. Il progetto include anche un'applicazione web "business" per i
negozianti e un pannello di moderazione per l'operatore del comune.

Il perimetro è volutamente locale (città di Trento) e il ritiro avviene
esclusivamente in negozio.

---

## 2. Stack e convenzioni

Stack dichiarato nel `README.md`:

| Ambito | Tecnologie |
| :--- | :--- |
| Backend | Node.js, Express, MariaDB, JWT, Docker, Docker Compose |
| Frontend mobile | Flutter |
| Frontend desktop/web | Vue.js |
| Test | Jest, Supertest |

Stato attuale del repository (non tutti gli elementi dello stack sono ancora
presenti):

- `backend/` è l'unica parte applicativa implementata: Node.js con ES Modules
  (`"type": "module"`), Express 5, driver `mariadb`, `dotenv`. Richiede Node >= 24.
- JWT, Docker/Docker Compose, Flutter, Vue.js e Jest/Supertest sono dichiarati
  nello stack ma **non ancora presenti** nel repository: non assumere file,
  configurazioni o dipendenze che non esistono.
- `database/` contiene gli script SQL (`schema.sql`, `seed.sql`, e il prototipo
  `Prototipo_Finale_20261007.sql`).
- `specs/` contiene le specifiche per area funzionale; al momento
  `specs/accesso-autenticazione/intent.md` è vuoto e la cartella
  `specs/accesso-autenticazione/us-02-registrazione-cittadino/` è vuota.

Convenzioni osservabili nel codice esistente (`backend/src/`):

- Backend organizzato per risorsa: un router per risorsa in `src/routes/`
  (es. `src/routes/utenti.js`), montato in `src/app.js` con `app.use("/<risorsa>", router)`.
- `src/index.js` è l'entrypoint: carica `dotenv/config` e avvia il server sulla
  porta `PORT` (default `3000`).
- `src/db.js` espone un pool MariaDB condiviso; le credenziali arrivano dalle
  variabili d'ambiente `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`
  (default: `127.0.0.1`, `3306`, `root`, vuota, `qualit`).
- Query parametrizzate (`?`) tramite `pool.getConnection()` con `release()` nel
  `finally`.
- Risposte ed errori in JSON con forma `{ "error": "..." }` per gli errori;
  status code espliciti (`201`, `400`, `404`, `409`, `500`).
- Commenti e messaggi in italiano; i commenti nel codice citano gli
  identificatori dei requisiti (es. `// US-02 / RF4 / UC-04: ...`).

Non introdurre nuove convenzioni architetturali (livelli, pattern, librerie,
strutture di cartelle) senza una decisione esplicita: questo file documenta solo
ciò che esiste o che è già richiesto.

---

## 3. Vincoli espliciti

Vincoli ricavati da `docs/requirements.md`. Sono requisiti, non suggerimenti.

### Ruoli e account
- Tre tipologie di account: **cittadino**, **negozio**, **operatore**.
- Nessun vincolo di unicità reciproca tra account cittadino e negozio: la stessa
  e-mail può essere associata a entrambi i profili.
- L'account operatore è **unico e condiviso** tra gli addetti del comune.
- L'indirizzo di un negozio (via + civico) deve essere univoco.

### Funzionalità
- Gli utenti non registrati accedono a una versione limitata: lista della spesa
  locale, consultazione negozi e prodotti.
- La lista della spesa è salvata sul dispositivo e consultabile **offline in sola
  lettura**; le operazioni che richiedono il server devono segnalare la limitazione.
- Le prenotazioni riservano temporaneamente la quantità disponibile; il ritiro
  viene confermato dal negoziante; le prenotazioni concluse/scadute restano
  consultabili nello storico.
- Il negoziante può inserire prodotti manualmente o importarli da CSV/JSON, con
  validazione e segnalazione degli errori (fino a 500 prodotti in meno di 5 s).
- Le categorie/tag dei prodotti sono assegnati automaticamente, con possibilità
  di rettifica manuale.
- Le promozioni hanno tipologia, valore (percentuale o prezzo promozionale),
  date di validità ed eventuali condizioni.
- Valutazioni reciproche tra cittadini e negozi, con segnalazione di criticità;
  gli utenti sotto una soglia di rating possono essere bloccati dalla prenotazione.
- L'operatore gestisce le segnalazioni in forma anonimizzata.

### Sicurezza, privacy e accessibilità
- Comunicazioni client-server solo su HTTPS/TLS 1.3; dati personali e credenziali
  conformi al GDPR.
- La posizione GPS non va memorizzata in modo persistente: è elaborata solo in
  memoria per il tempo della richiesta e poi scartata.
- Nessuna profilazione commerciale non autorizzata; nessuno storico persistente
  dei tracciamenti GPS; segnalazioni trattate in forma anonimizzata.
- UI mobile e web conforme a WCAG 2.1 livello AA.
- Lingua italiana predefinita, con inglese e tedesco per l'app mobile e cambio
  lingua immediato.
- App mobile cittadino: Android 10+ e iOS 15+.
- L'interfaccia negoziante deve essere utilizzabile da Chrome, Firefox, Safari ed
  Edge, con le operazioni frequenti a non più di 3 clic dalla dashboard.
- Nessuna sponsorizzazione a pagamento nel posizionamento di negozi e risultati.

### Prestazioni
- Ricerca prodotti/negozi: risposta < 2 s nel 95% delle richieste su 4G/5G.
- Backend: fino a 2.500 utenti contemporanei e almeno 50 transazioni di
  prenotazione/ritiro al minuto, con risposta < 3 s.
- Disponibilità del servizio: 99,5% su base mensile, con manutenzioni programmate
  comunicate con almeno 24 ore di preavviso e di durata massima di un'ora.
- Percorso di ricerca e prenotazione completabile in massimo 4 tocchi/passaggi,
  con SUS >= 75/100.

---

## 4. Dove trovare requisiti e artefatti

| Cosa | Dove |
| :--- | :--- |
| Requisiti funzionali e non funzionali, use case, user story, acceptance criteria, mockup, matrice di tracciabilità | `docs/requirements.md` |
| Documento sorgente D1 (PDF) | `docs/D1-v0.pdf` |
| Schema del database | `database/schema.sql` |
| Dati di esempio | `database/seed.sql` |
| Prototipo/schema consolidato | `database/Prototipo_Finale_20261007.sql` |
| Specifiche per area funzionale | `specs/<area>/` (es. `specs/accesso-autenticazione/`) |
| Specifica di una singola user story | `specs/<area>/<us-slug>/` (es. `specs/accesso-autenticazione/us-02-registrazione-cittadino/`) |
| Specifica OpenAPI 3 delle API | `docs/oas3.yaml` |
| Definition of Done di progetto (canonica; da verificare prima di chiudere issue/PR) | `.github/pull_request_template.md` (sezione "Definition of Done") |
| Diagrammi dei componenti e delle classi (aggiornati a fine sprint) | `docs/diagrams/` (indice: `docs/diagrams/README.md`) |
| Contesto generico e stack | `README.md` |
| Codice backend | `backend/src/` |

Contenuti di `docs/requirements.md`:

1. Descrizione del progetto (problema, soluzione, vantaggi, limiti).
2. Requisiti funzionali `RF1`–`RF15`.
3. Requisiti non funzionali `RNF1`–`RNF12`.
4. Use case `UC-01`–`UC-10` con diagrammi.
5. User story `US-01`–`US-14` con acceptance criteria.
6. Design front-end: mockup `MU-Fig.1a`–`MU-Fig.25`.
7. Traceability matrix RF/RNF → UC → US → AC → Mockup.
8. Gestione delle modifiche post-baseline (`CH-*`).

Il D1 è un **living artifact** dopo la baseline: le modifiche significative vanno
tracciate in GitHub come issue/PR e riportate nella sezione 8 di
`docs/requirements.md`, con impact analysis sugli artefatti successivi (codice e
test solo se già esistenti).

---

## 5. Come citare gli identificatori

Usa sempre gli identificatori esatti e non rinumerarli. Non inventare ID nuovi:
se serve un requisito non presente, va prima discusso e aggiunto ai requisiti con
la procedura di change.

| Tipo | Formato | Esempi |
| :--- | :--- | :--- |
| Requisito funzionale | `RF<n>` senza zeri iniziali | `RF1`, `RF6`, `RF15` |
| Requisito non funzionale | `RNF<n>` | `RNF1`, `RNF11` |
| Use case | `UC-<due cifre>` | `UC-01`, `UC-10` |
| User story | `US-<due cifre>` | `US-01`, `US-14` |
| Acceptance criterion | `AC-US<cifre US>-<due cifre>` | `AC-US01-01`, `AC-US14-02` |
| Mockup | `MU-Fig.<n>` con eventuale lettera | `MU-Fig.1a`, `MU-Fig.15` |
| Change post-baseline | `CH-<sigla>-<n>` | `CH-EASY-01` |

Regole pratiche:

- Un AC appartiene sempre a una US: `AC-US07-03` è il terzo criterio di `US-07`.
  Non usare forme come `AC-07-03` o `US7`.
- Quando colleghi una US ai requisiti, riporta sia RF/RNF sia UC come nella
  sezione 5 dei requisiti, es. `US-02 — Collegamenti: RF1, RF4; UC-04`.
- Nei commenti del codice e nelle specifiche cita gli identificatori in testa alla
  parte interessata, seguendo lo stile già presente:
  `// US-02 / RF4 / UC-04: creazione account cittadino`.
- Nei messaggi di commit, nelle PR e nelle spec indica gli ID impattati
  (es. `feat(utenti): PATCH profilo cittadino [RF4, US-02, AC-US02-01]`).
- Se un requisito non ha artefatti collegati, non inventarne: la matrice di
  tracciabilità ammette collegamenti mancanti solo se non applicabili o motivati.
- Le modifiche a requisiti/UC/US/AC/mockup vanno registrate come change nella
  sezione 8, non applicate silenziosamente.

---

## 6. Template per gli `intent.md`

Ogni area funzionale (epica) in `specs/<area>/` deve avere un file `intent.md`
che descrive il problema e il risultato atteso prima della stesura delle user
story. Usare il seguente template, sostituendo i segnaposto e mantenendo l'ordine
delle sezioni. Nella sezione "Vincoli" va indicata anche l'eventuale Definition
of Done specifica dell'epica, da intendersi come estensione della DoD di
progetto (`.github/pull_request_template.md`), non come sua sostituzione.

```markdown
# Intent: <titolo dell'epica o dell'area funzionale>
Autore: <autore>. Stato: <bozza | in revisione | approvato>.

## Problema
Descrivere la situazione attuale: il bisogno non coperto, le funzionalità o le
user story già esistenti e la lacuna che l'epica deve colmare.

## Risultato atteso
Descrivere il comportamento osservabile al completamento dell'epica: cosa deve
poter fare l'attore, quale stato deve raggiungere il sistema e quali effetti
sono attesi.

## Attori
Elencare gli attori coinvolti indicando per ciascuno il ruolo (principale o
secondario) e la relazione con il sistema.

## Riferimenti
Elencare gli identificatori esistenti coinvolti (RF, RNF, UC, US, AC, mockup)
senza ripeterne il contenuto e senza crearne di nuovi.

## Vincoli
Riportare i limiti che la soluzione deve rispettare: requisiti non funzionali,
regole di dominio, dipendenze da componenti già realizzati ed elementi
esplicitamente fuori scope.

## Domande aperte
Elencare i punti non ancora decisi e, per ciascuno, l'impatto sulla
progettazione o l'artefatto da cui dipende la risposta.
```

---

## 7. Regole operative per la sessione

- Prima di implementare, individua gli identificatori coinvolti e verifica la
  riga corrispondente nella traceability matrix.
- Prima di dichiarare chiuso un issue o una PR, verifica la Definition of Done
  di progetto (`.github/pull_request_template.md`, sezione "Definition of Done")
  voce per voce e riporta l'esito nella tabella AC ↔ verifica della PR; le voci
  non applicabili vanno marcate N/A con motivazione. Le DoD di epica o di user
  story (intent, spec, plan) sono aggiuntive, non sostitutive.
- Nella tabella AC ↔ verifica ogni voce deve citare evidenza riproducibile
  (file di test e caso, comando eseguito con esito, oppure esempio
  richiesta/risposta per una verifica manuale): un'attestazione generica senza
  riscontro non è una verifica.
- Per gli RNF pertinenti documenta metodo, esito e limiti della verifica. Gli
  RNF di misura (prestazioni, scalabilità, accessibilità/SUS) sono di
  competenza delle US-11…US-14: per le altre US vanno marcati N/A con rimando
  a tali US, non spuntati come verificati in locale.
- Se `gh` è installato e autenticato (`gh auth status` positivo), l'agente può
  aprire la PR verso `develop` con il template compilato e verificare gli
  esiti CI (la CI gira anche sui push `feature/**`); l'approvazione resta di
  un altro membro. Il login di `gh` è un atto interattivo dell'utente: non
  inserire mai credenziali in repository, chat o script.
- Non aggiungere dipendenze o scelte architetturali non presenti nello stack o
  non richieste esplicitamente.
- Mantieni italiano per documentazione, commenti, messaggi utente e nomi dei
  campi già esistenti (es. `id_utente`, `pw`, `punti`); non rinominare campi o
  endpoint esistenti senza richiesta esplicita.
- Aggiorna la documentazione solo quando il comportamento cambia; non duplicare
  i requisiti in altri file.
- Considera `specs/` come punto di partenza per nuove specifiche, una cartella per
  area e una per user story, citando gli ID interessati.
- La specifica OpenAPI 3 delle API vive in `docs/oas3.yaml` ed è attualmente solo
  un segnaposto con i metadati. Va compilata da zero, senza derivarla dalle rotte
  già implementate, perché servirà da riferimento per la review delle rotte
  esistenti.
- Segnala esplicitamente le lacune: parti dello stack dichiarate ma assenti,
  specifiche vuote, test non ancora configurati.

---

## 8. Comandi utili

Dal repository:

```powershell
cd backend
npm install
npm start
```

Variabili d'ambiente backend (con default indicati in `src/db.js` e
`src/index.js`): `PORT`, `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`,
`DB_NAME`.

Al momento `backend/package.json` espone solo lo script `start`: non esistono
script di test, lint o build. Non inventarli senza richiesta.
