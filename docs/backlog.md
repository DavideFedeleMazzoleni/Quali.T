# Backlog — Quali.T

Backlog delle user story del progetto Quali.T, derivato dalla baseline di progetto (il PDF sorgente non è versionato nel repository; la fonte normativa in repo è `docs/requirements.md`).

La colonna **Stato** riporta lo stato di completamento. Vocabolario: `Da fare` → `In corso` → `Completata` (quest'ultima solo dopo merge della PR e verifica della Definition of Done di progetto, `AGENTS.md` §10).

| Stato | Priorità | ID | User Story | SP | Riferimenti | Dipende da | Sprint |
| :---: | :---: | :--- | :--- | :---: | :--- | :--- | :--- |
| Da fare | 1 | US-01 | Accesso e autenticazione utenti e negozianti | 5 | RF1, RF2, RF4; UC-03 | US-02, US-06 | Sprint 1 |
| Completata | 1 | US-02 | Registrazione nuovo cittadino | 5 | RF1, RF4; UC-04; Issue #1 | - | Sprint 1 |
| Da fare | 1 | US-03 | Ricerca e consultazione prodotti e negozi | 8 | RF3, RF6, RF9; UC-01 | - | Sprint 2 |
| Da fare | 2 | US-04 | Gestione della lista spesa locale ed accesso offline | 2 | RF3, RF13; UC-02 | US-01 | Sprint 3 |
| Da fare | 3 | US-05 | Prenotazione prodotti | 3 | RF7, RF8, RF15; UC-05, UC-10 | US-03 | Sprint 3 |
| Completata | 1 | US-06 | Registrazione e gestione del profilo negozio | 5 | RF1, RF5; UC-07; Issue #2 | - | Sprint 1 |
| Da fare | 1 | US-07 | Gestione catalogo prodotti, categorie e promozioni | 5 | RF10, RF11, RF12; UC-08 | US-06 | Sprint 2 |
| Da fare | 3 | US-08 | Gestione prenotazioni e conferma ritiri | 3 | RF7, RF14; UC-09 | US-06 | Sprint 3 |
| Da fare | 3 | US-09 | Valutazione ed eventuale segnalazione del negozio | 3 | RF14; UC-06 | US-01 | Sprint 3 |
| Da fare | 3 | US-10 | Moderazione e gestione delle segnalazioni da parte dell'operatore | 1 | RF14, RF15; UC-10 | US-09 | Sprint 3 |
| Da fare | 4 | US-11 | Efficienza nelle prestazioni di ricerca e tempi di risposta | 5 | RNF1, RNF4; UC-01 | - | Sprint 5 |
| Da fare | 4 | US-12 | Gestione dei picchi di affluenza e scalabilità del servizio | 8 | RNF2; UC-05, UC-09 | - | Sprint 4 |
| Da fare | 4 | US-13 | Sicurezza delle comunicazioni e protezione della privacy | 2 | RNF5, RNF12; UC-03, UC-04, UC-05 | - | Sprint 5 |
| Da fare | 4 | US-14 | Accessibilità universale dell'interfaccia utente | 2 | RNF7; UC-01, UC-02, UC-08 | - | Sprint 5 |

Note operative per le US dipendenti:

- `US-01` dipende da `US-02` (completata, sessione TDD su `feature/us-02`):
  il login deve consentire solo `stato = 'attivo'` e negare `in_attesa` con
  `403` (scenario S15 della spec US-02); i `PATCH /utenti` pubblici sono
  rimossi e la modifica profilo/cambio password autenticati sono di US-01.
- `US-06` è completata in `develop` (PR #11 mergiata, DoD verificata nel suo
  plan). Il suo contratto richiede geocodifica server-side
  (`GOOGLE_MAPS_API_KEY`) e negozio `stato_account = 'attivo'` per login,
  ricerca e scheda pubblica. Le dipendenze di `US-01` (US-02 e US-06) sono
  quindi soddisfatte.
- `US-07` (catalogo): la base CRUD/import prodotti è già presente in
  `develop` (introdotta con il lavoro US-06 su `/prodotti*`); restano da
  completare categorie/promo e integrazione frontend secondo spec US-07.
  Lo stato resta `Da fare` finché la DoD di US-07 non è verificata.
