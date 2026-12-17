---
description: "Genera/aggiorna intent.md, la specifica tecnica della US e il contratto OpenAPI (bozza, gate umano)"
agent: "trade-coordinator"
---

Produci la specifica tecnica di `$ARGUMENTS` (US ed eventuali risposte alle domande aperte).

Prerequisiti bloccanti:
- `refinement.md` della US con `Stato: approvato` e nessun GAP/CLAR aperto (oppure US con
  specifica già approvata da aggiornare);
- `specs/<area>/intent.md` presente e con `Stato: approvato`; se manca, delega a
  `spec-writer` solo la bozza dell'intent con `Stato: bozza` e fermati al gate.

Passi:
1. Delega a `spec-writer` l'aggiornamento di `intent.md` (solo se necessario) e la scrittura
   di `specs/<area>/<us-dir>/spec.md` con `Stato: bozza`, endpoint, modello dati, scenari
   Given-When-Then collegati agli `AC-USNN-YY`, `Aree di concern`, `Domande aperte`, e
   l'estensione di `docs/oas3.yaml`.
2. Non modificare `docs/requirements.md`.
3. Riporta i file toccati, i concern e le domande aperte. Se ci sono concern o domande
   aperte, sono un gate bloccante: fermati e chiedi la decisione all'umano (le risposte si
   forniscono rieseguendo `/spec` con gli argomenti).
4. Indica il comando di approvazione: `/gate <percorso spec.md>`.
