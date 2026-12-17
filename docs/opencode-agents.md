# Pipeline AI-native OpenCode — agenti, comandi e gate

Documento di progetto della pipeline multi-agente di Quali.T, derivato dalla
sezione **AI-native SDLC** della specifica SDD (`info/00-SpecificationDrivedDevelopment.pdf`,
pagg. 77–82; `info/` è locale e non versionata) e dalle decisioni ratificate in
`AGENTS.md` §11 (`D16`, `D17`, `D18`). La fonte normativa dei requisiti resta `docs/requirements.md`.

La pipeline automatizza il ciclo per singola User Story già descritto in
`AGENTS.md` §10:

`US → refinement → intent → spec (+ impatto documentale) → oas3.yaml → plan (+ T-DOCS) → test/codice → chiusura documentale → review → PR`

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
│   ├── spec-writer.md          # subagent — intent/spec/OAS + chiusura documentale T-DOCS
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

## 2. Agenti, modelli e livelli di effort

Ogni agente ha responsabilità separate e un modello con eventuale variante di effort
(`#variant`, vedi documentazione OpenCode «Models»/«Variants»). La scelta segue la
decisione `D17`: provider `google-vertex` (Vertex AI, progetto
`cdg-2026-disi-ingsoftware-allo`), con `muse-ember-1.1` come modello di default e
`deepseek-ai/deepseek-v4.1-flash-1017-maas` solo per il reviewer.

| Agente | `mode` | Modello#variant | Responsabilità | Scrive solo in |
| :--- | :--- | :--- | :--- | :--- |
| `trade-coordinator` | `primary` | `google-vertex/muse-ember-1.1#low` | Orchestrazione, tracciabilità, verifica prerequisiti/gate e audit della chiusura documentale, delega agli specialisti, nessuna approvazione | tutto (con gate globali) |
| `requirements-engineer` | `subagent` | `google-vertex/muse-ember-1.1#high` | Refinement US, AC con scenari Given-When-Then, GAP/CLAR, DoR | `specs/**` (`refinement.md`) |
| `spec-writer` | `subagent` | `google-vertex/muse-ember-1.1#high` | `intent.md`, `spec.md` con impatto documentale, estensione/allineamento `docs/oas3.yaml`, chiusura documentale `T-DOCS`, concern e domande | `specs/**`, `docs/oas3.yaml`, `README.md`, `docs/backlog.md`, `docs/diagrams/**`, README di area e `MOCKUP-REVIEW.md` nei percorsi consentiti |
| `plan-writer` | `subagent` | `google-vertex/muse-ember-1.1#medium` | `plan.md` in modalità piano: task in ordine di dipendenza, test prima del codice | `specs/**` (`plan.md`) |
| `backend-developer` | `subagent` | `google-vertex/muse-ember-1.1#high` | TDD backend (`backend/`), test Jest/Supertest, commit con ID; documentazione tecnica adiacente prevista dal task | codice/test e docs adiacenti, non `specs/**` |
| `frontend-developer` | `subagent` | `google-vertex/muse-ember-1.1#high` | TDD Vue (`frontend/`) e Flutter (`mobile/`), gate design; documentazione adiacente prevista dal task | codice/test e docs adiacenti, non `specs/**` |
| `reviewer` | `all` | `google-vertex/deepseek-ai/deepseek-v4.1-flash-1017-maas` | Review read-only: tabella AC ↔ verifica, checklist DoD, finding, verdetto | nessun file (edit e shell in scrittura negati) |

Motivazione (rilevata il 2026-12-17):

- **Prezzi Vertex** (`cloud.google.com/model-garden/partner-models/pricing`):
  Muse Ember 1.1 costa $0,07/M input, $0,35/M output, $0,002/M cache hit (il prezzo
  introduttivo $0 è terminato il 15/12/2026 e ora vale il prezzo standard).
  DeepSeek V4.1 Flash 1017 costa $0,30/M input, $1,20/M output, $0,006/M cache hit.
