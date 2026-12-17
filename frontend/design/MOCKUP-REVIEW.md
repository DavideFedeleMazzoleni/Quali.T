# Mockup review — vertical slice prototipo web

Stato: **bozza in revisione** — richiede approvazione umana prima di considerare
chiusa la slice. Riferimenti normativi: `docs/requirements.md` (MU-Fig.15–25,
RNF7) e `DESIGN.md`. Mockup navigabile: `@frontend/design/mockup.html`.

## Perimetro della slice

| Schermata | Mockup normativo | File / rotta prototipo |
| :--- | :--- | :--- |
| Accesso negoziante / operatore | MU-Fig.25 | `frontend/design/mockup.html#screen-login`, `StaffLoginView.vue` (`/business/login`, `/operatori/login`) |
| Registrazione negozio | MU-Fig.16 | `frontend/design/mockup.html#screen-register`, `BusinessRegisterView.vue` (`/business/registrazione`) |
| Dashboard negoziante | MU-Fig.19 | `frontend/design/mockup.html#screen-dashboard`, `BusinessDashboardView.vue` (`/business/dashboard`) |
| Moderazione utenti (operatore) | MU-Fig.22, MU-Fig.23 | `frontend/design/mockup.html#screen-moderation`, `UserModerationView.vue` (`/operatori/utenti`) |

Fuori da questa slice iniziale: landing pubblica (`MU-Fig.15`, già coperta dal
prototipo e da `home.html`), catalogo/prodotti/promozioni/prenotazioni e
moderazione negozi, app mobile Flutter (rimandata).

## Wireframe ASCII

### 1. Accesso negoziante / operatore (MU-Fig.25)

```text
+--------------------------------------------------------------+
|  Quali.T (navbar verde oliva, sticky 72px)                   |
+--------------------------------------------------------------+
|                                                              |
|            +------------------------------------+            |
|            | <- Torna alla home                 |            |
|            | EYEBROW ACCESSO RISERVATO          |            |
|            | Entra nella tua area.              |            |
|            | Testo introduttivo                 |            |
|            | Tipo di account [Negozio v]        |            |
|            | E-mail         [.................] |            |
|            | Password       [.................] |            |
|            | [status: errore login / demo op.]  |            |
|            | ( Accedi / Accesso in corso... )   |            |
|            | Non hai una vetrina? Registra...   |            |
|            +------------------------------------+            |
|                      card max 480px                          |
+--------------------------------------------------------------+
```

> Aggiornamento US-01/T-12: il selettore "Tipo di account" del wireframe non
> esiste più nell'implementazione — il ruolo è forzato dal percorso
> (`/business/login` negoziante, `/operatori/login` operatore, stesso
> componente visivo). Vedi scostamento n. 7 in fondo al documento.

### 2. Registrazione negozio (MU-Fig.16)

```text
+--------------------------------------------------------------+
|  <- Torna alla home                                          |
|  EYEBROW AREA BUSINESS                                       |
|  Crea la tua vetrina online.                                 |
|  +--------------------------+  +--------------------------+  |
|  | Denominazione attività   |  | Referente                |  |
|  +--------------------------+  +--------------------------+  |
|  | Partita IVA              |  | Telefono                 |  |
|  +--------------------------+  +--------------------------+  |
|  | Via                      |  | Numero civico            |  |
|  +--------------------------+  +--------------------------+  |
|  | Comune                   |  | Orari di apertura        |  |
|  +--------------------------+  +--------------------------+  |
|  | E-mail account (full width)                             |  |
|  +---------------------------------------------------------+  |
|  | Password (full width)                                   |  |
|  +---------------------------------------------------------+  |
|  | ( Invia registrazione )                                 |  |
|  +---------------------------------------------------------+  |
|  Hai già un account? Accedi                                  |
+--------------------------------------------------------------+
   colonna max 850px; 1 colonna < 760px
```

### 3. Dashboard negoziante (MU-Fig.19)

