# US
<ID e titolo> · Closes #.. (se esiste una Issue)
## Cosa cambia
## AC ↔ verifica
| AC | Come è stato verificato |
| --- | --- |
## Definition of Done
> Fonte canonica di progetto: questa checklist. Va verificata voce per voce prima di
> chiudere l'issue; le voci non applicabili vanno marcate N/A con motivazione.
> Ogni verifica nella tabella "AC ↔ verifica" deve citare evidenza riproducibile
> (file di test e caso, comando eseguito con esito, oppure esempio richiesta/risposta
> per una verifica manuale); sono vietate attestazioni generiche senza riscontro.
> Le Definition of Done specifiche di epica/user story (es. `specs/<area>/intent.md`,
> `spec.md`/`plan.md` della US) si applicano **in aggiunta**, non in sostituzione.
### Da verificare prima della chiusura dell'issue
- [ ] Il codice è nel ramo feature/us-NN-slug.
- [ ] Ogni criterio di accettazione AC-USNN-YY ha un test automatico, oppure una verifica manuale documentata nel piano e riportata nella tabella "AC ↔ verifica" qui sopra.
- [ ] I test unit e di integrazione passano in CI.
- [ ] spec.md e plan.md della US sono presenti; le differenze tra piano ed esecuzione sono annotate (N/A se non applicabile, es. bugfix senza spec).
- [ ] docs/oas3.yaml descrive ogni endpoint nuovo o modificato.
- [ ] docs/backlog.md aggiornato con lo stato delle US completate.
- [ ] I requisiti non funzionali pertinenti sono verificati, con modalità, esito e limiti documentati (per gli RNF di misura — prestazioni, scalabilità, accessibilità/SUS — rimando alle US-11…US-14).
- [ ] Nessuna credenziale nel repository: i valori reali stanno solo nel file .env, mentre .env.example riporta solo i nomi.
- [ ] La traceability RF → US → AC → test è aggiornata.
- [ ] La documentazione impattata è coerente con il diff (README e guide di area, backlog, diagrammi, esempi di configurazione, OAS): task finale `T-DOCS` eseguito oppure `N/A` motivati; la review contiene la sezione `Coerenza documentale` senza finding bloccanti aperti.
### Design e interfaccia (se la PR tocca `frontend/`)
- [ ] Se cambiano valori o componenti: `DESIGN.md` e `frontend/design/tokens.css` aggiornati e `npx --yes @google/design.md@0.5.0 lint DESIGN.md` con 0 errori e 0 warning.
- [ ] `cd frontend; npm run design:check` e `npm run build` passano.
- [ ] Se cambia la UI: wireframe ASCII, sei domande e approvazione umana in `frontend/design/MOCKUP-REVIEW.md`; `frontend/design/mockup.html` aggiornato; scostamenti da MU-Fig.15–25 elencati o registrati come `CH-*`.
- [ ] Verifica locale WCAG 2.1 AA (contrasto ≥ 4.5:1, `:focus-visible`, label, `alt`, landmark unici); la misura completa resta di US-14 (`AC-US14-01/02`).
- [ ] Screenshot 1280×720 e 390×844 in `frontend/design/verifica/` senza overflow orizzontale.
- [ ] Nessun colore grezzo, nessun `<style scoped>` o stile inline cromatico; `docs/requirements.md`, `docs/oas3.yaml` e `docs/backlog.md` non modificati per il solo design framework.

### Gate di review e di sprint
- [ ] La Pull Request verso develop è approvata da un altro membro.
- [ ] I diagrammi dei componenti e delle classi sono aggiornati in docs/diagrams/ (fine sprint; bozza predisposta dall'agente, validazione e spunta di un membro umano).
- [ ] La retrospettiva dello sprint è scritta (bozza predisposta dall'agente, validazione e spunta di un membro umano).