- **Artificial Analysis** (`models`, 2026-12-17): Muse Ember 1.1 (max) e DeepSeek
  V4.1 Flash 1214 (max) hanno lo stesso Intelligence Index (41), ma Ember costa
  **$0,0773/task** contro **$0,86/task** di DeepSeek (circa 11× in meno), con meno
  token (95,9k vs 208k output) e in meno tempo (8,5 vs 14,9 min). Le alternative
  Anthropic/Google costano molto di più: Claude Haiku 5.5 (max) $1,87/task con
  indice 37; Gemini 3.8 Flash (high) $3,02/task con indice 31 (e già *deprecated*
  su Artificial Analysis). Per questo Ember è il default per tutti i ruoli ad alto
  volume e DeepSeek resta solo sul reviewer, una chiamata per PR, per avere un
  modello di famiglia diversa da chi scrive codice.
- **Effort**: `low` per il coordinatore (molti turni brevi di routing/bookkeeping),
  `medium` per il piano, `high` per requisiti/spec e sviluppatori (errori costosi a
  valle e loop TDD). Su Vertex Ember supporta `minimal`, `low`, `medium`, `high`,
  `xhigh`, `max` (default `max`); DeepSeek supporta solo il toggle reasoning, senza
  varianti di effort, quindi per lui non si usa `#variant`.
- **Limiti noti**: Artificial Analysis pubblica solo la variante `max` di Ember
  1.1 e ha misurato DeepSeek 1214 (14/12/2026), mentre Vertex espone 1017
  (17/10/2026): il prezzo per token coincide; lo smoke test di accesso del
  2026-12-17 è superato (risposta `OK` via API), mentre il comportamento sulla
  review completa resta da confermare con la prima US. I due modelli sono in
  stato `beta` su Vertex.
  Se `backend-developer` su Ember `#high` produce troppi retry nella prima US
  pilota, passare prima a `#max` e solo come ultima ratio a DeepSeek 1017.

I modelli richiedono un progetto Vertex AI con credenziali ADC (in locale
`gcloud auth application-default login`, in CI Workload Identity Federation); vedi
§5, §6 e §7. Per cambiarli si modificano i campi `model:` nei file
`.opencode/agents/*.md`; una variante inesistente genera un errore di risoluzione
del modello (verificare con `opencode debug agents`).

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
| `shell git push *--force*`, `git push *--mirror*`, `git push * -f*`, `git push * +*` (oltre a `--force*`/`-f*`) e `git -* push*` | `deny` | Storia condivisa: force-push, force-with-lease, mirror e refspec forzati vietati, anche con opzioni globali (`git -C`, `--git-dir`, `-c`) |
| `shell git merge`, `git merge *`, `git -* merge*` | `deny` | Merge sempre umano |
| `shell gh pr merge*`, `gh * pr merge*` | `deny` | Merge sempre umano |
| `shell gh pr review*`, `gh * pr review*` | `deny` | Review/approvazione PR lasciata a un altro membro (copre `--approve`/`-a` e varianti con opzioni globali) |
| `shell git reset --hard*`, `git -* reset --hard*`, `git rebase*`, `git -* rebase*` | `deny` | Divieti di `AGENTS.md` §9 |
| `shell git branch -D*`, `git branch -d*`, `git -* branch -d/-D*` | `deny` | Pulizia branch lasciata all'umano |
| `shell git worktree*`, `git -* worktree*` | `deny` | Ambiente sequenziale (nessun worktree parallelo) |

I permessi sono una protezione tecnica di prima linea; la garanzia di processo
resta umana (branch protection e review di un altro membro, `AGENTS.md` §7).
I `resource` `shell` sono glob sul comando: coprono le forme comuni di
force-push/merge/approvazione, incluse le varianti con opzioni globali di Git
(`git -C`, `--git-dir`) negate a priori, ma non ogni alias o chiamata indiretta
(es. `gh api` che invoca il merge, wrapper come `env ...`/`sudo`). La protezione
effettiva contro riscritture e merge non autorizzati resta quindi la branch
protection di `develop`.

### Gate umani del flusso

