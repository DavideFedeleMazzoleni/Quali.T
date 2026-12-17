---
description: "Genera il piano di implementazione TDD della US (bozza, gate umano)"
agent: "trade-coordinator"
---

Produci il piano di implementazione di `$ARGUMENTS` (US ed eventuali risposte).

Prerequisito bloccante: `spec.md` della US con `Stato: approvato`, senza concern o domande
aperte.

1. Delega a `plan-writer` la scrittura di `specs/<area>/<us-dir>/plan.md` con `Stato: bozza`,
   task in ordine di dipendenza e test prima dell'implementazione con gli AC verificati.
   Il piano deve tradurre la sezione `Impatto documentale` della spec in un task finale
   obbligatorio `T-DOCS`, eseguito da `spec-writer` dopo i task funzionali e prima della
   regressione/review, con file documentali espliciti ed esito atteso per ciascuno
   (aggiornamento, verifica senza modifiche oppure `N/A` motivato).
2. Riporta file, task (incluso `T-DOCS`) e blocchi; fermati al gate. Se la spec non contiene
   l'impatto documentale o il piano non contiene `T-DOCS`/`N/A` motivato, il piano è
   incompleto: segnalalo come blocco del gate G3.
3. Indica il comando di approvazione: `/gate <percorso plan.md>`.
