-- Apply once to an existing Quali.T database after taking a backup.
-- Existing shop addresses are preserved; their missing address details and
-- coordinates can be completed by the shop through PUT /negozi/me.

ALTER TABLE negozio
    MODIFY COLUMN stato_account
        ENUM('in_attesa', 'attivo', 'sospeso') NOT NULL DEFAULT 'in_attesa';

ALTER TABLE pos
    ADD COLUMN civico VARCHAR(20) NULL,
    ADD COLUMN comune VARCHAR(255) NULL,
    ADD COLUMN latitudine DECIMAL(10, 7) NULL,
    ADD COLUMN longitudine DECIMAL(10, 7) NULL,
    DROP INDEX uk_pos_via_cap,
    ADD UNIQUE KEY uk_pos_indirizzo (via, civico);

CREATE TABLE IF NOT EXISTS token_verifica_negozio (
    id_token BIGINT AUTO_INCREMENT,
    fk_negozio INT NOT NULL,
    token_hash CHAR(64) NOT NULL,
    creato_il DATETIME NOT NULL,
    scade_il DATETIME NOT NULL,
    utilizzato_il DATETIME NULL,
    PRIMARY KEY (id_token),
    UNIQUE KEY uk_token_verifica_negozio_hash (token_hash),
    KEY idx_token_verifica_negozio_fk (fk_negozio),
    CONSTRAINT fk_token_verifica_negozio
        FOREIGN KEY (fk_negozio)
        REFERENCES negozio(id_negozio)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS email_outbox (
    id_email BIGINT AUTO_INCREMENT,
    destinatario VARCHAR(255) NOT NULL,
    oggetto VARCHAR(255) NOT NULL,
    corpo TEXT NOT NULL,
    creato_il DATETIME NOT NULL,
    PRIMARY KEY (id_email),
    KEY idx_email_outbox_creato_il (creato_il)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS prodotto (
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
) ENGINE=InnoDB;
