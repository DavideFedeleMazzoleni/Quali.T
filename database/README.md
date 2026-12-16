# Database — guida ai file SQL

> Su `develop` questa cartella contiene **solo questo README** (su `main` la cartella
> non esiste): gli script SQL elencati sotto esistono solo sui branch `feature/us-02` e
> `feature/us-06`, con contenuti **diversi per branch** (vedi `AGENTS.md` §2). Non applicare
> lo schema di un branch al database dell'altro senza allineare prima i branch.

| File | Branch | Cos'è |
| :--- | :--- | :--- |
| `schema.sql` | `feature/us-02` | Schema US-02 (task T-04): `utente` (nome, cognome, email unica, `pw` sempre hash scrypt o NULL per Google, `google_sub`, `stato` `in_attesa`/`attivo`/`sospeso`), `token_verifica_email` (solo hash SHA-256 del token), `email_outbox` (email di sviluppo, contiene il token in chiaro nel corpo: mai esporla in produzione né via API) e `negozio` minimale (solo `nome`/`email`/`pw`, unicità indipendente da `utente` per `AC-US02-03`). Idempotente (`DROP TABLE IF EXISTS` in ordine inverso alle FK, poi `CREATE`): ricrea le tabelle da zero. Esecuzione: `mysql -u <user> -p < database/schema.sql` (richiede le variabili `DB_*`, vedi `backend/.env.example`) |
| `schema.sql` | `feature/us-06` | Schema unificato per installazioni nuove: `utente` + `negozio`/`pos`/`pos_neg`/`orario_gior`; `pos` include `via`, `civico`, `comune`, `cap`, `latitudine`, `longitudine` con unicità su `via`+`civico`+`comune`+`cap` (`CH-ACC-14`) |
| `migrations/2026-12-10-public-pilot.sql` | `feature/us-06` | Aggiorna un database esistente: indirizzo/coordinate su `pos` (divergenza storica rispetto a `schema.sql`, v. `CH-ACC-14`), tabelle `token_verifica_negozio`/`email_outbox` e tabella `prodotto`. Da applicare una sola volta, dopo backup |
| `migrations/2026-12-13-merchant-hardening.sql` | `feature/us-06` | Hardening per database esistenti lato negoziante (seconda migration del branch `feature/us-06`) |
| `seed.sql` | `feature/us-02` | Dati di prova **solo sviluppo** (task T-05): utenti e negozio di prova con hash `scrypt$16384$8$1$…` (nessuna password in chiaro nelle righe; password di prova documentate nel commento del file e generate con `backend/scripts/genera-hash.mjs`). Idempotente. Dipende da `schema.sql`: `mysql -u <user> -p < database/seed.sql` |
| `seed.sql` | `feature/us-06` | Dati di prova **solo sviluppo**: cittadini dimostrativi con password in chiaro (dati legacy del prototipo su questo branch) e negozi con hash di prova `scrypt$…` senza parametri codificati. Idempotente; dipende dal suo `schema.sql` |
| `Prototipo_Finale_20261007.sql` | feature | Snapshot legacy di prototipo: crea/usa il database **`Prototipo`** (non `qualit`). **Non eseguire** come schema del progetto: è solo riferimento storico per le tabelle del prototipo, e contiene un `DROP DATABASE IF EXISTS Prototipo` iniziale |

Lo schema definitivo dei due account (cittadino/negozio) si compone unendo gli schemi dei
due branch al merge in `develop`: su `feature/us-02` sono già presenti verifica email e
outbox (US-02), su `feature/us-06` indirizzo a quattro campi, geolocalizzazione e migration
per i database esistenti (US-06, `CH-ACC-14`). Fino al merge, ogni `schema.sql`/`seed.sql`
vale solo per il suo branch (vedi le rispettive `specs/.../spec.md` e `plan.md`).
