---
description: "Genera il piano di implementazione TDD della US (bozza, gate umano)"
agent: "trade-coordinator"
---

Produci il piano di implementazione di `$ARGUMENTS` (US ed eventuali risposte).

Prerequisito bloccante: `spec.md` della US con `Stato: approvato`, senza concern o domande
aperte.

1. Delega a `plan-writer` la scrittura di `specs/<area>/<us-dir>/plan.md` con `Stato: bozza`,
   task in ordine di dipendenza e test prima dell'implementazione con gli AC verificati.
2. Riporta file, task e blocchi; fermati al gate.
3. Indica il comando di approvazione: `/gate <percorso plan.md>`.
