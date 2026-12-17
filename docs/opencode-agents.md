# Pipeline AI-native OpenCode — agenti, comandi e gate

Documento di progetto della pipeline multi-agente di Quali.T, derivato dalla
sezione **AI-native SDLC** della specifica SDD (`info/00-SpecificationDrivedDevelopment.pdf`,
pagg. 77–82; `info/` è locale e non versionata) e dalle decisioni ratificate in
`AGENTS.md` §11 (`D16`). La fonte normativa dei requisiti resta `docs/requirements.md`.

La pipeline automatizza il ciclo per singola User Story già descritto in
`AGENTS.md` §10:

`US → refinement → intent → spec → oas3.yaml → plan → test/codice → review → PR`

mantenendo **umani** i gate di approvazione: risposte a GAP/CLAR, approvazione di
ogni artefatto, review e merge della Pull Request.

---

## 1. Struttura dei file

```text
.opencode/
├── opencode.jsonc              # default_agent, permessi globali, gate sui file normativi
├── agents/
│   ├── trade-coordinator.md    # primary — orchestrazione e tracciabilità
│   ├── requirements-engineer.md# subagent — refinement US, AC, GAP/CLAR
│   ├── spec-writer.md          # subagent — intent.md, spec.md, oas3.yaml
│   ├── plan-writer.md          # subagent — plan.md (modalità piano)
│   ├── backend-developer.md    # subagent — TDD backend
│   ├── frontend-developer.md   # subagent — TDD Vue/Flutter + gate design
│   └── reviewer.md             # all — review read-only (locale e CI)
└── commands/
    ├── us-start.md             # /us-start US-NN
    ├── refine.md               # /refine US-NN [risposte]
    ├── gate.md                 # /gate <artefatto>
    ├── spec.md                 # /spec US-NN [risposte]
    ├── plan.md                 # /plan US-NN [risposte]
    ├── implement.md            # /implement US-NN
    ├── review.md               # /review US-NN
    └── pr.md                   # /pr US-NN
.github/workflows/opencode-review.yml  # check CI `ai-review (reviewer)`
docs/opencode-agents.md                 # questo documento
```

Le regole di progetto restano in `AGENTS.md` (contesto canonico caricato da
OpenCode a ogni sessione). I file di `.opencode/` non duplicano i requisiti:
rimandano a `AGENTS.md`, a `docs/requirements.md` e a `specs/`.

---

## 2. Agenti e livelli di effort

Ogni agente ha responsabilità separate e un livello di effort dedicato tramite
variante del modello (`#variant`, vedi documentazione OpenCode «Variants»):

| Agente | `mode` | Modello#variant | Responsabilità | Scrive solo in |
| :--- | :--- | :--- | :--- | :--- |
| `trade-coordinator` | `primary` | `opencode/deepseek-v4.1-flash-free#high` | Orchestrazione, tracciabilità, verifica prerequisiti/gate, delega agli specialisti, nessuna approvazione | tutto (con gate globali) |
| `requirements-engineer` | `subagent` | `opencode/muse-ember-1.1-free#high` | Refinement US, AC con scenari Given-When-Then, GAP/CLAR, DoR | `specs/**` (`refinement.md`) |
| `spec-writer` | `subagent` | `opencode/muse-ember-1.1-free#high` | `intent.md`, `spec.md`, estensione `docs/oas3.yaml`, concern e domande | `specs/**`, `docs/oas3.yaml` |
| `plan-writer` | `subagent` | `opencode/muse-ember-1.1-free#medium` | `plan.md` in modalità piano: task in ordine di dipendenza, test prima del codice | `specs/**` (`plan.md`) |
| `backend-developer` | `subagent` | `opencode/deepseek-v4.1-flash-free#high` | TDD backend (`backend/`), test Jest/Supertest, commit con ID | codice e test, non `specs/**` |
| `frontend-developer` | `subagent` | `opencode/muse-ember-1.1-free#medium` | TDD Vue (`frontend/`) e Flutter (`mobile/`), gate design | codice e test, non `specs/**` |
| `reviewer` | `all` | `opencode/muse-ember-1.1-free#max` | Review read-only: tabella AC ↔ verifica, checklist DoD, finding, verdetto | nessun file (edit e shell in scrittura negati) |

Motivazione dei livelli di effort:

- **`high`** per coordinatore e requisiti/spec: decisioni di tracciabilità e
  interpretazione dei requisiti richiedono più ragionamento.
- **`medium`** per piano e frontend: attività più meccaniche ma con vincoli di
  design e dipendenze.
- **`max`** per il reviewer: è l'ultimo controllo prima della PR e deve produrre
  evidenza rigorosa.
- Il modello di coding (`deepseek-v4.1-flash-free`) è usato per chi scrive molto
  codice (coordinatore, backend); il modello con più varianti di effort
  (`muse-ember-1.1-free`) per analisi, piano, frontend e review.

