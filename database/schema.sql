-- Quali.T — Schema del database (US-02 + US-06, unificato al merge in develop)
-- US-02 / T-04: tabelle `utente`, `token_verifica_email`, `email_outbox`.
-- US-06 / CH-ACC-14: `negozio` completo con `pos` (indirizzo a quattro campi
--   via/civico/comune/cap, coordinate obbligatorie), `pos_neg`, `orario_gior`.
-- Esecuzione manuale (sviluppo): mysql -u <user> -p < database/schema.sql
-- I test applicano questo file sul DB qualit_test gia' selezionato (backend/test/setup.js).
-- Idempotente: le DROP in ordine inverso alle FK precedono le CREATE.

CREATE DATABASE IF NOT EXISTS qualit
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE qualit;

DROP TABLE IF EXISTS email_outbox;
DROP TABLE IF EXISTS token_verifica_email;
DROP TABLE IF EXISTS orario_gior;
DROP TABLE IF EXISTS pos_neg;
DROP TABLE IF EXISTS pos;
DROP TABLE IF EXISTS utente;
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

-- US-02 / spec §5.3: outbox di sviluppo (simulazione invio email).
-- Contiene il token in chiaro nel corpo: mai esporla in produzione ne' via API.
CREATE TABLE email_outbox (
    id_email INT AUTO_INCREMENT,
    tipo ENUM('verifica_email', 'reimpostazione_password') NOT NULL,
    destinatario VARCHAR(255) NOT NULL,
    oggetto VARCHAR(255) NOT NULL,
    corpo TEXT NOT NULL,
    data_creazione DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_invio DATETIME NULL,

    PRIMARY KEY (id_email),
    KEY idx_outbox_destinatario (destinatario)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- US-06 / RF5 / UC-07: profilo completo del negozio (nasce 'attivo' alla
-- registrazione; 'sospeso' e' predisposizione per US-10).
CREATE TABLE negozio (
    id_negozio INT AUTO_INCREMENT,
    nome VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL,
    pw VARCHAR(255) NOT NULL,
    telefono VARCHAR(20) NULL,
    tipo ENUM('temporaneo', 'permanente') NOT NULL,
    stato_account ENUM('attivo', 'sospeso') NOT NULL DEFAULT 'attivo',

    PRIMARY KEY (id_negozio),
    UNIQUE KEY uk_negozio_email (email)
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
    UNIQUE KEY uk_pos_giorno (fk_pos, g_set),

    CONSTRAINT fk_orario_pos
        FOREIGN KEY (fk_pos)
        REFERENCES pos(id_pos)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT chk_orario
        CHECK (ora_aper < ora_chius)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
