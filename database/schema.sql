-- Quali.T — Schema del database (US-02 + US-06, unificato al merge in develop)
-- US-02 / T-04: tabelle `utente`, `token_verifica_email`, `email_outbox`.
-- US-06 / CH-ACC-14: `negozio` completo con `pos` (indirizzo a quattro campi
--   via/civico/comune/cap, coordinate obbligatorie), `pos_neg`, `orario_gior`,
--   oltre a `prodotto` del catalogo negozio (CREATE in coda al file).
-- Esecuzione manuale (sviluppo): mysql -u <user> -p < database/schema.sql
-- I test applicano questo file sul DB qualit_test gia' selezionato (backend/test/setup.js).
-- Idempotente: le DROP in ordine inverso alle FK precedono le CREATE.

CREATE DATABASE IF NOT EXISTS qualit
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE qualit;

DROP TABLE IF EXISTS token_reset_password;
DROP TABLE IF EXISTS email_outbox;
DROP TABLE IF EXISTS token_verifica_email;
DROP TABLE IF EXISTS orario_gior;
DROP TABLE IF EXISTS pos_neg;
DROP TABLE IF EXISTS pos;
DROP TABLE IF EXISTS utente;
DROP TABLE IF EXISTS prodotto;
DROP TABLE IF EXISTS operatore;
DROP TABLE IF EXISTS negozio;

