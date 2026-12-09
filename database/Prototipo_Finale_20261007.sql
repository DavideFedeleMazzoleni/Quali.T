DROP DATABASE IF EXISTS Prototipo;
CREATE DATABASE Prototipo
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE Prototipo;

CREATE TABLE negozio (
    id_negozio INT AUTO_INCREMENT,
    nome VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL,
    pw VARCHAR(255) NOT NULL,
    telefono VARCHAR(20),
    tipo ENUM('temporaneo', 'permanente') NOT NULL,

    PRIMARY KEY (id_negozio),
    UNIQUE KEY uk_negozio_email (email)
) ENGINE=InnoDB;

CREATE TABLE pos (
    id_pos INT AUTO_INCREMENT,
    via VARCHAR(255) NOT NULL,
    cap CHAR(5) NOT NULL,

    PRIMARY KEY (id_pos)
) ENGINE=InnoDB;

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
) ENGINE=InnoDB;

CREATE TABLE orario_gior (
    id_orario INT AUTO_INCREMENT,
    g_set ENUM('lun', 'mar', 'mer', 'gio', 'ven', 'sab', 'dom') NOT NULL,
    ora_aper TIME NOT NULL,
    ora_chius TIME NOT NULL,
    fk_pos INT NOT NULL,

    PRIMARY KEY (id_orario),

    CONSTRAINT fk_orario_pos
        FOREIGN KEY (fk_pos)
        REFERENCES pos(id_pos)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT chk_orario
        CHECK (ora_aper < ora_chius),

    UNIQUE KEY uk_pos_giorno (fk_pos, g_set)
) ENGINE=InnoDB;

CREATE TABLE utente (
    id_utente INT AUTO_INCREMENT,
    email VARCHAR(255) NOT NULL,
    punti INT NOT NULL DEFAULT 0,
    pw VARCHAR(255) NOT NULL,

    PRIMARY KEY (id_utente),
    UNIQUE KEY uk_utente_email (email),

    CONSTRAINT chk_punti
        CHECK (punti >= 0)
) ENGINE=InnoDB;

CREATE TABLE buoni (
    id_buono INT AUTO_INCREMENT,
    importo DECIMAL(8,2) NOT NULL,
    punti_utilizzo INT NOT NULL,
    fk_utente INT NOT NULL,
    fk_negozio INT NOT NULL,

    PRIMARY KEY (id_buono),

    CONSTRAINT fk_buono_utente
        FOREIGN KEY (fk_utente)
        REFERENCES utente(id_utente)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_buono_negozio
        FOREIGN KEY (fk_negozio)
        REFERENCES negozio(id_negozio)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT chk_buono_importo
        CHECK (importo > 0),

    CONSTRAINT chk_buono_punti
        CHECK (punti_utilizzo > 0)
) ENGINE=InnoDB;

CREATE TABLE prodotto (
    id_prodotto INT AUTO_INCREMENT,
    descrizione VARCHAR(255),
    upc VARCHAR(50),
    prezzo DECIMAL(8,2) NOT NULL,
    fk_negozio INT NOT NULL,

    PRIMARY KEY (id_prodotto),

    UNIQUE KEY uk_prodotto_upc (upc),

    CONSTRAINT fk_prodotto_negozio
        FOREIGN KEY (fk_negozio)
        REFERENCES negozio(id_negozio)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT chk_prodotto_prezzo
        CHECK (prezzo >= 0)
) ENGINE=InnoDB;

CREATE TABLE sconto (
    id_sconto INT AUTO_INCREMENT,
    fk_prodotto INT NOT NULL,
    percentuale INT NOT NULL,
    promozione VARCHAR(255),

    PRIMARY KEY (id_sconto),

    CONSTRAINT fk_sconto_prodotto
        FOREIGN KEY (fk_prodotto)
        REFERENCES prodotto(id_prodotto)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT chk_sconto_percentuale
        CHECK (percentuale BETWEEN 1 AND 100)
) ENGINE=InnoDB;

CREATE TABLE tag (
    id_tag INT AUTO_INCREMENT,
    nome VARCHAR(255) NOT NULL,

    PRIMARY KEY (id_tag),
    UNIQUE KEY uk_tag_nome (nome)
) ENGINE=InnoDB;

