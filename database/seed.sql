-- Quali.T – Dati di prova unificati per US-02 (utenti) e US-06 (negozi)
-- Dipende da database/schema.sql (database + tabelle gia' creati).
-- Esecuzione: mysql -u <user> -p < database/seed.sql
-- Idempotente: le email duplicate vengono aggiornate.
-- ATTENZIONE: password di prova solo per sviluppo (utenti in chiaro, negozi con hash scrypt).

USE qualit;

-- US-02: cittadini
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
    ('elena.moretti@email.it', 2750, 'elena123')
ON DUPLICATE KEY UPDATE
    punti = VALUES(punti),
    pw = VALUES(pw);

-- US-06: negozi (password di sviluppo comune: test123)
SET @pw = 'scrypt$wF987AcgAw1hVOYMTOQ2IA$F3-K3hfUOFy_yikweM6I9uiOw2z8vT1I8JTswzT9plU_vmQnPRIDox1lMN9sEKZkRjkkDHt3C5nEgR3bvj_13w';

INSERT INTO negozio (nome, email, pw, telefono, tipo)
VALUES
    ('Supermercato Trento Nord', 'supermercato.trentonord@email.it', @pw, '0461111111', 'permanente'),
    ('Alimentari Rossi Trento', 'rossi.trento@email.it', @pw, '0461111112', 'permanente'),
    ('Mercatino di Trento', 'mercatino.trento@email.it', @pw, '0461111121', 'temporaneo')
ON DUPLICATE KEY UPDATE
    nome = VALUES(nome),
    telefono = VALUES(telefono),
    tipo = VALUES(tipo);

INSERT IGNORE INTO pos (via, civico, comune, cap, latitudine, longitudine)
VALUES
    ('Via Giuseppe Verdi', '10', 'Trento', '38122', 46.0690000, 11.1210000),
    ('Via Andrea Maffei', '12', 'Trento', '38122', 46.0680000, 11.1190000),
    ('Piazza Dante', '5', 'Trento', '38122', 46.0720000, 11.1210000);

INSERT IGNORE INTO pos_neg (fk_pos, fk_negozio)
SELECT p.id_pos, n.id_negozio
FROM pos p
JOIN negozio n
WHERE (p.via, p.civico, p.comune, p.cap) IN (
    ('Via Giuseppe Verdi', '10', 'Trento', '38122'),
    ('Via Andrea Maffei', '12', 'Trento', '38122'),
    ('Piazza Dante', '5', 'Trento', '38122')
)
AND n.email IN (
    'supermercato.trentonord@email.it',
    'rossi.trento@email.it',
    'mercatino.trento@email.it'
)
AND (
    (p.via = 'Via Giuseppe Verdi' AND n.email = 'supermercato.trentonord@email.it')
    OR (p.via = 'Via Andrea Maffei' AND n.email = 'rossi.trento@email.it')
    OR (p.via = 'Piazza Dante' AND n.email = 'mercatino.trento@email.it')
);

INSERT IGNORE INTO orario_gior (g_set, ora_aper, ora_chius, fk_pos)
SELECT 'lun', '08:00:00', '18:00:00', id_pos
FROM pos
WHERE via = 'Via Giuseppe Verdi' AND civico = '10' AND comune = 'Trento' AND cap = '38122';

INSERT IGNORE INTO orario_gior (g_set, ora_aper, ora_chius, fk_pos)
SELECT 'mar', '08:30:00', '19:00:00', id_pos
FROM pos
WHERE via = 'Via Andrea Maffei' AND civico = '12' AND comune = 'Trento' AND cap = '38122';

INSERT IGNORE INTO orario_gior (g_set, ora_aper, ora_chius, fk_pos)
SELECT 'ven', '09:00:00', '20:00:00', id_pos
FROM pos
WHERE via = 'Piazza Dante' AND civico = '5' AND comune = 'Trento' AND cap = '38122';
