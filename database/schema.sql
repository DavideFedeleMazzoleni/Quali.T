-- Quali.T – Schema unificato di US-02 (cittadini) e US-06 (negozi)
-- Unione di database/schema.sql di feature/us-02 e feture/us-06.
-- Esecuzione: mysql -u <user> -p < database/schema.sql
-- Richiede le variabili d'ambiente DB_* (vedi backend/.env.example).

CREATE DATABASE IF NOT EXISTS qualit
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE qualit;

-- US-02 / RF4: account cittadino (tabella `utente`).
CREATE TABLE IF NOT EXISTS utente (
    id_utente INT AUTO_INCREMENT,
    email VARCHAR(255) NOT NULL,
    punti INT NOT NULL DEFAULT 0,
    pw VARCHAR(255) NOT NULL,

    PRIMARY KEY (id_utente),
    UNIQUE KEY uk_utente_email (email),

    CONSTRAINT chk_punti
        CHECK (punti >= 0)
) ENGINE=InnoDB;

-- US-06 / RF5 / UC-07: negozi e posizionamenti.
CREATE TABLE IF NOT EXISTS negozio (
    id_negozio INT AUTO_INCREMENT,
    nome VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL,
    pw VARCHAR(255) NOT NULL,
    telefono VARCHAR(20),
    tipo ENUM('temporaneo', 'permanente') NOT NULL,
    stato_account ENUM('attivo', 'sospeso') NOT NULL DEFAULT 'attivo',

    PRIMARY KEY (id_negozio),
    UNIQUE KEY uk_negozio_email (email)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS pos (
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
    -- AC-US06-02 (CH-ACC-14): univocità dell'indirizzo su via+civico+comune+CAP.
    UNIQUE KEY uk_pos_indirizzo (via, civico, comune, cap)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS pos_neg (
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
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS orario_gior (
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
) ENGINE=InnoDB;