| Gate | Quando | Come si supera | Chi |
| :--- | :--- | :--- | :--- |
| G0 — avvio US | `/us-start` | Prerequisiti e dipendenze verificate dal coordinatore | PO/umano |
| G1 — refinement | dopo `/refine` | Risposte a GAP/CLAR + `/gate <refinement.md>` | Stakeholder/PO |
| G2 — specifica | dopo `/spec` | Risoluzione concern/domande, `Impatto documentale` presente o `N/A` motivato + `/gate <spec.md>` | Team |
| G3 — piano | dopo `/plan` | Rilettura task/test, task finale `T-DOCS` presente o `N/A` motivato + `/gate <plan.md>` | Team |
| G4 — implementazione | tra i task e a chiusura | Test verdi + diff/commit letti dal team; `T-DOCS` eseguito da `spec-writer` e audit documentale del coordinatore prima della review | Team |
| G5 — review | dopo `/review` e check CI `ai-review` | Verdetto `APPROVATO` inclusa `Coerenza documentale`, CI verde e, in sede PR, review di un altro membro | Reviewer umano |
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

### Regola della chiusura documentale (gate bloccante)

La documentazione operativa fa parte del prodotto della US, non di un follow-up informale:

1. la spec dichiara l'`Impatto documentale` con matrice manuale trigger→documenti;
2. il piano traduce l’impatto in un task finale `T-DOCS` di `spec-writer`, successivo ai
   task funzionali;
3. `spec-writer` aggiorna o verifica documento per documento e restituisce un report;
   gli sviluppatori aggiornano durante i task solo la documentazione tecnica adiacente;
4. il coordinatore confronta report, impatto e diff prima della review;
5. `reviewer` verifica la coerenza fattuale e blocca il verdetto in caso di affermazioni
   false su setup, stato US, architettura, contratti, variabili/comandi o procedure;
6. `/pr` rifiuta l’apertura se mancano evidenza `T-DOCS`, `N/A` motivati o sezione
   `Coerenza documentale` senza finding bloccanti.

Matrice trigger di riferimento:

| Trigger | Documenti da verificare |
| :--- | :--- |
| endpoint, codici, payload, breaking change | `docs/oas3.yaml`, README/API e guide coinvolte |
| schema, migrazioni, seed | `database/README.md`, diagrammi delle classi |
| variabili d’ambiente, comandi, setup | `README.md`, `.env.example`, guide di area |
| ruoli, flussi utente, UI | README di area, design system, `MOCKUP-REVIEW.md`, screenshot |
| route/componenti/struttura | `docs/diagrams/componenti.md`, README architetturale |
| stato, stima o dipendenze US | `docs/backlog.md`, Sprint Log/README |
| decisioni normative | `docs/requirements.md` §8 solo tramite gate umano |

Nessuno script di indirizzamento viene introdotto in questa fase (decisione D18): la
matrice è manuale, ma la copertura è verificata da coordinatore e reviewer. Prima del
merge i documenti descrivono lo stato reale del branch/PR e non dichiarano completata in
`develop` una US non ancora mergiata.

---

## 4. Comandi e flusso operativo

Tutti i comandi girano con `agent: trade-coordinator`: il coordinatore verifica
i prerequisiti, delega allo specialista competente e riporta l'esito.

