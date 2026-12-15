# Quali.T

Quali.T è un'applicazione mobile per la scoperta dei migliori prodotti locali nella
città di Trento. Permette di cercare prodotti, trovare chi li vende e prenotarli per
il ritiro in negozio. Completano il sistema un web "business" per i negozianti e un
pannello di moderazione per l'operatore del comune.

## Modello di lavoro

Ogni user story viene realizzata in **una sessione separata**, su **un branch
separato** (`feature/us-NN-slug`), con ciclo TDD per singolo acceptance criterion.
Il contesto completo per agenti/committenti — stack reale per branch, mappa dei
branch, protocollo di sessione, Definition of Done — è in [`AGENTS.md`](AGENTS.md);
i requisiti normativi sono in [`docs/requirements.md`](docs/requirements.md).

## Stack: presente vs target

Lo stack dichiarato a progetto è: backend Node.js/Express/MariaDB/JWT/Docker,
mobile Flutter, web Vue.js, test Jest/Supertest. **Non tutto è già presente, e lo
stato cambia per branch** (dettaglio in `AGENTS.md` §2):

| Ambito | Presente oggi | Solo target (ancora assente) |
| :--- | :--- | :--- |
| Backend | Node ≥ 24 (ESM), Express 5, `dotenv`; `mariadb` + `src/` sulle feature; `Dockerfile` singolo | JWT (solo prototipo negoziante su `feature/us-06`), Docker Compose |
| Frontend mobile | — | Flutter: nessun `mobile/` in nessun branch |
| Frontend web | Vue 3 + Vite in `frontend/` (mock **non collegato** a nessuna API) | Integrazione reale con il backend (sessioni US-02/US-06) |
| Test | `node --test` solo su `feature/us-06` | Jest/Supertest: pianificati, non ancora installati |

## Avvio rapido (comandi esistenti)

Backend (entrypoint `backend/index.js` su `develop`/`main`, `backend/src/index.js`
sulle feature; porta `PORT`, default 3000):

```powershell
cd backend
npm ci
npm start
```

Frontend web (presente su `develop` e sulle feature):

```powershell
cd frontend
npm ci
npm run dev     # sviluppo
npm run build   # build statica (gate CI)
```

Per requisiti, backlog, spec/plan per US, contratto API e guida ai file SQL:
`docs/requirements.md`, `docs/backlog.md` (solo feature), `docs/oas3.yaml`
(solo feature), `specs/`, `database/README.md`.
