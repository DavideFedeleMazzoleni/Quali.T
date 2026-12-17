---
description: "Refinement della US: AC con scenari, DoR, GAP/CLAR; le domande sono un gate bloccante"
agent: "trade-coordinator"
---

Esegui il refinement di `$ARGUMENTS` (US e, se presenti, risposte dello stakeholder da
registrare).

1. Individua area e cartella della US; verifica che il branch della US sia corrente.
2. Delega a `requirements-engineer` il lavoro su `specs/<area>/<us-dir>/refinement.md` con
   `Stato: bozza`, AC e scenari Given-When-Then, `GAP`, `CLAR`, `Domande aperte`, `Definition
   of Ready`, `How to Demo`.
3. Verifica che l'agente non abbia modificato `docs/requirements.md` (le modifiche normative
   passano da un gate umano e da una change `CH-*` in §8).
4. Riporta file scritto, GAP/CLAR numerati e domande. Se ci sono GAP/CLAR aperti, dichiara il
   gate bloccante e fermati: chiedi le risposte all'umano. Non procedere a `/spec`.
5. Se non ci sono domande aperte, indica il prossimo comando: `/gate <percorso refinement.md>`.