| Comando | Argomenti | Cosa fa | Output | Gate successivo |
| :--- | :--- | :--- | :--- | :--- |
| `/us-start` | `US-NN` | Verifica backlog e dipendenze, aggiorna `develop`, crea il branch `feature/us-NN-slug` | branch + riepilogo | prosegui con `/refine` |
| `/refine` | `US-NN [risposte]` | Delega a `requirements-engineer` il refinement (AC, scenari, DoR, GAP/CLAR) | `specs/<area>/<us-dir>/refinement.md` (`Stato: bozza`) | `/gate <refinement.md>` |
| `/gate` | `<file o US>` | Verifica l'assenza di domande aperte, porta lo stato ad `approvato`, commit `docs: approva ...` | artefatto approvato | passo successivo |
| `/spec` | `US-NN [risposte]` | Prerequisiti: refinement approvato e intent approvato; delega a `spec-writer` | `spec.md` (`Stato: bozza`) con impatto documentale, `oas3.yaml`, eventuale `intent.md` | `/gate <spec.md>` |
| `/plan` | `US-NN [risposte]` | Prerequisito: `spec.md` approvato; delega a `plan-writer` | `plan.md` (`Stato: bozza`) con task finale `T-DOCS` derivato dall’impatto documentale | `/gate <plan.md>` |
| `/implement` | `US-NN` | Prerequisiti: `spec.md` e `plan.md` approvati; delega a `backend-developer`/`frontend-developer` i task funzionali (TDD), poi a `spec-writer` il `T-DOCS`; audit del coordinatore | test + codice + documentazione allineata, commit con ID e report `T-DOCS` | `/review US-NN` |
| `/review` | `US-NN` | Delega a `reviewer` read-only verifica AC, DoD e coerenza documentale bloccante; il coordinatore salva il report | `specs/<area>/<us-dir>/review.md` | correzioni oppure `/pr` |
| `/pr` | `US-NN` | Preflight bloccante su review, `T-DOCS` e coerenza documentale; verifica gate locali, compila il template PR, push e `gh pr create --base develop` | Pull Request | review umana + merge umano |

### Flusso completo (esempio su US-07)

