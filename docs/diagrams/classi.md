# Diagramma delle classi (entità) — bozza (aggiornamento US-01, 2026-12-17)

> Bozza predisposta dal coordinatore a partire da `database/schema.sql`
> (branch `feature/us-01-accesso-autenticazione`). Come da
> `docs/diagrams/README.md`, il diagramma non si considera verificato finché
> un membro del team non lo ha controllato rispetto al codice. Sono riportate
> le entità persistite e le relazioni principali; i dettagli dei campi sono
> quelli di `database/schema.sql` (qui abbreviati alle colonne rilevanti).

```mermaid
classDiagram
    class Utente {
        id_utente
        email
        pw
        stato
        token_version
        telefono
        indirizzo
        foto
        notifiche_offerte
        notifiche_email
        notifiche_sms
    }
    class Negozio {
        id_negozio
        email
        pw
        stato_account
        token_version
    }
    class Operatore {
        id_operatore
        email
        pw
        token_version
    }
    class TokenVerificaEmail {
        token_hash
        scadenza
    }
    class TokenResetPassword {
        token_hash
        scadenza
        usato
    }
    class EmailOutbox {
        destinatario
        oggetto
        corpo
        stato
    }
    class Pos {
        id_pos
        latitudine
        longitudine
    }
    class Prodotto {
        id_prodotto
    }

    Utente "1" --> "*" TokenVerificaEmail : verifica email
    Utente "1" --> "*" TokenResetPassword : reset (fk_utente)
    Negozio "1" --> "*" TokenResetPassword : reset (fk_negozio)
    Operatore "1" --> "*" TokenResetPassword : reset (fk_operatore)
    Utente "1" --> "*" EmailOutbox : outbox (fk_utente)
    Negozio "1" --> "*" EmailOutbox : outbox (fk_negozio)
    Operatore "1" --> "*" EmailOutbox : outbox (fk_operatore)
    Negozio "*" --> "*" Pos : pos_neg
    Negozio "1" --> "*" Prodotto : catalogo
```

Note US-01: `Operatore` è singleton applicativo (una sola riga, seed demo con
segnaposto `operatore@qualit.local`); `token_version` è presente su tutti e
tre i tipi di account e alimenta il claim `tv` dei JWT; `TokenResetPassword`
conserva solo l'hash SHA-256 del token, monouso con scadenza 1 ora; il
profilo cittadino aggiunge a `Utente` telefono, indirizzo, foto (solo
riferimento) e le tre preferenze di notifica.
