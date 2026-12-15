-- Quali.T — Dati di prova (US-02 / T-05). Dipende da database/schema.sql.
-- Esecuzione: mysql -u <user> -p < database/seed.sql
-- Password di prova in chiaro (SOLO sviluppo, commento voluto dal plan T-05):
--   utenti cittadini: Password123!   negozio: Password456!
-- Gli hash sono scrypt$16384$8$1$... generati con backend/scripts/genera-hash.mjs
-- (modulo backend/src/lib/password.js): nessuna password in chiaro nelle righe.

USE qualit;

INSERT INTO utente (nome, cognome, email, pw, google_sub, stato, data_verifica_email)
VALUES
    ('Mario', 'Rossi', 'mario.rossi@email.it',
     'scrypt$16384$8$1$iWTMFBD5NIutbkJuJAJsQA==$ztwIC0DX/5rK88NYwE0eQGEZ6Yvdm01ZP+s1fjL3ZEDkp9VQ4RdHqcvCYci36sAcmFIwCSIOR0Z6HKaXJwsotw==',
     NULL, 'attivo', '2026-01-01 10:00:00'),
    ('Giulia', 'Bianchi', 'giulia.bianchi@email.it',
     'scrypt$16384$8$1$iWTMFBD5NIutbkJuJAJsQA==$ztwIC0DX/5rK88NYwE0eQGEZ6Yvdm01ZP+s1fjL3ZEDkp9VQ4RdHqcvCYci36sAcmFIwCSIOR0Z6HKaXJwsotw==',
     NULL, 'in_attesa', NULL),
    ('Luca', 'Verdi', 'luca.verdi@gmail.com',
     NULL, 'seed-google-luca', 'attivo', '2026-01-01 10:00:00')
ON DUPLICATE KEY UPDATE
    nome = VALUES(nome),
    cognome = VALUES(cognome),
    pw = VALUES(pw),
    google_sub = VALUES(google_sub),
    stato = VALUES(stato),
    data_verifica_email = VALUES(data_verifica_email);

-- Stessa email del cittadino Mario Rossi ma credenziale indipendente (AC-US02-03).
INSERT INTO negozio (nome, email, pw)
VALUES
    ('Negozio di prova', 'mario.rossi@email.it',
     'scrypt$16384$8$1$PA8CLMoTlVZeXL9Abg9UGw==$WXL1ZRasY+kuD6QWF54Dsl8vm1+pOgQphmsOs/D9dia9HFb1azcEppjRtQRqKjxcOBs/fQpuxR/Ie3uwm71G6w==')
ON DUPLICATE KEY UPDATE
    nome = VALUES(nome),
    pw = VALUES(pw);