```text
/us-start US-07        → branch feature/us-07-...
/refine US-07          → refinement.md (bozza) + GAP/CLAR
  [umano risponde]     → /refine US-07 <risposte>
/gate specs/.../refinement.md
/spec US-07            → spec.md (bozza) + impatto documentale + oas3.yaml + concern/domande
  [umano risponde]     → /spec US-07 <risposte>
/gate specs/.../spec.md
/plan US-07            → plan.md (bozza, task TDD + task finale T-DOCS)
/gate specs/.../plan.md
/implement US-07       → test rossi → codice → test verdi → commit → T-DOCS (spec-writer)
/review US-07          → review.md (AC ↔ verifica, coerenza documentale, DoD, verdetto)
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

1. rifiuta le PR provenienti da fork prima di qualsiasi autenticazione (nessun
   credito Vertex consumato; il check resta bloccante);
2. verifica la presenza delle variabili di repository `GCP_WIF_PROVIDER` e
   `GCP_SERVICE_ACCOUNT`;
3. recupera `origin/develop` come base del diff;
4. pre-genera `pr.diff`, `pr-stat.txt` e `pr-commits.txt`: il reviewer li legge
   con lo strumento `read`, senza eseguire comandi shell (le modifiche non
   committate non esistono in CI e i comandi composti sono negati dai permessi);
5. installa la CLI V2 (`npm install -g @opencode/cli@2.6.0`);
6. autentica il runner su Google Cloud con **Workload Identity Federation**
   (`google-github-actions/auth@v2`, permesso `id-token: write`), generando ADC;
7. esegue `opencode run --standalone --auto --agent reviewer --model "google-vertex/deepseek-ai/deepseek-v4.1-flash-1017-maas"` con il prompt di review;
8. pubblica il report (senza codici ANSI) come commento sulla PR (`gh pr comment`);
9. passa **solo** se l'ultima riga `VERDETTO:` è `VERDETTO: APPROVATO`; con
   `VERDETTO: MODIFICHE RICHIESTE` o verdetto assente il check fallisce. Il
   parsing del verdetto è volutamente **fail-closed**: accetta solo la forma
   esatta; output non conforme o ambiguo fa fallire il check. La pubblicazione
   del commento non è mascherata: se `gh pr comment` fallisce, il job fallisce.

Nota: `--standalone --auto` è confinato a questo job CI read-only. Disattiva i
gate interattivi e non va riusato per comandi che scrivono o approvano
(`/implement`, `/pr`, `/gate`) né come sostituto di `/review` in locale, dove il
coordinatore produce `review.md` e il reviewer non pubblica commenti.
`--auto` approva automaticamente i permessi `ask` non negati: in CI restano
efficaci solo i `deny` espliciti dell'agente `reviewer` (`edit *`, `subagent *`,
`shell *` con allow solo su comandi read-only elencati nel frontmatter), quindi
non esiste fallback interattivo.

Il check vale anche per le PR di processo/tooling (es. branch `chore/...` senza
US/AC): in assenza di US il reviewer verifica coerenza con le decisioni
registrate in `AGENTS.md` §11 e la DoD con N/A motivati, senza applicare la regola
«spec/piano mancanti → MODIFICHE RICHIESTE» (vedi `.opencode/agents/reviewer.md` e
il prompt del workflow).

Configurazione richiesta:

- **Variabili di repository** (GitHub → Settings → Secrets and variables →
  Actions → Variables): `GCP_WIF_PROVIDER` (nome completo del provider, es.
  `projects/<PROJECT_NUMBER>/locations/global/workloadIdentityPools/<POOL>/providers/<PROVIDER>`)
  e `GCP_SERVICE_ACCOUNT` (e-mail del service account, es.
  `opencode-reviewer@cdg-2026-disi-ingsoftware-allo.iam.gserviceaccount.com`).
  Il progetto `cdg-2026-disi-ingsoftware-allo` e la location `global` sono
  configurati nel workflow tramite `GOOGLE_VERTEX_PROJECT` e
  `GOOGLE_VERTEX_LOCATION`.
- **Service account e WIF**: service account con ruolo minimo
  `roles/aiplatform.user` sul progetto; pool/provider WIF con binding
  `roles/iam.workloadIdentityUser` ristretto al repository
  `DavideFedeleMazzoleni/Quali.T`; usare il progetto con i crediti Vertex
  (l'accesso ai modelli via API/MaaS è stato verificato il 2026-12-17 senza
  abilitazione esplicita in Model Garden; dettagli in §6). Project ID, project
  number e path del provider WIF sono identificatori pubblici di configurazione,
  non credenziali.
- **Nessun secret a lunga durata**: la vecchia variabile `OPENCODE_API_KEY` non è
  più usata dal workflow e va rimossa dai secret di repository.
- **Branch protection di `develop`**: rendere obbligatori i check `ai-review (reviewer)`
  e i job di `ci.yml`. È un'impostazione GitHub, non versionata nel repository.
- **PR da fork / contributori esterni**: il job fallisce esplicitamente prima
  dell'autenticazione (policy crediti/WIF) e resta bloccante; la policy va decisa
  dall'umano in §7.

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

Prerequisiti locali per Vertex: credenziali ADC (`gcloud auth application-default login`)
e progetto/location risolvibili da OpenCode. Il workflow CI imposta
`GOOGLE_VERTEX_PROJECT=cdg-2026-disi-ingsoftware-allo` e
`GOOGLE_VERTEX_LOCATION=global`; in locale si possono esportare le stesse variabili
oppure configurare `gcloud config set project cdg-2026-disi-ingsoftware-allo` (OpenCode
accetta anche `GOOGLE_CLOUD_PROJECT`/`GCP_PROJECT`/`GCLOUD_PROJECT` e
`GOOGLE_CLOUD_LOCATION`/`VERTEX_LOCATION`, con location predefinita `global`).

Checklist quando si aggiunge o modifica un agente/comando:

1. frontmatter YAML valido: `description`, `mode`, `model` (con `#variant`
   quotato tra virgolette quando esiste; DeepSeek su Vertex non ha varianti di
   effort), `permissions` in ordine «regola ampia prima, eccezione dopo»;
2. il modello#variant esiste (`opencode models`) e compare in `opencode debug agents`;
3. i permessi effettivi non consentono merge/force-push e gli agenti di sola
   lettura non possono scrivere fuori dal loro perimetro;
4. il comando cita il gate successivo e non promette approvazioni automatiche;
5. aggiornare questo documento e, se cambia una decisione di progetto, `AGENTS.md` §11;
6. se il comando/agente tocca un handoff documentale, verificare che matrice trigger,
   owner, evidenza e gate successivo siano coerenti in tutti i file coinvolti.

Limiti noti:

