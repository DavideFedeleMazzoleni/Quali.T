# Diagrammi di progetto

Questa cartella raccoglie i diagrammi di architettura del progetto. La loro
presenza aggiornata è un gate della Definition of Done di progetto
(`.github/pull_request_template.md`, sezione "Gate di review e di sprint").

## Diagrammi attesi

Aggiornati alla fine di ogni sprint:

- diagramma dei componenti;
- diagramma delle classi.

## Regole

- Formato Mermaid in file Markdown, salvo decisione contraria registrata.
- I diagrammi derivano dal codice presente nel repository: non inventare
  componenti o classi non implementati; in caso di dubbio, segnalare la lacuna
  invece di colmarla con ipotesi.
- Aggiornare i diagrammi quando la composizione dei componenti o le classi
  cambiano, non solo a fine sprint.
- Bozza predisposta dall'agente, validazione e spunta di un membro umano:
  un diagramma generato dall'agente non si considera verificato finché un
  membro del team non lo ha controllato rispetto al codice.
