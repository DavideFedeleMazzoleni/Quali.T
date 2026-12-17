-- US-01 / spec §5: colonne token_version/profilo, operatore singleton,
-- token_reset_password, email_outbox.fk_operatore.
-- Applicare una sola volta su DB esistenti, dopo un backup; il database
-- deve essere selezionato dal client prima di eseguire questo file.
-- Solo NULL/default su tabelle popolate (nessuna riscrittura dati).

ALTER TABLE utente
    ADD COLUMN token_version INT NOT NULL DEFAULT 0,
    ADD COLUMN telefono VARCHAR(20) NULL,
    ADD COLUMN indirizzo VARCHAR(255) NULL,
    ADD COLUMN foto VARCHAR(255) NULL,
    ADD COLUMN notifiche_offerte BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN notifiche_email BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN notifiche_sms BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE negozio
    ADD COLUMN token_version INT NOT NULL DEFAULT 0;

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

ALTER TABLE email_outbox
    ADD COLUMN fk_operatore INT NULL AFTER fk_utente,
    ADD KEY idx_email_outbox_operatore (fk_operatore),
    ADD CONSTRAINT fk_email_outbox_operatore
        FOREIGN KEY (fk_operatore)
        REFERENCES operatore(id_operatore)
        ON DELETE CASCADE
        ON UPDATE CASCADE;