I modelli sono quelli disponibili sul provider `opencode` dell'ambiente locale
(`opencode models`). Per cambiarli si modificano i campi `model:` nei file
`.opencode/agents/*.md`; una variante inesistente genera un errore di
risoluzione del modello (vedi `opencode debug agents`).

### Cosa NON fanno gli agenti

- Non inventano requisiti, ID (`RF`, `RNF`, `UC`, `US`, `AC`), endpoint o
  decisioni architetturali: segnalano GAP/CLAR e si fermano.
- Non risolvono ambiguità: la decisione resta umana.
- Non approvano artefatti: solo l'umano esegue `/gate`.
- Non fanno merge, non approvano PR, non fanno force-push/rebase.
- Non aggiungono dipendenze o scelte architetturali fuori dallo stack
  (`AGENTS.md` §7).
- Non scrivono test diversi o indeboliti per far passare il codice.

---

## 3. Permessi e gate umani

`opencode.jsonc` definisce i permessi globali, ereditati da tutti gli agenti; gli
agenti aggiungono regole specifiche (in OpenCode vince l'ultima regola che
corrisponde).

| Regola globale | Effetto | Motivo |
| :--- | :--- | :--- |
| `edit docs/requirements.md` | `ask` | Modifica normativa: richiede gate umano e change `CH-*` in §8 |
| `edit AGENTS.md` | `ask` | Contesto canonico: decisione di progetto |
| `edit .github/pull_request_template.md` | `ask` | Definition of Done canonica |
| `edit info/**` | `deny` | Documenti sorgente locali non versionati |
| `shell git push --force*`, `git push -f*` | `deny` | Storia condivisa: mai riscritta |
| `shell git merge`, `git merge *` | `deny` | Merge sempre umano |
| `shell gh pr merge*` | `deny` | Merge sempre umano |
| `shell gh pr review*--approve*` | `deny` | Approvazione di un altro membro |
| `shell git reset --hard*`, `git rebase*` | `deny` | Divieti di `AGENTS.md` §9 |
| `shell git branch -D*`, `git branch -d*` | `deny` | Pulizia branch lasciata all'umano |
| `shell git worktree*` | `deny` | Ambiente sequenziale (nessun worktree parallelo) |

I permessi sono una protezione tecnica di prima linea; la garanzia di processo
resta umana (branch protection e review di un altro membro, `AGENTS.md` §7).

### Gate umani del flusso

| Gate | Quando | Come si supera | Chi |
| :--- | :--- | :--- | :--- |
| G0 — avvio US | `/us-start` | Prerequisiti e dipendenze verificate dal coordinatore | PO/umano |
| G1 — refinement | dopo `/refine` | Risposte a GAP/CLAR + `/gate <refinement.md>` | Stakeholder/PO |
| G2 — specifica | dopo `/spec` | Risoluzione concern/domande + `/gate <spec.md>` | Team |
| G3 — piano | dopo `/plan` | Rilettura task/test + `/gate <plan.md>` | Team |
| G4 — implementazione | tra i task | Test verdi + diff + commit letti dal team | Team |
| G5 — review | dopo `/review` e check CI `ai-review` | Verdetto `APPROVATO`, CI verde, review di un altro membro | Reviewer umano |
| G6 — merge | dopo `/pr` | Approvazione e merge manuale su `develop` | Membro diverso dall'autore |

### Regola delle domande aperte (gate bloccante)

Le domande aperte sono un **gate bloccante**: un artefatto `bozza` non passa a
`approvato` se contiene GAP, CLAR, `Aree di concern` o `## Domande aperte`
diverse da `Nessuna`.

- Gli agenti scrivono le domande e **si fermano**; non assumono risposte né
  scelgono default di dominio.
- L'umano risponde fornendo le risposte come argomenti al comando che produce
  l'artefatto (es. `/spec US-07 penalità fuori scope; ...`); l'agente registra
  le risposte e chiude le domande.
- `/gate` verifica che non restino domande aperte; in caso contrario **rifiuta
  l'approvazione** ed elenca i blocchi.
- Solo dopo il superamento del gate l'artefatto passa a `Stato: approvato`.

---

## 4. Comandi e flusso operativo

Tutti i comandi girano con `agent: trade-coordinator`: il coordinatore verifica
i prerequisiti, delega allo specialista competente e riporta l'esito.

