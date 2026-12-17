---
description: "Prende in carico una US in modalità sequenziale e prepara il branch feature/us-NN-slug"
agent: "trade-coordinator"
---

Prendi in carico la user story `$ARGUMENTS` (formato `US-NN`, es. `US-07`).

1. Leggi `AGENTS.md`, `docs/opencode-agents.md`, `docs/backlog.md` e la scheda della US in
   `docs/requirements.md`.
2. Verifica che la US sia nel backlog e che le dipendenze siano soddisfatte; se non lo sono,
   fermati e segnala.
3. Verifica che il working tree sia pulito (`git status`) e aggiorna `develop`
   (`git switch develop`, `git pull`). Se ci sono modifiche non committate, fermati.
4. Crea il branch `feature/us-NN-slug` da `develop` (slug dalla US).
   Modalità sequenziale: NON creare worktree e non aprire altre US in parallelo.
5. Individua l'area in `specs/` e la cartella della US; se non esistono ancora, proponi il
   percorso coerente con `specs/accesso-autenticazione/` e fermati per conferma.
6. Riporta: US, area, branch, stato DoR, prossimo comando consigliato (`/refine US-NN`).
   Non passare al passo successivo senza un comando esplicito.
