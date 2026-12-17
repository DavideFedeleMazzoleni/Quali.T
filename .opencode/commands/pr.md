---
description: "Apre la Pull Request verso develop con il template DoD compilato (senza merge)"
agent: "trade-coordinator"
---

Apri la Pull Request per `$ARGUMENTS`.

Prerequisiti bloccanti:
- `spec.md` e `plan.md` approvati; implementazione completata con test verdi;
- review locale presente in `specs/<area>/<us-dir>/review.md` con verdetto
  `VERDETTO: APPROVATO` (o finding bloccanti già risolti) e sezione
  `Coerenza documentale` senza finding bloccanti aperti;
- task finale `T-DOCS` eseguito con report, oppure `N/A` documentale motivato accettato in
  review;
- working tree pulito; branch `feature/us-NN-slug` corrente.

Passi:
1. Esegui i gate locali pertinenti: backend `npm test` (e `npm run test:integration` se
   previsto); frontend `npm run design:check` + `npm run build`; mobile `flutter test` +
   `flutter analyze` se toccato. Confronta anche il diff finale con `Impatto documentale`
   e `T-DOCS`: se documenti impattati risultano mancanti o incoerenti, fermati e rimanda a
   `/implement` (non correggere in silenzio durante `/pr`). Se la documentazione è cambiata
   dopo la review approvata, riesegui almeno il controllo delta di coerenza documentale
   prima di aprire la PR.
2. Compila il corpo PR seguendo `.github/pull_request_template.md`: US, `Closes #n` se esiste
   una Issue, Cosa cambia, tabella AC ↔ verifica con evidenze riproducibili, checklist DoD
   voce per voce con N/A motivati.
3. Esegui `git push -u origin <branch>` e `gh pr create --base develop` con il corpo compilato
   (file temporaneo fuori dal repo, `--body-file`).
4. Riporta URL della PR e stato dei check CI (incluso `ai-review`). **Non fare merge e non
   approvare la PR**: review e merge restano di un altro membro.
