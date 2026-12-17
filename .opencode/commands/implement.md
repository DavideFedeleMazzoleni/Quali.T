---
description: "Esegue il piano approvato della US con TDD, task per task, e commit con ID"
agent: "trade-coordinator"
---

Implementa la US `$ARGUMENTS` seguendo `spec.md` e `plan.md` approvati.

Prerequisiti bloccanti:
- `spec.md` e `plan.md` con `Stato: approvato` e nessuna domanda aperta;
- branch `feature/us-NN-slug` corrente; modalità sequenziale, nessun worktree.

Passi:
1. Delega a `backend-developer` e/o `frontend-developer` (in base ai task del piano)
   l'esecuzione task per task: test rossi prima, codice minimo, esecuzione test, refactor,
   commit atomico con gli ID (es. `feat(area): ... [RFx, US-NN, AC-USNN-YY]`).
2. Dopo ogni task verifica l'esito dei test, leggi il diff e il commit; non segnare un task
   come completato senza evidenza.
3. Se un task non torna o emerge un requisito non previsto: fermati, non modificare il piano
   in silenzio e non proseguire; il piano si corregge con `/plan` e un nuovo `/gate`.
4. Non fare push, non aprire PR (li fa `/pr`) e non fare merge.
5. Al termine indica il prossimo comando: `/review US-NN`.
