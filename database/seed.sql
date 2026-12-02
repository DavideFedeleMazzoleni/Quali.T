-- Quali.T - Dati di prova per US-06 / RF5 / UC-07
-- Dipende da database/schema.sql.
-- Esecuzione: mysql -u <user> -p < database/seed.sql
-- I dati sono limitati alle entita usate dagli endpoint dei negozi.
-- Password di sviluppo comune: test123

USE qualit;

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

INSERT IGNORE INTO pos (via, cap)
VALUES
    ('Via Giuseppe Verdi 10', '38122'),
    ('Via Andrea Maffei 12', '38122'),
    ('Piazza Dante 5', '38122');

INSERT IGNORE INTO pos_neg (fk_pos, fk_negozio)
SELECT p.id_pos, n.id_negozio
FROM pos p
JOIN negozio n
WHERE (p.via, p.cap) IN (
    ('Via Giuseppe Verdi 10', '38122'),
    ('Via Andrea Maffei 12', '38122'),
    ('Piazza Dante 5', '38122')
)
AND n.email IN (
    'supermercato.trentonord@email.it',
    'rossi.trento@email.it',
    'mercatino.trento@email.it'
)
AND (
    (p.via = 'Via Giuseppe Verdi 10' AND n.email = 'supermercato.trentonord@email.it')
    OR (p.via = 'Via Andrea Maffei 12' AND n.email = 'rossi.trento@email.it')
    OR (p.via = 'Piazza Dante 5' AND n.email = 'mercatino.trento@email.it')
);

INSERT IGNORE INTO orario_gior (g_set, ora_aper, ora_chius, fk_pos)
SELECT 'lun', '08:00:00', '18:00:00', id_pos
FROM pos
WHERE via = 'Via Giuseppe Verdi 10' AND cap = '38122';

INSERT IGNORE INTO orario_gior (g_set, ora_aper, ora_chius, fk_pos)
SELECT 'mar', '08:30:00', '19:00:00', id_pos
FROM pos
WHERE via = 'Via Andrea Maffei 12' AND cap = '38122';

INSERT IGNORE INTO orario_gior (g_set, ora_aper, ora_chius, fk_pos)
SELECT 'ven', '09:00:00', '20:00:00', id_pos
FROM pos
WHERE via = 'Piazza Dante 5' AND cap = '38122';
