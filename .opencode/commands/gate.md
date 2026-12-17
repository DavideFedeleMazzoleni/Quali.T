---
description: "Gate umano di approvazione: porta un artefatto da bozza ad approvato solo se non ha domande aperte"
agent: "trade-coordinator"
---

L'umano chiede di approvare l'artefatto indicato in `$ARGUMENTS` (percorso file o US).

1. Individua il file dell'artefatto (`intent.md`, `refinement.md`, `spec.md`, `plan.md`).
2. Verifica che non contenga domande aperte non chiuse: `## Domande aperte` diverso da
   `Nessuna`, `GAP`/`CLAR` aperti, `Aree di concern` non risolte. Se ce ne sono, **rifiuta
   l'approvazione** ed elenca le domande che bloccano. Verifica inoltre, se applicabili,
   i presidi documentali della pipeline: una `spec.md` senza `Impatto documentale` motivato
   e un `plan.md` senza task finale `T-DOCS` (o `N/A` motivato) non sono approvabili.
3. Aggiorna solo lo stato dell'artefatto da `bozza`/`in revisione` a `approvato`.
4. Mostra il diff e crea il commit `docs: approva <artefatto>` (senza push).
5. Riporta il prossimo comando suggerito. Non delegare agli specialisti e non modificare
   altro.
