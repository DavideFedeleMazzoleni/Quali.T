---
description: "Review read-only della US contro spec, AC e DoD: tabella AC ↔ verifica, finding, verdetto"
agent: "trade-coordinator"
---

Esegui la review di `$ARGUMENTS` (es. `US-07`).

1. Delega a `reviewer` (read-only) la produzione di: tabella AC ↔ verifica con evidenza
   riproducibile, sezione obbligatoria `Coerenza documentale` che confronta diff finale,
   `Impatto documentale` della spec, task `T-DOCS` del piano e report di chiusura,
   checklist DoD di `.github/pull_request_template.md` voce per voce con N/A motivati,
   finding ordinati per gravità, verdetto finale su una riga esatta
   (`VERDETTO: APPROVATO` oppure `VERDETTO: MODIFICHE RICHIESTE`). Affermazioni fattualmente
   false o fuorvianti in README, guide, backlog, diagrammi, esempi di configurazione o OAS
   sono finding bloccanti; refusi o imprecisioni senza impatto operativo restano minori.
2. Salva il report in `specs/<area>/<us-dir>/review.md` con data e verdetto (il reviewer non
   scrive: il file lo scrive il coordinatore).
3. Riporta sintesi, finding bloccanti e verdetto. Non modificare codice, spec o piano e non
   fare merge. Se il verdetto è `MODIFICHE RICHIESTE`, indica cosa correggere e fermati.
