-- Applicare una sola volta dopo 2026-12-10-public-pilot.sql e dopo un backup.
-- Il database deve essere selezionato dal client prima di eseguire questo file.

ALTER TABLE negozio
    ADD COLUMN descrizione TEXT NULL;

ALTER TABLE orario_gior
    DROP INDEX uk_pos_giorno,
    ADD KEY idx_orario_pos_giorno (fk_pos, g_set);

ALTER TABLE email_outbox
    ADD COLUMN tipo ENUM('negozio', 'utente', 'legacy') NOT NULL DEFAULT 'legacy' AFTER id_email,
    ADD COLUMN fk_negozio INT NULL AFTER tipo,
    ADD COLUMN fk_utente INT NULL AFTER fk_negozio,
    ADD KEY idx_email_outbox_negozio (fk_negozio),
    ADD KEY idx_email_outbox_utente (fk_utente),
    ADD CONSTRAINT fk_email_outbox_negozio
        FOREIGN KEY (fk_negozio)
        REFERENCES negozio(id_negozio)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_email_outbox_utente
        FOREIGN KEY (fk_utente)
        REFERENCES utente(id_utente)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT chk_email_outbox_proprietario CHECK (
        (tipo = 'negozio' AND fk_negozio IS NOT NULL AND fk_utente IS NULL) OR
        (tipo = 'utente' AND fk_utente IS NOT NULL AND fk_negozio IS NULL) OR
        (tipo = 'legacy' AND fk_negozio IS NULL AND fk_utente IS NULL)
    );