-- US-02 / spec §5.1: account cittadino.
-- `pw` e' sempre un hash scrypt (mai testo in chiaro), NULL solo per Google.
CREATE TABLE utente (
    id_utente INT AUTO_INCREMENT,
    nome VARCHAR(100) NOT NULL,
    cognome VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL,
    pw VARCHAR(255) NULL,
    google_sub VARCHAR(255) NULL,
    stato ENUM('in_attesa', 'attivo', 'sospeso') NOT NULL DEFAULT 'in_attesa',
    data_registrazione DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_verifica_email DATETIME NULL,
    punti INT NOT NULL DEFAULT 0,
    -- US-01 / spec §5.1: versione token JWT (invalidazione cambio/reset) e
    -- colonne profilo MU-Fig.4 (telefono/indirizzo/foto solo riferimento).
    token_version INT NOT NULL DEFAULT 0,
    telefono VARCHAR(20) NULL,
    indirizzo VARCHAR(255) NULL,
    foto VARCHAR(255) NULL,
    notifiche_offerte BOOLEAN NOT NULL DEFAULT TRUE,
    notifiche_email BOOLEAN NOT NULL DEFAULT TRUE,
    notifiche_sms BOOLEAN NOT NULL DEFAULT FALSE,

    PRIMARY KEY (id_utente),
    UNIQUE KEY uk_utente_email (email),
    UNIQUE KEY uk_utente_google_sub (google_sub),

    CONSTRAINT chk_utente_punti
        CHECK (punti >= 0),
    CONSTRAINT chk_utente_credenziali
        CHECK (pw IS NOT NULL OR google_sub IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- US-02 / spec §5.2: token di verifica email (solo hash SHA-256 in tabella).
CREATE TABLE token_verifica_email (
    id_token INT AUTO_INCREMENT,
    fk_utente INT NOT NULL,
    token_hash CHAR(64) NOT NULL,
    data_creazione DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_scadenza DATETIME NOT NULL,
    data_utilizzo DATETIME NULL,

    PRIMARY KEY (id_token),
    UNIQUE KEY uk_token_verifica_hash (token_hash),
    KEY idx_token_verifica_utente (fk_utente),

    CONSTRAINT fk_token_verifica_utente
        FOREIGN KEY (fk_utente)
        REFERENCES utente(id_utente)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- La CREATE di email_outbox e piu sotto, dopo `negozio`: le sue FK di
-- proprietario (hardening US-06) referenziano `negozio` e `utente`.

-- US-06 / RF5 / UC-07: profilo completo del negozio (nasce 'attivo' alla
-- registrazione, 'sospeso' e' predisposizione per US-10).
CREATE TABLE negozio (
    id_negozio INT AUTO_INCREMENT,
    nome VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL,
    pw VARCHAR(255) NOT NULL,
    telefono VARCHAR(20) NULL,
    descrizione TEXT NULL,
    tipo ENUM('temporaneo', 'permanente') NOT NULL,
    stato_account ENUM('attivo', 'sospeso') NOT NULL DEFAULT 'attivo',
    -- US-01 / spec §5.5 (default 0: rende validi i token legacy §2.4).
    token_version INT NOT NULL DEFAULT 0,

    PRIMARY KEY (id_negozio),
    UNIQUE KEY uk_negozio_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- US-01 / spec §5.2: account operatore unico e condiviso (singleton PK=1 +
-- CHECK), provisioning solo manuale, nessun endpoint di creazione.
CREATE TABLE operatore (
    id_operatore INT NOT NULL,
    email VARCHAR(255) NOT NULL,
    pw VARCHAR(255) NOT NULL,
    stato_account ENUM('attivo', 'sospeso') NOT NULL DEFAULT 'attivo',
    token_version INT NOT NULL DEFAULT 0,
    data_creazione DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (id_operatore),
    UNIQUE KEY uk_operatore_email (email),
    CONSTRAINT chk_operatore_singleton CHECK (id_operatore = 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- US-01 / spec §5.3: token di reset password per i tre ruoli (solo hash
-- SHA-256, monouso, scadenza 1 h). Esattamente una FK valorizzata:
-- esclusivita' applicativa in transazione.
CREATE TABLE token_reset_password (
    id_token_reset INT AUTO_INCREMENT,
    ruolo ENUM('cittadino', 'negozio', 'operatore') NOT NULL,
    fk_utente INT NULL,
    fk_negozio INT NULL,
    fk_operatore INT NULL,
    token_hash CHAR(64) NOT NULL,
    data_creazione DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_scadenza DATETIME NOT NULL,
    data_utilizzo DATETIME NULL,

    PRIMARY KEY (id_token_reset),
    UNIQUE KEY uk_token_reset_hash (token_hash),
    KEY idx_token_reset_utente (fk_utente),
    KEY idx_token_reset_negozio (fk_negozio),
    KEY idx_token_reset_operatore (fk_operatore),

    CONSTRAINT fk_token_reset_utente
        FOREIGN KEY (fk_utente)
        REFERENCES utente(id_utente)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_token_reset_negozio
        FOREIGN KEY (fk_negozio)
        REFERENCES negozio(id_negozio)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_token_reset_operatore
        FOREIGN KEY (fk_operatore)
        REFERENCES operatore(id_operatore)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- US-02 / spec §5.3 + hardening US-06 (migration 2026-12-13 unificata qui):
-- outbox di sviluppo (simulazione invio email). Contiene il token in chiaro
-- nel corpo: mai esporla in produzione ne' via API. Il `tipo` unifica i
-- valori US-02 (purpose: verifica_email/reimpostazione_password, inseriti
-- dal codice senza FK) con quelli US-06 (owner: negozio/utente/legacy).
CREATE TABLE email_outbox (
    id_email INT AUTO_INCREMENT,
    tipo ENUM('verifica_email', 'reimpostazione_password', 'negozio', 'utente', 'legacy') NOT NULL DEFAULT 'legacy',
    fk_negozio INT NULL,
    fk_utente INT NULL,
    fk_operatore INT NULL,
    destinatario VARCHAR(255) NOT NULL,
    oggetto VARCHAR(255) NOT NULL,
    corpo TEXT NOT NULL,
    data_creazione DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_invio DATETIME NULL,

    PRIMARY KEY (id_email),
    KEY idx_outbox_destinatario (destinatario),
    KEY idx_email_outbox_negozio (fk_negozio),
    KEY idx_email_outbox_utente (fk_utente),
    KEY idx_email_outbox_operatore (fk_operatore),

    CONSTRAINT fk_email_outbox_negozio
        FOREIGN KEY (fk_negozio)
        REFERENCES negozio(id_negozio)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_email_outbox_utente
        FOREIGN KEY (fk_utente)
        REFERENCES utente(id_utente)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_email_outbox_operatore
        FOREIGN KEY (fk_operatore)
        REFERENCES operatore(id_operatore)
        ON DELETE CASCADE
        ON UPDATE CASCADE
    -- Nessun CHECK proprietario: MariaDB rifiuta i CHECK su colonne FK
    -- (errore 1901), quindi l'esclusivita negozio/utente resta applicativa.
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- US-06 / CH-ACC-14: posizione fisica con indirizzo univoco a quattro campi
-- e coordinate geocodificate obbligatorie.
CREATE TABLE pos (
    id_pos INT AUTO_INCREMENT,
    via VARCHAR(255) NOT NULL,
    civico VARCHAR(20) NOT NULL,
    comune VARCHAR(255) NOT NULL,
    cap CHAR(5) NOT NULL,
    latitudine DECIMAL(10, 7) NOT NULL,
    longitudine DECIMAL(10, 7) NOT NULL,

    PRIMARY KEY (id_pos),
    CONSTRAINT chk_pos_latitudine CHECK (latitudine BETWEEN -90 AND 90),
    CONSTRAINT chk_pos_longitudine CHECK (longitudine BETWEEN -180 AND 180),
    UNIQUE KEY uk_pos_indirizzo (via, civico, comune, cap)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE pos_neg (
    fk_pos INT NOT NULL,
    fk_negozio INT NOT NULL,

    PRIMARY KEY (fk_pos, fk_negozio),

    CONSTRAINT fk_pos_neg_pos
        FOREIGN KEY (fk_pos)
        REFERENCES pos(id_pos)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_pos_neg_negozio
        FOREIGN KEY (fk_negozio)
        REFERENCES negozio(id_negozio)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE orario_gior (
    id_orario INT AUTO_INCREMENT,
    g_set ENUM('lun', 'mar', 'mer', 'gio', 'ven', 'sab', 'dom') NOT NULL,
    ora_aper TIME NOT NULL,
    ora_chius TIME NOT NULL,
    fk_pos INT NOT NULL,

    PRIMARY KEY (id_orario),
    -- Indice non univoco (hardening US-06): l'unicita del giorno e
    -- garantita dalla validazione applicativa, non dal DB.
    KEY idx_orario_pos_giorno (fk_pos, g_set),

    CONSTRAINT fk_orario_pos
        FOREIGN KEY (fk_pos)
        REFERENCES pos(id_pos)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT chk_orario
        CHECK (ora_aper < ora_chius)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- US-06 (catalogo): prodotto del negozio. DDL originariamente nella
-- migration 2026-12-10-public-pilot per i DB esistenti, ora nello schema
-- unificato: le nuove installazioni la ottengono da qui e le rotte
-- /prodotti* la interrogano (aggiornato_il usato per ordinare la ricerca
-- pubblica).
CREATE TABLE prodotto (
    id_prodotto INT AUTO_INCREMENT,
    fk_negozio INT NOT NULL,
    nome VARCHAR(255) NOT NULL,
    categoria VARCHAR(100) NOT NULL DEFAULT 'Altro',
    prezzo DECIMAL(10, 2) NOT NULL,
    quantita INT NOT NULL DEFAULT 0,
    allergeni VARCHAR(1000) NOT NULL DEFAULT '',
    tag TEXT NOT NULL,
    pubblicato BOOLEAN NOT NULL DEFAULT TRUE,
    creato_il DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    aggiornato_il DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id_prodotto),
    KEY idx_prodotto_negozio (fk_negozio),
    CONSTRAINT fk_prodotto_negozio
        FOREIGN KEY (fk_negozio)
        REFERENCES negozio(id_negozio)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT chk_prodotto_prezzo CHECK (prezzo >= 0),
    CONSTRAINT chk_prodotto_quantita CHECK (quantita >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
