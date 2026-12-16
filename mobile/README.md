# Quali.T mobile (US-02)

App Flutter minima per la registrazione del cittadino (US-02): registrazione
con password, conferma email tramite deep link, reinvio del link e
registrazione con Google. Login/JWT e profilo sono fuori perimetro (US-01);
nessuna password o token viene salvata sul dispositivo o scritta nei log.

## Avvio

Prerequisiti: Flutter SDK stabile (target di verifica della sessione US-02:
`flutter test` + web via Edge; Android SDK/emulatore rimandati, decisione D8).

```powershell
cd mobile
flutter pub get
flutter run -d edge --dart-define=API_BASE_URL=http://localhost:3000
```

- `API_BASE_URL`: base URL del backend (default: `http://10.0.2.2:3000` su
  Android, `http://localhost:3000` altrove). Vedi `lib/src/api/api_config.dart`.
- `GOOGLE_WEB_CLIENT_ID`: client ID OAuth web, necessario per Google Sign-In
  su web (manuale; i test usano un servizio finto, nessuna rete).
- Backend: avviare `backend` con `npm start` e applicare
  `database/schema.sql` + `database/seed.sql` (vedi `database/README.md`).

## Deep link di verifica

L'email di sviluppo (tabella `email_outbox`) contiene il link
`qualit://verifica-email?token=…`: su Android l'intent-filter è configurato in
`AndroidManifest.xml`; l'app chiama `POST /utenti/verifica-email` col token
nel body. Su iOS la piattaforma non è scaffoldata in questa sessione.

## Test

```powershell
flutter test          # unit + widget test (nessuna rete, nessun device)
flutter analyze       # deve chiudere senza issue
flutter test integration_test -d edge   # E2E opzionale (tag e2e, backend attivo)
```

Localizzazioni it/en/de in `lib/src/l10n/` (file ARB, generazione con
`flutter gen-l10n`); tema chiaro forzato (nessun tema scuro in US-02).
