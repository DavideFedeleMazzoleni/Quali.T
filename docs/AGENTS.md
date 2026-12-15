Leggi README.md e docs/requirements.md.
Genera AGENTS.md come file di contesto per le future sessioni OpenCode.
Includi: convenzioni di stack, vincoli espliciti, dove trovare
requisiti e artefatti, come citare gli identificatori (RF, UC, US, AC).
Non inventare dettagli architetturali — il codice non esiste ancora.
Prima di chiudere un issue o una PR, verifica la Definition of Done di progetto
(canonica: `.github/pull_request_template.md`, sezione "Definition of Done") voce
per voce, riportando l'esito nella tabella AC ↔ verifica della PR; le voci non
applicabili vanno marcate N/A con motivazione. Le DoD di epica/user story sono
aggiuntive, non sostitutive. Ogni verifica nella tabella AC ↔ verifica deve citare
evidenza riproducibile (test e caso, comando con esito, o esempio richiesta/risposta).
Per gli RNF di misura (prestazioni, scalabilità, accessibilità/SUS): rimando a
US-11…US-14, non spunte come verificati in locale. Se `gh` è installato e autenticato,
l'agente può aprire la PR verso develop e verificare gli esiti CI (la CI gira anche sui
push `feature/**`); l'approvazione resta di un altro membro e il login `gh` è un atto
interattivo dell'utente. Diagrammi: `docs/diagrams/README.md` (bozza agente,
validazione umana, fine sprint).