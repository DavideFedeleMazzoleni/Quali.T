---
description: "Apre la Pull Request verso develop con il template DoD compilato (senza merge)"
agent: "trade-coordinator"
---

Apri la Pull Request per `$ARGUMENTS`.

Prerequisiti bloccanti:
- `spec.md` e `plan.md` approvati; implementazione completata con test verdi;
- review locale presente in `specs/<area>/<us-dir>/review.md` con verdetto
  `VERDETTO: APPROVATO` (o finding bloccanti già risolti);
- working tree pulito; branch `feature/us-NN-slug` corrente.

Passi:
1. Esegui i gate locali pertinenti: backend `npm test` (e `npm run test:integration` se
   previsto); frontend `npm run design:check` + `npm run build`; mobile `flutter test` +
   `flutter analyze` se toccato.
2. Compila il corpo PR seguendo `.github/pull_request_template.md`: US, `Closes #n` se esiste
   una Issue, Cosa cambia, tabella AC ↔ verifica con evidenze riproducibili, checklist DoD
   voce per voce con N/A motivati.
3. Esegui `git push -u origin <branch>` e `gh pr create --base develop` con il corpo compilato
   (file temporaneo fuori dal repo, `--body-file`).
4. Riporta URL della PR e stato dei check CI (incluso `ai-review`). **Non fare merge e non
   approvare la PR**: review e merge restano di un altro membro.