- I modelli `muse-ember-1.1` e `deepseek-ai/deepseek-v4.1-flash-1017-maas` sono in
  stato `beta` su Vertex: disponibilità, prezzi e comportamento possono cambiare.
  Artificial Analysis pubblica solo la variante `max` di Ember e ha misurato
  DeepSeek 1214 (14/12/2026), mentre Vertex espone 1017 (17/10/2026); il prezzo
  per token coincide; lo smoke test di accesso del 2026-12-17 è superato, mentre
  il comportamento sulla review completa resta da confermare. Monitorare il
  consumo/budget GCP e ricontrollare i prezzi periodicamente.
- I permessi `shell` di `.opencode/opencode.jsonc` sono glob sul comando: coprono
  le forme comuni di force-push, merge e approvazione PR (anche con `git -C` o
  `--git-dir`), non ogni alias o chiamata indiretta. I subagent sviluppatori hanno
  `deny` esplicito su push e creazione/merge/review di PR; la garanzia reale resta
  la branch protection di `develop` e la review di un altro membro.
- Il reviewer locale (`/review`) e quello CI (`ai-review`) sono lo stesso agente
  ma con contesti diversi: in CI non vede modifiche non committate e non esegue
  test (è read-only); i test restano del job `backend`/`frontend`/`mobile` di
  `ci.yml`.
- Non esiste un agente separato per i test (scelta `D16`): il TDD è eseguito da
  `backend-developer`/`frontend-developer` come da protocollo `AGENTS.md` §10.

### Esito di attivazione (2026-12-17)

Registro delle verifiche eseguite fuori dal repository (le credenziali non sono
versionate); Project ID, project number e path WIF sono identificatori pubblici di
configurazione, non credenziali.

- API abilitate sul progetto `cdg-2026-disi-ingsoftware-allo`:
  `aiplatform.googleapis.com`, `iamcredentials.googleapis.com`,
  `sts.googleapis.com`.
- Service account `opencode-reviewer@cdg-2026-disi-ingsoftware-allo.iam.gserviceaccount.com`
  con ruolo `roles/aiplatform.user`; binding `roles/iam.workloadIdentityUser`
  per il principal set del repository.
- Pool WIF `github-pool` e provider `github-provider`
  (`projects/539745029278/locations/global/workloadIdentityPools/github-pool/providers/github-provider`);
  variabili di repository `GCP_WIF_PROVIDER` e `GCP_SERVICE_ACCOUNT` impostate;
  nessun secret `OPENCODE_API_KEY`.
- Check `ai-review (reviewer)`: prima prova d'esercizio sul commit `477b7cf`
  (PR #20), run verde in 57s
  (`https://github.com/DavideFedeleMazzoleni/Quali.T/actions/runs/50054816669`),
  con autenticazione WIF, generazione ADC, esecuzione del reviewer e commento
  pubblicato con `VERDETTO: APPROVATO`; il preflight senza variabili WIF fallisce
  esplicitamente. Le modifiche successive di hardening sono verificate dai run
  `ai-review (reviewer)` sulla stessa PR.
- Smoke test locale: risposta `OK` da `google-vertex/muse-ember-1.1#low` e da
  `google-vertex/deepseek-ai/deepseek-v4.1-flash-1017-maas`; chiamate REST
  dirette HTTP 200 (`publishers/meta/v1/responses` per Ember,
  `endpoints/openapi/chat/completions` per DeepSeek). L'abilitazione esplicita
  in Model Garden non è stata necessaria per l'accesso MaaS su progetto basato su
  crediti.

---

## 7. Checklist di attivazione umana

Passi che richiedono accessi o decisioni umane e non possono essere eseguiti
dagli agenti né versionati nel repository:

1. **Revisione e merge della PR di configurazione.** Un membro diverso
   dall'autore rivede la PR verso `develop` (`.opencode/`, workflow, questo
   documento, `AGENTS.md` §4/§8/§11 `D16`/`D17`) e la mergia manualmente.
