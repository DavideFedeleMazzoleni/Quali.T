-- Quali.T — Dati di prova (US-02 / T-05 + integrazione US-06 al merge).
-- Dipende da database/schema.sql.
-- Esecuzione: mysql -u <user> -p < database/seed.sql
-- Password di prova in chiaro (SOLO sviluppo, commento voluto dal plan T-05):
--   utenti cittadini: Password123!   negozio di prova US-02: Password456!
--   operatore demo (US-01): Operatore123! (segnaposto non reale:
--   operatore@qualit.local, in produzione provisionare a mano, spec 5.2)
--   negozi dimostrativi US-06: test123 (hash D2 generato con
--   backend/scripts/genera-hash.mjs, modulo backend/src/lib/password.js).
-- Gli hash US-02 sono scrypt$16384$8$1$... generati con
-- backend/scripts/genera-hash.mjs (modulo backend/src/lib/password.js).

USE qualit;

INSERT INTO utente (nome, cognome, email, pw, google_sub, stato, data_verifica_email, telefono, indirizzo)
VALUES
    ('Mario', 'Rossi', 'mario.rossi@email.it',
     'scrypt$16384$8$1$iWTMFBD5NIutbkJuJAJsQA==$ztwIC0DX/5rK88NYwE0eQGEZ6Yvdm01ZP+s1fjL3ZEDkp9VQ4RdHqcvCYci36sAcmFIwCSIOR0Z6HKaXJwsotw==',
     NULL, 'attivo', '2026-01-01 10:00:00', '0461123456', 'Via Roma 10, Trento'),
    ('Giulia', 'Bianchi', 'giulia.bianchi@email.it',
     'scrypt$16384$8$1$iWTMFBD5NIutbkJuJAJsQA==$ztwIC0DX/5rK88NYwE0eQGEZ6Yvdm01ZP+s1fjL3ZEDkp9VQ4RdHqcvCYci36sAcmFIwCSIOR0Z6HKaXJwsotw==',
     NULL, 'in_attesa', NULL, NULL, NULL),
    ('Luca', 'Verdi', 'luca.verdi@gmail.com',
     'scrypt$16384$8$1$iWTMFBD5NIutbkJuJAJsQA==$ztwIC0DX/5rK88NYwE0eQGEZ6Yvdm01ZP+s1fjL3ZEDkp9VQ4RdHqcvCYci36sAcmFIwCSIOR0Z6HKaXJwsotw==', 'seed-google-luca', 'attivo', '2026-01-01 10:00:00', NULL, NULL)
ON DUPLICATE KEY UPDATE
    nome = VALUES(nome),
    cognome = VALUES(cognome),
    pw = VALUES(pw),
    google_sub = VALUES(google_sub),
    stato = VALUES(stato),
    data_verifica_email = VALUES(data_verifica_email);

-- Stessa email del cittadino Mario Rossi ma credenziale indipendente (AC-US02-03).
INSERT INTO negozio (nome, email, pw, telefono, tipo)
VALUES
    ('Negozio di prova', 'mario.rossi@email.it',
     'scrypt$16384$8$1$PA8CLMoTlVZeXL9Abg9UGw==$WXL1ZRasY+kuD6QWF54Dsl8vm1+pOgQphmsOs/D9dia9HFb1azcEppjRtQRqKjxcOBs/fQpuxR/Ie3uwm71G6w==',
     NULL, 'permanente')
ON DUPLICATE KEY UPDATE
    nome = VALUES(nome),
    pw = VALUES(pw),
    telefono = VALUES(telefono),
    tipo = VALUES(tipo);

-- US-06: negozi dimostrativi con posizioni geocodificate e orari.
-- Hash inlinato (niente variabile di sessione @pw: il seed viene applicato
-- statement per statement dal pool dei test, su connessioni diverse).
INSERT INTO negozio (nome, email, pw, telefono, tipo)
VALUES
    ('Supermercato Trento Nord', 'supermercato.trentonord@email.it', 'scrypt$16384$8$1$VY2eL12aXizLtM0aM5Xbww==$lwh8D2dVTXuVSULm0nNUOsO2KkcjCw8G16WRZYWkLeOoLINxUELYdnfA6b6YZEOawYfJVzNj9h7EryzB6OmgEA==', '0461111111', 'permanente'),
    ('Alimentari Rossi Trento', 'rossi.trento@email.it', 'scrypt$16384$8$1$VY2eL12aXizLtM0aM5Xbww==$lwh8D2dVTXuVSULm0nNUOsO2KkcjCw8G16WRZYWkLeOoLINxUELYdnfA6b6YZEOawYfJVzNj9h7EryzB6OmgEA==', '0461111112', 'permanente'),
    ('Mercatino di Trento', 'mercatino.trento@email.it', 'scrypt$16384$8$1$VY2eL12aXizLtM0aM5Xbww==$lwh8D2dVTXuVSULm0nNUOsO2KkcjCw8G16WRZYWkLeOoLINxUELYdnfA6b6YZEOawYfJVzNj9h7EryzB6OmgEA==', '0461111121', 'temporaneo')
ON DUPLICATE KEY UPDATE
    nome = VALUES(nome),
    pw = VALUES(pw),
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

-- US-01 / spec §5.2: operatore singleton demo (segnaposto non reale).
INSERT INTO operatore (id_operatore, email, pw)
VALUES (1, 'operatore@qualit.local',
        'scrypt$16384$8$1$VUAwneleRNQUtMzve+HuIA==$ztHwmSMVleUaU7UYJskeyPz98vgnwW4+8V7ZBEmjgzd6hhz8CxbkY1i2iTASKu9T3eZgfeKN9OO9jAq84X/w7w==')
ON DUPLICATE KEY UPDATE email = VALUES(email), pw = VALUES(pw);