| Comando | Argomenti | Cosa fa | Output | Gate successivo |
| :--- | :--- | :--- | :--- | :--- |
| `/us-start` | `US-NN` | Verifica backlog e dipendenze, aggiorna `develop`, crea il branch `feature/us-NN-slug` | branch + riepilogo | prosegui con `/refine` |
| `/refine` | `US-NN [risposte]` | Delega a `requirements-engineer` il refinement (AC, scenari, DoR, GAP/CLAR) | `specs/<area>/<us-dir>/refinement.md` (`Stato: bozza`) | `/gate <refinement.md>` |
| `/gate` | `<file o US>` | Verifica l'assenza di domande aperte, porta lo stato ad `approvato`, commit `docs: approva ...` | artefatto approvato | passo successivo |
| `/spec` | `US-NN [risposte]` | Prerequisiti: refinement approvato e intent approvato; delega a `spec-writer` | `spec.md` (`Stato: bozza`), `oas3.yaml`, eventuale `intent.md` | `/gate <spec.md>` |
| `/plan` | `US-NN [risposte]` | Prerequisito: `spec.md` approvato; delega a `plan-writer` | `plan.md` (`Stato: bozza`) | `/gate <plan.md>` |
| `/implement` | `US-NN` | Prerequisiti: `spec.md` e `plan.md` approvati; delega a `backend-developer`/`frontend-developer` task per task (TDD) | test + codice + commit con ID | `/review US-NN` |
| `/review` | `US-NN` | Delega a `reviewer` read-only; il coordinatore salva il report | `specs/<area>/<us-dir>/review.md` | correzioni oppure `/pr` |
| `/pr` | `US-NN` | Verifica prerequisiti e gate locali, compila il template PR, push e `gh pr create --base develop` | Pull Request | review umana + merge umano |

### Flusso completo (esempio su US-07)

```text
/us-start US-07        → branch feature/us-07-...
/refine US-07          → refinement.md (bozza) + GAP/CLAR
  [umano risponde]     → /refine US-07 <risposte>
/gate specs/.../refinement.md
/spec US-07            → spec.md (bozza) + oas3.yaml + concern/domande
  [umano risponde]     → /spec US-07 <risposte>
/gate specs/.../spec.md
/plan US-07            → plan.md (bozza, task TDD)
/gate specs/.../plan.md
/implement US-07       → test rossi → codice → test verdi → commit (task per task)
/review US-07          → review.md (AC ↔ verifica, DoD, verdetto)
/pr US-07              → PR verso develop + CI (incluso ai-review)
  [umano diverso]      → review, approvazione e merge
```

### Modalità sequenziale

Scelta ratificata (`D16`): **una sola US alla volta**, su un solo branch
`feature/us-NN-slug`, senza worktree e senza US parallele. Il coordinatore non
crea worktree e il comando `git worktree*` è negato. Eventuali sviluppi
paralleli restano una decisione futura da ratificare.

### Convenzione di stato degli artefatti

Gli artefatti prodotti dalla pipeline riportano una riga o campo
`Stato: bozza | in revisione | approvato`:

- `intent.md` segue il template di `AGENTS.md` §6 (campo `Stato` in testa);
- `refinement.md`, `spec.md`, `plan.md` riportano `Stato` nella tabella di
  intestazione;
- il passaggio a `approvato` avviene solo tramite `/gate`.

Le spec e i piani già mergiati in `develop` (US-02, US-06) restano nella forma
storica e non vanno retro-editati. Gli artefatti `refinement.md` e `review.md`
sono aggiunte di questa pipeline e non sostituiscono `spec.md`/`plan.md`.

---

## 5. Check CI del reviewer (`ai-review`)

`.github/workflows/opencode-review.yml` esegue l'agente `reviewer` su ogni PR
verso `develop` (apertura, aggiornamento, riapertura, PR pronta):

1. recupera `origin/develop` come base del diff;
2. pre-genera `pr.diff`, `pr-stat.txt` e `pr-commits.txt`: il reviewer li legge
   con lo strumento `read`, senza eseguire comandi shell (le modifiche non
   committate non esistono in CI e i comandi composti sono negati dai permessi);
3. installa la CLI V2 (`npm install -g @opencode/cli@2.6.0`);
4. esegue `opencode run --standalone --auto --agent reviewer --model "opencode/muse-ember-1.1-free#max"` con il prompt di review;
5. pubblica il report (senza codici ANSI) come commento sulla PR (`gh pr comment`);
6. passa **solo** se l'ultima riga `VERDETTO:` è `VERDETTO: APPROVATO`; con
   `VERDETTO: MODIFICHE RICHIESTE` o verdetto assente il check fallisce.

Configurazione richiesta:

- **Secret di repository** `OPENCODE_API_KEY` (provider `opencode`, variabile
  d'ambiente letta dalla CLI). Senza secret il check fallisce (comportamento
  bloccante voluto).
- **Branch protection di `develop`**: rendere obbligatori i check `ai-review (reviewer)`
  e i job di `ci.yml`. È un'impostazione GitHub, non versionata nel repository.
- Le PR da fork non ricevono i secret: il check risulta bloccante finché la PR
  non viene riallineata da un branch interno o gestita manualmente.