CREATE TABLE aller (
    id_aller INT AUTO_INCREMENT,
    nome VARCHAR(255) NOT NULL,

    PRIMARY KEY (id_aller),
    UNIQUE KEY uk_aller_nome (nome)
) ENGINE=InnoDB;

CREATE TABLE prodotto_tag (
    fk_prodotto INT NOT NULL,
    fk_tag INT NOT NULL,

    PRIMARY KEY (fk_prodotto, fk_tag),

    CONSTRAINT fk_prodotto_tag_prodotto
        FOREIGN KEY (fk_prodotto)
        REFERENCES prodotto(id_prodotto)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_prodotto_tag_tag
        FOREIGN KEY (fk_tag)
        REFERENCES tag(id_tag)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE prodotto_aller (
    fk_prodotto INT NOT NULL,
    fk_aller INT NOT NULL,

    PRIMARY KEY (fk_prodotto, fk_aller),

    CONSTRAINT fk_prodotto_aller_prodotto
        FOREIGN KEY (fk_prodotto)
        REFERENCES prodotto(id_prodotto)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_prodotto_aller_aller
        FOREIGN KEY (fk_aller)
        REFERENCES aller(id_aller)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE prenotazione (
    id_prenotazione INT AUTO_INCREMENT,
    fk_utente INT NOT NULL,
    fk_prodotto INT NOT NULL,
    quantita_g DECIMAL(7,2) NOT NULL,
    giorno DATE NOT NULL,
    ora_ritiro TIME NOT NULL,

    PRIMARY KEY (id_prenotazione),

    CONSTRAINT fk_prenotazione_prodotto
        FOREIGN KEY (fk_prodotto)
        REFERENCES prodotto(id_prodotto)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_prenotazione_utente
        FOREIGN KEY (fk_utente)
        REFERENCES utente(id_utente)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT chk_prenotazione_quantita
        CHECK (quantita_g > 0)
) ENGINE=InnoDB;

CREATE TABLE lista (
    id_lista INT AUTO_INCREMENT,
    nome VARCHAR(255) NOT NULL,
    fk_utente INT NOT NULL,

    PRIMARY KEY (id_lista),

    CONSTRAINT fk_lista_utente
        FOREIGN KEY (fk_utente)
        REFERENCES utente(id_utente)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE lista_prodotto (
    fk_lista INT NOT NULL,
    fk_prodotto INT NOT NULL,
    quantita DECIMAL(7,2) NOT NULL DEFAULT 1,
    acquistato BOOLEAN NOT NULL DEFAULT FALSE,

    PRIMARY KEY (fk_lista, fk_prodotto),

    CONSTRAINT fk_lista_prodotto_lista
        FOREIGN KEY (fk_lista)
        REFERENCES lista(id_lista)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_lista_prodotto_prodotto
        FOREIGN KEY (fk_prodotto)
        REFERENCES prodotto(id_prodotto)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT chk_lista_quantita
        CHECK (quantita > 0)
) ENGINE=InnoDB;

ALTER TABLE utente
    ADD COLUMN stato_account ENUM('attivo', 'sospeso')
        NOT NULL DEFAULT 'attivo';

ALTER TABLE negozio
    ADD COLUMN stato_account ENUM('attivo', 'sospeso')
        NOT NULL DEFAULT 'attivo';

CREATE TABLE operatore (
    id_operatore TINYINT UNSIGNED NOT NULL DEFAULT 1,
    email VARCHAR(255) NOT NULL,
    pw_hash VARCHAR(255) NOT NULL,

    PRIMARY KEY (id_operatore),
    UNIQUE KEY uk_operatore_email (email),

    CONSTRAINT chk_operatore_singolo
        CHECK (id_operatore = 1)
) ENGINE=InnoDB;

CREATE TABLE recensione (
    id_recensione INT AUTO_INCREMENT,
    fk_prenotazione INT NOT NULL,
    autore ENUM('utente', 'negozio') NOT NULL,
    punteggio DECIMAL(8,2) NOT NULL,
    testo TEXT,
    stato ENUM('pubblicata', 'rimossa') NOT NULL DEFAULT 'pubblicata',
    creata_il TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    rimossa_il TIMESTAMP NULL,

    PRIMARY KEY (id_recensione),
    UNIQUE KEY uk_recensione_prenotazione_autore (fk_prenotazione, autore),

    CONSTRAINT fk_recensione_prenotazione
        FOREIGN KEY (fk_prenotazione)
        REFERENCES prenotazione(id_prenotazione)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,

    CONSTRAINT chk_recensione_rimozione
        CHECK (
            (stato = 'pubblicata' AND rimossa_il IS NULL)
            OR (stato = 'rimossa' AND rimossa_il IS NOT NULL)
        )
) ENGINE=InnoDB;

CREATE TABLE segnalazione (
    id_segnalazione INT AUTO_INCREMENT,
    fk_recensione INT NULL,
    fk_utente_segnalato INT NULL,
    fk_negozio_segnalato INT NULL,
    categoria ENUM(
        'ritardo',
        'sconto_non_applicato',
        'comportamento_inappropriato',
        'frode',
        'altro'
    ) NOT NULL,
    descrizione TEXT,
    stato ENUM('aperta', 'in_verifica', 'risolta')
        NOT NULL DEFAULT 'aperta',
    creata_il TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    aggiornata_il TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    PRIMARY KEY (id_segnalazione),
    KEY idx_segnalazione_stato_creata (stato, creata_il),
    KEY idx_segnalazione_utente (fk_utente_segnalato),
    KEY idx_segnalazione_negozio (fk_negozio_segnalato),

    CONSTRAINT fk_segnalazione_recensione
        FOREIGN KEY (fk_recensione)
        REFERENCES recensione(id_recensione)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,

    CONSTRAINT fk_segnalazione_utente
        FOREIGN KEY (fk_utente_segnalato)
        REFERENCES utente(id_utente)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,

    CONSTRAINT fk_segnalazione_negozio
        FOREIGN KEY (fk_negozio_segnalato)
        REFERENCES negozio(id_negozio)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,

    CONSTRAINT chk_segnalazione_destinatario
        CHECK (
            (fk_recensione IS NOT NULL
                AND fk_utente_segnalato IS NULL
                AND fk_negozio_segnalato IS NULL)
            OR (
                fk_recensione IS NULL
                AND (
                    (fk_utente_segnalato IS NOT NULL
                        AND fk_negozio_segnalato IS NULL)
                    OR (fk_utente_segnalato IS NULL
                        AND fk_negozio_segnalato IS NOT NULL)
                )
            )
        )
) ENGINE=InnoDB;

CREATE TABLE intervento_moderazione (
    id_intervento INT AUTO_INCREMENT,
    fk_segnalazione INT NOT NULL,
    fk_operatore TINYINT UNSIGNED NOT NULL,
    fk_recensione INT NULL,
    tipo ENUM(
        'sollecito',
        'rimozione_recensione',
        'sospensione_account',
        'riattivazione_account'
    ) NOT NULL,
    nota VARCHAR(1000),
    eseguito_il TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (id_intervento),
    KEY idx_intervento_segnalazione (fk_segnalazione, eseguito_il),

    CONSTRAINT fk_intervento_segnalazione
        FOREIGN KEY (fk_segnalazione)
        REFERENCES segnalazione(id_segnalazione)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,

    CONSTRAINT fk_intervento_operatore
        FOREIGN KEY (fk_operatore)
        REFERENCES operatore(id_operatore)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,

    CONSTRAINT fk_intervento_recensione
        FOREIGN KEY (fk_recensione)
        REFERENCES recensione(id_recensione)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,

    CONSTRAINT chk_intervento_recensione
        CHECK (tipo <> 'rimozione_recensione' OR fk_recensione IS NOT NULL)
) ENGINE=InnoDB;

-- =====================================================
-- NEGOZI
-- 10 permanenti + 5 temporanei
-- =====================================================

INSERT INTO negozio
(nome, email, pw, telefono, tipo)
VALUES
('Supermercato Trento Nord',
 'supermercato.trentonord@email.it',
 'pass123',
 '0461111111',
 'permanente'),

('Alimentari Rossi Trento',
 'rossi.trento@email.it',
 'rossi123',
 '0461111112',
 'permanente'),

('Market del Centro Trento',
 'market.centrotrento@email.it',
 'market123',
 '0461111113',
 'permanente'),

('Spesa Facile Trento',
 'spesafacile.trento@email.it',
 'spesa123',
 '0461111114',
 'permanente'),

('Il Buon Mercato Trentino',
 'buonmercato.trentino@email.it',
 'buono123',
 '0461111115',
 'permanente'),

('Casa della Spesa',
 'casaspesa.trento@email.it',
 'casa123',
 '0461111116',
 'permanente'),

('Market Adige',
 'market.adige@email.it',
 'adige123',
 '0461111117',
 'permanente'),

('Super Risparmio Trento',
 'superrisparmio.trento@email.it',
 'risparmio123',
 '0461111118',
 'permanente'),

('Emporio del Trentino',
 'emporio.trentino@email.it',
 'emporio123',
 '0461111119',
 'permanente'),

('Market del Castello',
 'market.castello@email.it',
 'castello123',
 '0461111120',
 'permanente'),

('Mercatino di Trento',
 'mercatino.trento@email.it',
 'temp123',
 '0461111121',
 'temporaneo'),

('Fiera del Gusto Trentino',
 'fiera.gusto@email.it',
 'fiera123',
 '0461111122',
 'temporaneo'),

('Mercato di Primavera',
 'mercato.primavera@email.it',
 'primavera123',
 '0461111123',
 'temporaneo'),

('Street Food Trento',
 'streetfood.trento@email.it',
 'street123',
 '0461111124',
 'temporaneo'),

('Mercatino delle Albere',
 'mercatino.albere@email.it',
 'albere123',
 '0461111125',
 'temporaneo');


-- =====================================================
-- POSIZIONI
-- =====================================================

INSERT INTO pos (via, cap)
VALUES
('Via Giuseppe Verdi 10', '38122'),
('Via Andrea Maffei 12', '38122'),
('Piazza Dante 5', '38122'),
('Via Santa Croce 18', '38122'),
('Via Sanseverino 25', '38122'),
('Via Brennero 120', '38121'),
('Via Innsbruck 25', '38121'),
('Via del Suffragio 15', '38122'),
('Via delle Orne 30', '38122'),
('Via Grazioli 45', '38122'),
('Via Belenzani 20', '38122'),
('Via San Pietro 12', '38122'),
('Via Torre Vanga 8', '38122'),
('Via Rosmini 35', '38122'),
('Via Malfatti 10', '38122');


-- =====================================================
-- ASSOCIAZIONE POSIZIONI - NEGOZI
-- =====================================================

INSERT INTO pos_neg (fk_pos, fk_negozio)
VALUES
(1, 1),
(2, 2),
(3, 3),
(4, 4),
(5, 5),
(6, 6),
(7, 7),
(8, 8),
(9, 9),
(10, 10),

(1, 11),
(2, 12),
(3, 13),
(4, 14),
(5, 15),

(6, 11),
(7, 12),
(8, 13),
(9, 14),
(10, 15),

(11, 11),
(12, 12),
(13, 13),
(14, 14),
(15, 15);


-- =====================================================
-- UTENTI
-- =====================================================

INSERT INTO utente (email, punti, pw)
VALUES
('mario.rossi@email.it', 1250, 'mario123'),
('luca.bianchi@email.it', 850, 'luca123'),
('anna.verdi@email.it', 2100, 'anna123'),
('giulia.neri@email.it', 560, 'giulia123'),
('francesco.ferrari@email.it', 1750, 'francesco123'),
('sofia.russo@email.it', 3200, 'sofia123'),
('matteo.conti@email.it', 430, 'matteo123'),
('chiara.martini@email.it', 980, 'chiara123'),
('alessandro.gallo@email.it', 1500, 'alessandro123'),
('elena.moretti@email.it', 2750, 'elena123');


-- =====================================================
-- PRODOTTI
-- =====================================================

INSERT INTO prodotto
(descrizione, upc, prezzo, fk_negozio)
VALUES
('Pasta Barilla Spaghetti 500g',
 '8076800195057',
 1.29,
 1),

('Latte Intero 1L',
 '8000500310424',
 1.59,
 1),

('Pane Integrale 500g',
 '8001234567890',
 2.49,
 2),

('Olio Extra Vergine di Oliva 1L',
 '8009876543210',
 8.99,
 2),

('Passata di Pomodoro 700g',
 '8001112223334',
 1.49,
 3),

('Biscotti al Cioccolato 350g',
 '8002223334445',
 2.19,
 3),

('Caffe Macinato 250g',
 '8003334445556',
 4.99,
 4),

('Zucchero 1kg',
 '8004445556667',
 1.19,
 4),

('Farina Tipo 00 1kg',
 '8005556667778',
 0.99,
 5),

('Riso Arborio 1kg',
 '8006667778889',
 2.89,
 5),

('Tonno in Scatola 3x80g',
 '8007778889990',
 3.49,
 6),

('Acqua Naturale 1.5L',
 '8008889990001',
 0.45,
 7),

('Succo di Arancia 1L',
 '8009990001112',
 2.29,
 8),

('Yogurt Bianco 4x125g',
 '8010001112223',
 2.39,
 9),

('Mozzarella 125g',
 '8011112223334',
 1.79,
 10),

('Parmigiano Reggiano 200g',
 '8012223334445',
 4.99,
 11),

('Mele Golden 1kg',
 '8013334445556',
 2.49,
 12),

('Banane 1kg',
 '8014445556667',
 1.69,
 13),

('Petto di Pollo 500g',
 '8015556667778',
 5.99,
 14),

('Salmone Affumicato 100g',
 '8016667778889',
 6.49,
 15);


-- =====================================================
-- SCONTI
-- =====================================================

INSERT INTO sconto
(fk_prodotto, percentuale, promozione)
VALUES
(1, 20, 'Sconto pasta della settimana'),
(3, 15, 'Pane in promozione'),
(5, 10, 'Promo passata di pomodoro'),
(7, 25, 'Offerta caffe'),
(9, 15, 'Sconto farina'),
(12, 10, 'Promo acqua'),
(14, 20, 'Sconto yogurt'),
(16, 15, 'Offerta Parmigiano'),
(17, 10, 'Promo mele'),
(19, 20, 'Offerta pollo');


-- =====================================================
-- TAG
-- =====================================================

INSERT INTO tag (nome)
VALUES
('Biologico'),
('Km 0'),
('Vegano'),
('Vegetariano'),
('Locale'),
('Fresco'),
('Surgelato'),
('Dolce'),
('Salato'),
('Pane'),
('Pasta'),
('Frutta'),
('Verdura'),
('Bevande');


-- =====================================================
-- ALLERGENI
-- =====================================================

INSERT INTO aller (nome)
VALUES
('Glutine'),
('Latte'),
('Uova'),
('Frutta a Guscio'),
('Soia'),
('Pesce'),
('Arachidi'),
('Sedano'),
('Senape'),
('Lupini');


-- =====================================================
-- PRODOTTI - TAG
-- =====================================================

INSERT INTO prodotto_tag (fk_prodotto, fk_tag)
VALUES
-- Pasta
(1, 5),
(1, 11),

-- Latte
(2, 6),

-- Pane
(3, 5),
(3, 10),

-- Olio
(4, 5),

-- Passata
(5, 5),

-- Biscotti
(6, 8),

-- Caffe
(7, 5),

-- Zucchero
(8, 5),

-- Farina
(9, 5),

-- Riso
(10, 5),

-- Tonno
(11, 9),

-- Acqua
(12, 14),

-- Succo
(13, 14),

-- Yogurt
(14, 6),

-- Mozzarella
(15, 6),

-- Parmigiano
(16, 5),
(16, 6),

-- Mele
(17, 6),
(17, 12),

-- Banane
(18, 6),
(18, 12),

-- Pollo
(19, 6),

-- Salmone
(20, 6),
(20, 9);


-- =====================================================
-- PRODOTTI - ALLERGENI
-- =====================================================

INSERT INTO prodotto_aller (fk_prodotto, fk_aller)
VALUES
-- Pasta
(1, 1),

-- Pane
(3, 1),

-- Biscotti
(6, 1),
(6, 2),
(6, 3),

-- Caffe
-- Nessun allergene obbligatorio

-- Farina
(9, 1),

-- Riso
-- Il riso NON contiene glutine
-- Nessun allergene inserito

-- Tonno
(11, 6),

-- Yogurt
(14, 2),

-- Mozzarella
(15, 2),

-- Parmigiano
(16, 2),

-- Salmone
(20, 6);


-- =====================================================
-- BUONI
-- =====================================================

INSERT INTO buoni
(importo, punti_utilizzo, fk_utente, fk_negozio)
VALUES
(5.00, 500, 1, 1),
(10.00, 1000, 2, 3),
(5.00, 500, 3, 5),
(20.00, 2000, 4, 7),
(10.00, 1000, 5, 9),
(15.00, 1500, 6, 11),
(5.00, 500, 7, 12),
(10.00, 1000, 8, 13),
(20.00, 2000, 9, 14),
(5.00, 500, 10, 15);


-- =====================================================
-- ORARI
-- Ogni posizione viene popolata per tutti i giorni.
-- Lun-Sab: 08:30 - 19:30
-- Domenica: 09:00 - 13:00
-- =====================================================

INSERT INTO orario_gior
(g_set, ora_aper, ora_chius, fk_pos)
SELECT
    giorni.g_set,
    CASE
        WHEN giorni.g_set = 'dom'
            THEN '09:00:00'
        ELSE '08:30:00'
    END AS ora_aper,
    CASE
        WHEN giorni.g_set = 'dom'
            THEN '13:00:00'
        ELSE '19:30:00'
    END AS ora_chius,
    posizioni.id_pos
FROM
(
    SELECT 'lun' AS g_set
    UNION ALL SELECT 'mar'
    UNION ALL SELECT 'mer'
    UNION ALL SELECT 'gio'
    UNION ALL SELECT 'ven'
    UNION ALL SELECT 'sab'
    UNION ALL SELECT 'dom'
) AS giorni
CROSS JOIN pos AS posizioni;


-- =====================================================
-- PRENOTAZIONI
-- =====================================================

INSERT INTO prenotazione
(fk_utente, fk_prodotto, quantita_g, giorno, ora_ritiro)
VALUES
(1, 1, 2.00, '2026-10-10', '10:00:00'),
(2, 3, 1.00, '2026-10-10', '11:30:00'),
(3, 5, 3.00, '2026-10-11', '10:30:00'),
(4, 7, 1.00, '2026-10-12', '09:30:00'),
(5, 9, 2.00, '2026-10-12', '12:00:00'),
(6, 11, 2.00, '2026-10-13', '15:00:00'),
(7, 14, 4.00, '2026-10-14', '16:30:00'),
(8, 16, 1.00, '2026-10-15', '17:00:00'),
(9, 17, 2.00, '2026-10-16', '18:00:00'),
(10, 19, 1.00, '2026-10-17', '11:00:00');


-- =====================================================
-- LISTE DELLA SPESA
-- =====================================================

INSERT INTO lista
(nome, fk_utente)
VALUES
('Spesa settimanale', 1),
('Colazione', 2),
('Cena del weekend', 3),
('Prodotti freschi', 4),
('Spesa famiglia', 5),
('Lista biologica', 6),
('Spesa veloce', 7),
('Pranzo', 8),
('Prodotti preferiti', 9),
('Spesa domenicale', 10);


-- =====================================================
-- PRODOTTI NELLE LISTE
-- =====================================================

INSERT INTO lista_prodotto
(fk_lista, fk_prodotto, quantita, acquistato)
VALUES

-- Lista 1 - Mario
(1, 1, 2.00, FALSE),
(1, 2, 1.00, FALSE),
(1, 5, 2.00, TRUE),
(1, 12, 6.00, FALSE),

-- Lista 2 - Luca
(2, 2, 2.00, FALSE),
(2, 6, 1.00, FALSE),
(2, 7, 1.00, TRUE),

-- Lista 3 - Anna
(3, 3, 1.00, FALSE),
(3, 15, 2.00, FALSE),
(3, 16, 1.00, FALSE),
(3, 20, 1.00, TRUE),

-- Lista 4 - Giulia
(4, 14, 2.00, FALSE),
(4, 17, 1.00, FALSE),
(4, 18, 1.00, FALSE),

-- Lista 5 - Francesco
(5, 1, 2.00, FALSE),
(5, 4, 1.00, FALSE),
(5, 10, 1.00, FALSE),
(5, 19, 2.00, TRUE),

-- Lista 6 - Sofia
(6, 5, 2.00, FALSE),
(6, 13, 2.00, FALSE),
(6, 17, 2.00, FALSE),

-- Lista 7 - Matteo
(7, 8, 1.00, FALSE),
(7, 9, 1.00, FALSE),
(7, 12, 2.00, TRUE),

-- Lista 8 - Chiara
(8, 6, 1.00, FALSE),
(8, 13, 1.00, FALSE),
(8, 14, 2.00, FALSE),

-- Lista 9 - Alessandro
(9, 7, 1.00, TRUE),
(9, 11, 1.00, FALSE),
(9, 20, 1.00, FALSE),

-- Lista 10 - Elena
(10, 1, 1.00, FALSE),
(10, 3, 1.00, FALSE),
(10, 16, 1.00, FALSE),
(10, 18, 2.00, FALSE);