```text
+--------------------------------------------------------------------------+
| Quali.T   Dashboard Catalogo Prodotti Promozioni Prenotazioni  Orto di Casa [Esci] |
+--------------------------------------------------------------------------+
| Pannello di gestione                                                     |
| Dashboard                                                                |
| Il tuo negozio, in un colpo d'occhio.                                   |
| +-----------+ +-----------+ +-----------+ +-----------+                  |
| | Visite 7g | | Prenotaz. | | Prodotti  | | Promoz.   |                  |
| | 1.248     | | 42        | | 128       | | 3         |                  |
| | +18%      | | 12 attesa | | 9 scorte  | | 1 scad.   |                  |
| +-----------+ +-----------+ +-----------+ +-----------+                  |
| +--------------------------------------+ +---------------------------+   |
| | Visualizzazioni ultimi 7 giorni      | | Prodotti più richiesti    |   |
| | [grafico a barre Lun..Dom]           | | 1 Miele ... 38 ordini     |   |
| +--------------------------------------+ +---------------------------+   |
| +--------------------------------------+ +---------------------------+   |
| | Promozioni in corso  [Gestisci tutte]| | Prodotto più cercato      |   |
| | Sconto autunnale  20%     [Attiva]   | | Confettura di pere        |   |
| | Miele in offerta  7,90 €  [Attiva]   | | 70 Utenti                 |   |
| | Mele nuove        15%     [In scad.] | |                           |   |
| +--------------------------------------+ +---------------------------+   |
+--------------------------------------------------------------------------+
   < 900px: metriche 2 colonne, pannelli impilati; < 560px: 2 metriche per riga
```

### 4. Moderazione utenti — operatore (MU-Fig.22 / MU-Fig.23)

```text
+--------------------------------------------------------------------------+
| Quali.T   Dashboard Utenti Negozi                     Operatore [Esci]  |
+--------------------------------------------------------------------------+
| EYEBROW AREA OPERATORE · COMUNE                                          |
| Segnalazioni fatte agli utenti.                          [Operatore]     |
| Esamina i report... riferimenti anonimizzati.                           |
| +-------------+ +-------------+ +-------------+                          |
| | Aperte      | | Da verific. | | Privacy     |                          |
| | 2           | | 2           | | OK          |                          |
| +-------------+ +-------------+ +-------------+                          |
| +----------------------------------------------------------------------+ |
| | Report ricevuti                                                      | |
| | SEG-102 · account_••42                            [Da esaminare]     | |
| | Comportamento scorretto · 20/11/2026                                 | |
| | Dettaglio...                                                         | |
| | [Segna esaminata] [Invia sollecito] [Sospendi account]               | |
| | -------------------------------------------------------------------- | |
| | SEG-099 · account_••18                            [Da esaminare]     | |
| +----------------------------------------------------------------------+ |
+--------------------------------------------------------------------------+
```

## Sei domande di revisione

Risposte del proponente (da confermare da un revisore umano):

1. **Quale problema risolve e per chi?** Permette al negoziante di accedere,
   registrare la propria vetrina e leggere a colpo d'occhio l'andamento
   dell'attività; permette all'operatore comunale di esaminare le segnalazioni
   anonimizzate sugli utenti. Il pubblico è negoziante/produttore e operatore.
2. **Qual è l'azione principale per schermata?** Accesso: “Accedi”.
   Registrazione: “Invia registrazione”. Dashboard: lettura delle metriche e
   accesso a “Gestisci tutte” per le promozioni. Moderazione: “Segna esaminata”,
   con azione distruttiva separata “Sospendi account”.
3. **La gerarchia visiva guida l'occhio?** Sì: eyebrow → h1 Fraunces → contenuto;
   un solo pulsante primario terracotta per schermata; azioni secondarie avorio
   con bordo; stato tramite badge; numeri metriche in Fraunces.
4. **Tutti gli stati sono coperti?** Nel catalogo `library.html`: default, hover,
   active, focus-visible, disabled, errore, vuoto, caricamento assente. Nei mockup:
   stato attesa/esaminata, errore campo, dati demo. Dalla tranche login (2026-12-16) il login negoziante ha stati reali di
   caricamento (bottone disabilitato) ed errore credenziali; il login
   operatore dichiara lo stato dimostrativo in UI. Restano da progettare
   gli stati delle altre schermate quando esisterà il backend.
5. **È accessibile?** Verifiche locali: contrasti ≥ 4.5:1 (tabella in
   `DESIGN.md`), `:focus-visible` terracotta 3px, label esplicite, `role="status"`
   sui messaggi, grafico con `role="img"` e descrizione testuale, tabelle con
   intestazioni, target ≥ 44px (36px solo azioni compatte). La conformità
   complessiva WCAG 2.1 AA resta di US-14 (AC-US14-01/02) e va misurata con
   strumenti dedicati.