Nota di documentazione: la GitHub integration di OpenCode è documentata ancora
sulla pagina V1 (`anomalyco/opencode/github`); la CLI installata è la V2
(`@opencode/cli`). Il workflow usa direttamente `opencode run` (V2) per non
dipendere dall'action V1. Se in futuro OpenCode pubblicasse una integrazione
GitHub V2, il workflow potrà essere sostituito.

---

## 6. Verifica e manutenzione

Comandi locali utili (dalla root, con OpenCode v2.6.0):

```powershell
opencode debug agents     # elenca agenti, mode, modello#variant e permessi effettivi
opencode debug config     # mostra le fonti di configurazione caricate
opencode models           # elenca i modelli e i provider disponibili
```

Checklist quando si aggiunge o modifica un agente/comando:

1. frontmatter YAML valido: `description`, `mode`, `model` (con `#variant`
   quotato tra virgolette), `permissions` in ordine «regola ampia prima,
   eccezione dopo»;
2. il modello#variant esiste (`opencode models`) e compare in `opencode debug agents`;
3. i permessi effettivi non consentono merge/force-push e gli agenti di sola
   lettura non possono scrivere fuori dal loro perimetro;
4. il comando cita il gate successivo e non promette approvazioni automatiche;
5. aggiornare questo documento e, se cambia una decisione di progetto, `AGENTS.md` §11.

Limiti noti:

- I modelli sono gratuiti (`*-free`) sul provider `opencode`: disponibilità e
  comportamento possono cambiare; in caso di indisponibilità aggiornare i file
  agente o il workflow CI.
- Il reviewer locale (`/review`) e quello CI (`ai-review`) sono lo stesso agente
  ma con contesti diversi: in CI non vede modifiche non committate e non esegue
  test (è read-only); i test restano del job `backend`/`frontend`/`mobile` di
  `ci.yml`.
- Non esiste un agente separato per i test (scelta `D16`): il TDD è eseguito da
  `backend-developer`/`frontend-developer` come da protocollo `AGENTS.md` §10.

---

## 7. Checklist di attivazione umana

Passi che richiedono accessi o decisioni umane e non possono essere eseguiti
dagli agenti né versionati nel repository:

1. **Revisione e merge della PR di configurazione.** Un membro diverso
   dall'autore rivede la PR verso `develop` (`.opencode/`, workflow, questo
   documento, `AGENTS.md` §4/§8/§11 `D16`) e la mergia manualmente.
2. **Secret di repository `OPENCODE_API_KEY`.** GitHub → Settings → Secrets and
   variables → Actions → New repository secret. Il valore si copia dalla
   dashboard/account del provider `opencode`: non va nel repository, nei file
   `.env` versionati, in chat o nei log. Senza secret il job `ai-review` fallisce
   (bloccante per scelta).
3. **Permessi di Actions per il `GITHUB_TOKEN`.** GitHub → Settings → Actions →
   General → Workflow permissions: consentire la scrittura del token solo se
   l'organizzazione/repository la limita (serve per pubblicare il commento con
   `gh pr comment`); i permessi effettivi del workflow restano quelli dichiarati
   in `opencode-review.yml` (`contents: read`, `pull-requests: write`,
   `issues: write`).
4. **Branch protection su `develop`.** GitHub → Settings → Branches → regola su
   `develop`: richiedere una Pull Request con almeno un'approvazione di un altro
   membro; richiedere come status check obbligatori `ai-review (reviewer)` e i
   check di `ci.yml` (`changes`, `backend (test)`, `frontend (build)`,
   `mobile (flutter test)`, `compose (config)`); impedire il push diretto e il
   merge senza check verdi.
5. **PR da fork / contributori esterni.** I secret non vengono passati ai fork:
   decidere se rifiutare le PR esterne, richiedere un riallineamento su branch
   interno o rieseguire la review manualmente prima del merge.
6. **Prova del check `ai-review`.** Aprire una PR di prova (o usare una PR di US
   reale): verificare che il job `ai-review (reviewer)` commenti la PR e passi
   solo con `VERDETTO: APPROVATO`, fallendo con `VERDETTO: MODIFICHE RICHIESTE`
   o verdetto assente.
7. **Verifica locale della pipeline.** Dalla root con OpenCode v2.6.0:
   `opencode debug agents` (7 agenti, modelli e permessi attesi), poi `/help`
   nella TUI per vedere i comandi `/us-start`, `/refine`, `/gate`, `/spec`,
   `/plan`, `/implement`, `/review`, `/pr`. Prerequisito per `/pr`: `gh auth
   status` autenticato con scope `repo` e `workflow`.
8. **Rotazione e manutenzione.** In caso di sospetta esposizione, revocare e
   rigenerare `OPENCODE_API_KEY`; ricontrollare periodicamente `opencode models`
   perché i modelli `*-free` possono cambiare disponibilità.