2. **Progetto e crediti Vertex.** Confermare il progetto
   `cdg-2026-disi-ingsoftware-allo` (o aggiornare workflow, questo documento e
   `AGENTS.md` se cambia), verificare che i crediti coprano Vertex AI e che
   `aiplatform.googleapis.com` sia abilitato; impostare budget e avvisi GCP.
3. **Accesso ai modelli in Model Garden.** Abilitare `muse-ember-1.1` e
   `deepseek-ai/deepseek-v4.1-flash-1017-maas` nel progetto quando la console lo
   consente (su un progetto basato su crediti l'abilitazione esplicita può non
   essere disponibile); verificare che il service account abbia il ruolo
   `roles/aiplatform.user`. L'accesso MaaS via API è stato verificato il
   2026-12-17 (vedi §6 «Esito di attivazione»).
4. **Service account e Workload Identity Federation.** Creare il service account
   `opencode-reviewer@...` con ruolo minimo `roles/aiplatform.user`; creare pool e
   provider WIF; concedere `roles/iam.workloadIdentityUser` sul service account al
   principal set del repository
   (`principalSet://iam.googleapis.com/projects/<PROJECT_NUMBER>/locations/global/workloadIdentityPools/<POOL>/attribute.repository/DavideFedeleMazzoleni/Quali.T`);
   aggiungere le variabili di repository `GCP_WIF_PROVIDER` e `GCP_SERVICE_ACCOUNT`.
5. **Pulizia secret e permessi Actions.** Rimuovere `OPENCODE_API_KEY` dai secret
   di repository; verificare che il workflow possa ricevere `id-token: write`
   (permesso dichiarato in `opencode-review.yml`) e pubblicare il commento sulla
   PR (`GITHUB_TOKEN` con scrittura se limitato a livello organizzazione/repository).
6. **Branch protection su `develop`.** GitHub → Settings → Branches → regola su
   `develop`: richiedere una Pull Request con almeno un'approvazione di un altro
   membro; richiedere come status check obbligatori `ai-review (reviewer)` e i
   check di `ci.yml` (`changes`, `backend (test)`, `frontend (build)`,
   `mobile (flutter test)`, `compose (config)`); impedire il push diretto e il
   merge senza check verdi.
7. **PR da fork / policy esterna.** Il workflow fallisce esplicitamente prima
   dell'autenticazione per PR da fork (nessun credito consumato, check
   bloccante): decidere se chiedere un riallineamento su branch interno o
   rieseguire manualmente la review prima del merge.
8. **Prova del check `ai-review`.** Aprire una PR di prova (o usare la PR #20):
   verificare che il job `ai-review (reviewer)` commenti la PR e passi solo con
   `VERDETTO: APPROVATO`, fallendo con `VERDETTO: MODIFICHE RICHIESTE` o verdetto
   assente; verificare inoltre il messaggio esplicito in caso di variabili WIF
   mancanti. Esito: superato il 2026-12-17 (vedi §6 «Esito di attivazione»).
9. **Verifica locale della pipeline.** Con credenziali ADC
   (`gcloud auth application-default login`) e progetto/location impostati:
   `opencode debug agents` (7 agenti con i modelli Vertex attesi), `opencode models`,
   poi `/help` nella TUI per vedere i comandi `/us-start`, `/refine`, `/gate`,
   `/spec`, `/plan`, `/implement`, `/review`, `/pr`. Prerequisito per `/pr`:
   `gh auth status` autenticato con scope `repo` e `workflow`. Eseguire uno smoke
   test minimo su Ember 1.1 e su DeepSeek 1017 per confermare l'accesso via API e
   il comportamento dello snapshot 1017. Esito: superato il 2026-12-17 (vedi
   §6 «Esito di attivazione»).
10. **Manutenzione e costi.** Monitorare budget e consumo Vertex (in particolare
    DeepSeek 1017 sul reviewer); non ci sono secret OpenCode a lunga durata da
    ruotare. Se cambia progetto/SA/WIF aggiornare variabili, workflow e
    documentazione; ricontrollare periodicamente pricing e disponibilità perché i
    modelli sono `beta` e Artificial Analysis ha misurato DeepSeek 1214 mentre
    Vertex espone 1017.