6. **È coerente con DESIGN.md e con i mockup normativi?** Sì per palette,
   tipografia, spaziature, raggi e componenti. Restano gli scostamenti elencati
   sotto, da ratificare o correggere.

## Scostamenti rispetto ai mockup normativi (da approvare)

| # | Mockup | Scostamento osservato nel prototipo/mockup | Proposta |
| :--- | :--- | :--- | :--- |
| 1 | MU-Fig.19 | La metrica si chiama “Prenotazioni ricevute” invece di “Ordini ricevuti”; il sottotitolo “Il tuo negozio, in un colpo d'occhio” è stato aggiunto nel mockup (non nel prototipo Vue). | Allineare l'etichetta a “Ordini ricevuti” nella migrazione o registrare `CH-*`. |
| 2 | MU-Fig.16 | Pulsante “Invia registrazione” invece di “Crea la mia vetrina”; campi “Referente”, “Via”, “Numero civico”, “Orari di apertura” anziché “Nome del negozio”, “Indirizzo”. | Mantenere i campi del prototipo solo se confermati dal dominio US-06; altrimenti allineare. |
| 3 | MU-Fig.23 | Mancano ricerca/filtri (`Tutte`, `Aperte`, `Da verificare`, `Risolte`) e il contatore “Utenti sospesi”; le azioni sono “Segna esaminata / Invia sollecito / Sospendi account” invece di “Controlla / Risolvi / Sospendi / Riapri”. | Rimandato alla US moderazione; non chiudere come conforme a MU-Fig.23. |
| 4 | MU-Fig.22 | Dashboard operatore del prototipo mostra 4 metriche diverse dai 5 KPI normativi e nessun grafico “Visite mensili”. | Rimandato alla US operatore; annotato come gap spec↔prototipo. |
| 5 | MU-Fig.15 | Landing statica con immagini segnaposto e testi con encoding da verificare; non è un mockup pixel-perfect. | Sistemare solo accessibilità e token in questa PR; redesign editoriale in slice dedicata. |
| 6 | MU-Fig.25 | Il login negoziante passa da mock locale a chiamata reale `POST /negozi/login` (stati di caricamento/errore reali); il login operatore resta dimostrativo ed è dichiarato in UI. Struttura visiva invariata rispetto a `mockup.html`. | Nessuna modifica ai mockup normativi; ratificare con la review della tranche login. |
| 7 | MU-Fig.25 | **US-01 (spec §8.3, decisione C-02): form unico → due superfici separate.** `MU-Fig.25` mostra un unico form negoziante/operatore con selettore di ruolo; l'implementazione usa invece due percorsi (`/business/login` forza `negoziante`, `/operatori/login` forza `operatore`) sullo stesso componente visivo `StaffLoginView.vue`, senza selettore e senza il precedente bypass dimostrativo `localStorage` dell'operatore (login reale `POST /operatori/login`). `RF2`/`CH-ACC-01` chiedono superfici separate per ruolo e il ruolo deriva dal percorso, mai da una scelta nel form. | Scostamento deciso in spec US-01 §8.3 (C-02 chiusa con decisione stakeholder 2026-12-17); questa nota è l'attività di implementazione prevista. Nessuna modifica a `docs/requirements.md` in questo round; eventuale allineamento normativo resta al gate/PR. |

Nessuno scostamento modifica `docs/requirements.md`; eventuali cambi di
requisito vanno registrati come `CH-*` nella sezione 8.

## Esito verifica locale (aggiornato 2026-12-15)

- Lint `DESIGN.md`: `npx --yes @google/design.md@0.5.0 lint DESIGN.md` →
  0 errori, 0 warning (30 colori, 9 scale tipografiche, 28 spaziature,
  26 componenti).
- Gate deterministico: `cd frontend; npm run design:check` → OK (26 file
  controllati: nessun colore grezzo fuori da `tokens.css`, nessun `<style>`
  nei componenti Vue, `alt` presenti, token minimi e tutte le sezioni del
  catalogo presenti).
- Build frontend: `npm run build` → OK (3 input: `index.html`, `home.html`,
  `app.html`).
- Screenshot con `agent-browser` (Chrome, 1280×720 e 390×844):
  `library.html` e `mockup.html` senza overflow orizzontale
  (`scrollWidth === clientWidth`); schermate applicative
  `app.html#/business/login`, `#/business/registrazione`, `#/business/dashboard`,
  `#/operatori/utenti` e `home.html` verificate a entrambe le larghezze.
  File in `frontend/design/verifica/`.
