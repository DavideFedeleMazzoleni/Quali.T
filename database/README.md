# Database — guida ai file SQL

> Su `develop` questa cartella contiene **solo questo README** (su `main` la cartella
> non esiste): gli script
> SQL elencati sotto esistono solo sui branch `feature/us-02` e `feature/us-06`
> (con contenuti diversi per branch: vedi `AGENTS.md` §2). I file `.sql` non vengono
> modificati da questo allineamento.

| File | Branch | Cos'è |
| :--- | :--- | :--- |
| `schema.sql` | feature | Punto di partenza dello schema **del branch** (non schema finale di progetto): su `feature/us-02` solo la tabella `utente`; su `feature/us-06` schema unificato `utente` + `negozio`/`pos`/`pos_neg`/`orario_gior`. Esecuzione: `mysql -u <user> -p < database/schema.sql` (richiede le variabili `DB_*`, vedi `backend/.env.example`) |
| `seed.sql` | feature | Dati di prova **solo sviluppo**: su `feature/us-02` le password dei cittadini sono in chiaro (su `feature/us-06` i negozi usano un hash di prova); idempotente. Dipende da `schema.sql`: `mysql -u <user> -p < database/seed.sql` |
| `Prototipo_Finale_20261007.sql` | feature | Snapshot legacy di prototipo: crea/usa il database **`Prototipo`** (non `qualit`). **Non eseguire** come schema del progetto: è solo riferimento storico per le tabelle del prototipo, e contiene un `DROP DATABASE IF EXISTS Prototipo` iniziale |

Lo schema definitivo dei due account (cittadino/negozio), tabelle di verifica email
e outbox sono l'oggetto delle sessioni TDD US-02/US-06 (vedi le rispettive
`specs/.../spec.md` e `plan.md`): non anticiparli qui.
