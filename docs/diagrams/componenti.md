# Diagramma dei componenti — bozza (aggiornamento US-01, 2026-12-17)

> Bozza predisposta dal coordinatore a partire dal codice presente nel
> repository (branch `feature/us-01-accesso-autenticazione`). Come da
> `docs/diagrams/README.md`, il diagramma non si considera verificato finché
> un membro del team non lo ha controllato rispetto al codice. Mostra la
> composizione dopo US-01 (accesso/autenticazione per i tre ruoli).

```mermaid
flowchart LR
    subgraph Clienti["Clienti"]
        Mob["App mobile Flutter<br/>(mobile/lib/src/features:<br/>accesso, registrazione,<br/>verifica, profilo, google)"]
        Web["Web Vue<br/>(frontend/src)<br/>business + superficie operatore<br/>separata + viste accesso"]
    end

    subgraph Backend["Backend Node/Express (backend/src)"]
        Utenti["routes/utenti.js<br/>/utenti*"]
        NegoziR["routes/negozi.js<br/>/negozi*"]
        OperatoriR["routes/operatori.js<br/>/operatori*"]
        ProdottiR["routes/prodotti.js<br/>/prodotti*"]
        MW["auth/authenticate.js<br/>middleware comune per ruolo<br/>(claim tv, token_version)"]
        Lib["lib/<br/>login · sessione · cambio-password<br/>reset-password · password · token<br/>outbox · google · validazione · errori"]
        Utenti --> Lib
        NegoziR --> Lib
        OperatoriR --> Lib
        ProdottiR --> Lib
        MW --> Lib
    end

    subgraph Dati["MariaDB (database/schema.sql)"]
        DB[("utente · negozio · operatore<br/>token_verifica_email<br/>token_reset_password<br/>email_outbox · pos · prodotto")]
    end

    Google["Google Identity<br/>(verifica id_token)"]
    Outbox["Email outbox<br/>(invio simulato in sviluppo)"]

    Mob -->|"/utenti*"| Utenti
    Web -->|"/negozi*, /operatori*"| NegoziR
    Web --> OperatoriR
    Utenti --> DB
    NegoziR --> DB
    OperatoriR --> DB
    ProdottiR --> DB
    Lib --> DB
    Lib --> Google
    Lib --> Outbox
```

Componenti introdotti/estesi da US-01, derivati dal codice: router
`operatori.js`; moduli `lib/login.js`, `lib/sessione.js`,
`lib/cambio-password.js`, `lib/reset-password.js`; middleware parametrico per
ruolo in `auth/authenticate.js`; tabelle `operatore` e
`token_reset_password`; viste web `view/accesso/` e superficie operatore
separata; feature Flutter `accesso/` e `profilo/`.
