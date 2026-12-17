---
description: "Esegue il piano approvato della US con TDD, task per task, e commit con ID"
agent: "trade-coordinator"
---

Implementa la US `$ARGUMENTS` seguendo `spec.md` e `plan.md` approvati.

Prerequisiti bloccanti:
- `spec.md` e `plan.md` con `Stato: approvato` e nessuna domanda aperta;
- la spec contiene `Impatto documentale` e il piano contiene il task finale `T-DOCS`
  (o `N/A` documentale motivato);
- branch `feature/us-NN-slug` corrente; modalità sequenziale, nessun worktree.

Passi:
1. Delega a `backend-developer` e/o `frontend-developer` (in base ai task del piano)
   l'esecuzione dei task funzionali task per task: test rossi prima, codice minimo,
   esecuzione test, refactor, commit atomico con gli ID
   (es. `feat(area): ... [RFx, US-NN, AC-USNN-YY]`).
2. Dopo ogni task verifica l'esito dei test, leggi il diff e il commit; non segnare un task
   come completato senza evidenza.
3. A task funzionali completati, delega a `spec-writer` il task finale `T-DOCS`: allinea al
   comportamento reale solo i documenti elencati nell'impatto documentale/nel piano
   (aggiornamento, verifica senza modifiche oppure `N/A` motivato) e chiedi un report
   documento per documento. Verifica il report e il diff documentale; committalo tu come
   coordinatore se lo specialista non può committare. Senza evidenza `T-DOCS`, non passare
   alla review.
4. Se un task non torna o emerge un requisito non previsto: fermati, non modificare il piano
   in silenzio e non proseguire; il piano si corregge con `/plan` e un nuovo `/gate`.
5. Non fare push, non aprire PR (li fa `/pr`) e non fare merge.
6. Al termine indica il prossimo comando: `/review US-NN`.