- Accessibilità locale con `agent-browser a11y` (axe-core 4.12.1):
  `design/library.html` 0 violazioni (1 nodo da rivedere a mano: freccia
  decorativa `.chevron`), `design/mockup.html` 0 violazioni, dashboard
  negoziante 0 violazioni, moderazione utenti 0 violazioni, landing 0
  violazioni (nodi da rivedere a mano su frecce decorative e testi su card).
  Contrasto, `:focus-visible` e semantica verificati localmente; la misura
  completa WCAG 2.1 AA resta di US-14 (`AC-US14-01/02`).
- Controllo hardcoded: il gate `design:check` copre colori grezzi, `<style>`
  nei componenti Vue, `alt` mancanti, token minimi e sezioni del catalogo.
- Login negoziante reale (2026-12-16): verifica E2E con `agent-browser` su
  backend+MariaDB locali — password errata mostra `Accesso non riuscito:
  Credenziali non valide.`; password demo corretta raggiunge
  `#/business/dashboard` con `qualit-token` salvato; logout rimuove
  token/ruolo e il deep-link a dashboard senza token torna al login.
  Screenshot `app-login-1280.png` e `app-login-390.png` in `verifica/` con
  `scrollWidth == clientWidth` a entrambe le larghezze (nessun overflow
  orizzontale). Struttura di `mockup.html` invariata (stessi campi/azioni);
  gli stati dinamici sono nel wireframe della sezione 1.
- Approvazione umana: **approvata** da DavideFedeleMazzoleni in sede di review
  della PR #15 (login negoziante reale, 2026-12-16).
- US-01/T-12 (2026-12-17): superfici login separate per percorso (n. 7 sopra),
  reset password web (`/business/reset-password`, `/operatori/reset-password`,
  conferma da `?token=`) e cambio password autenticato con nuova sessione.
  Gate: `design:check` OK (28 file) e `build` OK; screenshot con
  `agent-browser` a 1280×720 e 390×844 in `verifica/`
  (`us01-business-login-*`, `us01-operator-login-*`, `us01-business-reset-*`,
  `us01-operator-reset-conferma-*`, `us01-business-cambio-password-*`),
  `scrollWidth == clientWidth` su tutte le schermate (nessun overflow
  orizzontale) e nessun selettore di ruolo nei form di login.
- US-01/F-12 (2026-12-17, round finding minori review): verifica
  `agent-browser a11y` (agent-browser 0.44.0, axe-core 4.12.1) sulla build
  locale (`npm run build` + `npm run preview`, porta 4173) alle larghezze
  1280×720 e 390×844, schermate: login business e operatore, reset richiesta,
  reset conferma (`#/business/reset-password?token=…` e
  `#/operatori/reset-password?token=…`), cambio password business e
  operatore. Esito: **0 violazioni** su tutte le schermate a entrambe le
  larghezze (passes: 25 login business, 24 login operatore e reset, 36–37
  cambio password); `scrollWidth == clientWidth` ovunque (nessun overflow
  orizzontale). Residuo dichiarato: `incomplete=1` (`color-contrast`) solo
  sulle due schermate di cambio password — axe non riesce a determinare lo
  sfondo dei link della sidebar («parzialmente oscurati») e segnala i glifi
  decorativi non testuali (`◎` con `aria-hidden`, `.chevron`, già noti dalla
  verifica della library): sono nodi non valutabili automaticamente, **non**
  violazioni accertate, e il loro contrasto resta da verificare a mano;
  la misura completa WCAG 2.1 AA resta di US-14 (`AC-US14-01/02`) e qui non
  si dichiara conforme. Limiti dell'audit: solo controlli automatizzati
  axe-core (nessuna verifica con screen reader); cambio password raggiunto
  con token di sola presenza in `localStorage` (guardia client D15, nessun
  backend chiamato); login e reset verificati nelle forme iniziali senza
  backend attivo (messaggi di errore/esito fuori dall'audit). Nel round
  stesso è stato confermato nel browser il comportamento del token con hash
  history (F-10/F-11): con `?token=` dopo il `#` le rotte reset mostrano il
  form di conferma (`Nuova password`), senza token quello di richiesta.
  Nessuna modifica visiva delle schermate nel round (F-09 cambia solo il
  testo mostrato a errore di login, F-10/F-11 nessuna superficie): gli
  screenshot T-12 in `verifica/` non sono stati rigenerati.
