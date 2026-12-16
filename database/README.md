# Database — guida ai file SQL

> Con il merge di US-02 (PR #9) e US-06 (PR #11) in `develop`, gli script sotto
> sono unificati anche su `develop` (su `main` la cartella non esiste):
> `schema.sql`/`seed.sql` sono la fonte per le installazioni nuove, le
> migration in `migrations/` servono solo ai database già creati dai prototipi.

> Nota per chi modifica `schema.sql`/`seed.sql`: i globalSetup Jest dividono
> questi file sugli `;` (split ingenuo in `backend/test/setup.js`): nessun
> `;` dentro commenti o letterali SQL.

| File | Branch | Cos'è |
| :--- | :--- | :--- |
| `schema.sql` | `develop` | Schema unificato US-02+US-06. Parte US-02 (task T-04): `utente` (nome, cognome, email unica, `pw` sempre hash scrypt o NULL per Google, `google_sub`, `stato` `in_attesa`/`attivo`/`sospeso`), `token_verifica_email` (solo hash SHA-256 del token), `email_outbox` (email di sviluppo, contiene il token in chiaro nel corpo: mai esporla in produzione né via API) e `negozio` completo US-06 (`telefono`, `tipo`, `stato_account`; email unica indipendente da `utente` per `AC-US02-03`). Idempotente (`DROP TABLE IF EXISTS` in ordine inverso alle FK, poi `CREATE`): ricrea le tabelle da zero. Esecuzione: `mysql -u <user> -p < database/schema.sql` (richiede le variabili `DB_*`, vedi `backend/.env.example`). Include anche `prodotto` del catalogo (FK verso `negozio`) |
| `schema.sql` (parte US-06) | `develop` (introdotta da US-06) | Nel file unificato (riga sopra): `pos` con `via`, `civico`, `comune`, `cap`, `latitudine`, `longitudine` e unicità su `via`+`civico`+`comune`+`cap` (`CH-ACC-14`), più `pos_neg`/`orario_gior` |
| `migrations/2026-12-10-public-pilot.sql` | `develop` (sessione US-06) | Aggiorna un database esistente: indirizzo/coordinate su `pos` (divergenza storica rispetto a `schema.sql`, v. `CH-ACC-14`), tabelle `token_verifica_negozio`/`email_outbox` e tabella `prodotto` (su installazioni nuove `prodotto` è già in `schema.sql` e la migration non serve per quella tabella). Da applicare una sola volta, dopo backup |
| `migrations/2026-12-13-merchant-hardening.sql` | `develop` (sessione US-06) | Hardening per database esistenti lato negoziante (seconda migration della sessione US-06; su installazioni nuove gli effetti sono gia in `schema.sql`: `negozio.descrizione`, indice non univoco su `orario_gior`, proprietario tipizzato su `email_outbox`) |
| `seed.sql` | `develop` | Dati di prova **solo sviluppo** (task T-05 + integrazione US-06): 3 utenti e negozio di prova US-02 con hash `scrypt$16384$8$1$…` (nessuna password in chiaro nelle righe US-02; password di prova documentate nel commento del file e generate con `backend/scripts/genera-hash.mjs`), più 3 negozi dimostrativi US-06 con hash D2 `scrypt$16384$8$1$…` (password di prova `test123`; dal D14 nessun formato legacy). Idempotente. Dipende da `schema.sql`: `mysql -u <user> -p < database/seed.sql` |
| `seed.sql` (parte US-06) | `develop` (sessione US-06) | Nel file unificato: i 3 negozi dimostrativi con posizioni/orari. I cittadini dimostrativi legacy con password in chiaro del prototipo US-06 non sono stati portati nel seed unificato (incompatibili con lo schema `utente` US-02) |
| `Prototipo_Finale_20261007.sql` | `develop` (legacy) | Snapshot legacy di prototipo: crea/usa il database **`Prototipo`** (non `qualit`). **Non eseguire** come schema del progetto: è solo riferimento storico per le tabelle del prototipo, e contiene un `DROP DATABASE IF EXISTS Prototipo` iniziale |

Lo schema unificato dei due account (cittadino/negozio) è il risultato del merge
US-02+US-06 in `develop` (PR #9 e PR #11): verifica email e outbox (US-02),
indirizzo a quattro campi e geolocalizzazione (US-06, `CH-ACC-14`).
Attenzione (D14): i DB locali con negozi creati con hash legacy
`scrypt$salt$key` devono essere ricreati (`schema.sql`+`seed.sql`) perché
quegli hash non verificano più. Le migration in `migrations/` restano solo
per aggiornare i database già esistenti creati dai prototipi dei branch
(vedi le rispettive `specs/.../spec.md` e `plan.md`).
