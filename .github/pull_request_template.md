# US
<ID e titolo> · Closes #.. (se esiste una Issue)
## Cosa cambia
## AC ↔ verifica
| AC | Come è stato verificato |
## Definition of Done
- [ ] Il codice è nel ramo feature/us-NN-slug e la Pull Request verso develop è approvata da un altro membro.
- [ ] Ogni criterio di accettazione AC-USNN-YY ha un test automatico, oppure una verifica manuale documentata nel piano.
- [ ] I test unit e di integrazione passano in CI.
- [ ] spec.md e plan.md della US sono presenti; le differenze tra piano ed esecuzione sono annotate.
- [ ] docs/openapi3.yaml descrive ogni endpoint nuovo o modificato.
- [ ] docs/backlog.md aggiornato con lo stato delle US completate.
- [ ] Il diagramma dei componenti e quello delle classi sono aggiornati in docs/diagrams/ alla fine dello sprint.
- [ ] I requisiti non funzionali pertinenti sono verificati
- [ ] Nessuna credenziale nel repository: i valori reali stanno solo nel file .env, mentre .env.example riporta solo i nomi.
- [ ] La traceability RF → US → AC → test è aggiornata.
- [ ] La retrospettiva dello sprint è scritta.
