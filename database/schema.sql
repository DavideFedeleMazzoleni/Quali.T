-- Quali.T - Schema estratto per US-06 / RF5 / UC-07
-- Contiene esclusivamente i dati gestiti dall'API dei negozi.
-- Esecuzione: mysql -u <user> -p < database/schema.sql

CREATE DATABASE IF NOT EXISTS qualit
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE qualit;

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
    cap CHAR(5) NOT NULL,

    PRIMARY KEY (id_pos),
    UNIQUE KEY uk_pos_via_cap (via, cap)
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
