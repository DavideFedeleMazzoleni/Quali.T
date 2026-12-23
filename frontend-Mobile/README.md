# Quali.t — app Flutter per il cittadino

Porting in Flutter dell'app mobile (PWA) descritta nel documento **D1-2026-v0** (mockup MU-Fig.1–14), con la grafica del sito Quali.t
(verde/terracotta, Fraunces + Inter). Android e iOS, portrait. Italiano predefinito, inglese e tedesco con cambio immediato.

## Avvio
```bash
cd quali_t
flutter create --platforms=android,ios --org it.quali --project-name quali_t .   # genera android/ e ios/ (lib/ e pubspec restano)
rm -f test/widget_test.dart                                                       # il test di esempio generato non serve
flutter pub get
flutter run
```
Test della logica di dominio: `flutter test` (oppure, senza Flutter, `dart run tool/run_core_checks.dart`).

### Permessi di piattaforma (da aggiungere dopo `flutter create`)
- **Android** `android/app/src/main/AndroidManifest.xml`, dentro `<manifest>`:
  ```xml
  <uses-permission android:name="android.permission.INTERNET"/>
  <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
  <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
  ```
  e, sul tag `<application>`, `android:label="Quali.t"`. `minSdkVersion` 21 o superiore.
- **iOS** `ios/Runner/Info.plist`:
  ```xml
  <key>NSLocationWhenInUseUsageDescription</key>
  <string>Quali.t usa la tua posizione solo per mostrarti i negozi vicini. Non viene salvata né inviata.</string>
  ```
- **Accesso con Google** (`google_sign_in` 6.x): crea un OAuth Client ID Android (package `it.quali.quali_t` + SHA-1) e iOS in Google Cloud Console;
  su iOS aggiungi `GIDClientID` e l'URL scheme invertito in `Info.plist`. Senza configurazione il pulsante mostra "Accesso con Google non riuscito".
- **Icona**: `assets/images/icon.png` (1024×1024) è pronta per `flutter_launcher_icons` o per essere caricata a mano.

## Cosa contiene
| Area | File |
|---|---|
| Regole di dominio (Dart puro, testate) | `lib/core/` — `api.dart` ("server" simulato), `shops_util.dart`, `geo.dart`, `seed.dart` |
| Traduzioni IT/EN/DE e formati | `lib/i18n/` (`messages.dart` è generato dalle stesse chiavi della PWA: `tool/gen_dart.py`) |
| Stato (sessione, lingua, posizione, liste, offline) | `lib/state/app_state.dart` |
| Schermate MU-Fig.1–14 | `lib/screens/` (home, login, registrazione, account, negozi, mappa, dettaglio negozio, catalogo, prodotto, offerte, liste, prenotazioni, recensioni) |
| Widget condivisi | `lib/widgets/` |

## Requisiti D1
- **RF1/RF2** registrazione con conferma e-mail, accesso e-mail/Google; un'e-mail già usata da un negozio è ammessa.
- **RF3–RF6** ricerca negozi (aperti ora, vicini, 4.5★+) con mappa OpenStreetMap; ricerca prodotti con categoria, prezzo, distanza ed esclusione allergeni; nessuna sponsorizzazione (RNF9).
- **RF7/RF8** prenotazione con controllo di disponibilità e orari, codice di ritiro, termine di 30 minuti, scadenza che ripristina le scorte e abbassa la valutazione.
- **RF9–RF11** liste della spesa (sul dispositivo, con snapshot per l'uso offline), percorso a vicini più prossimi, apertura in Mappe.
- **RF12** offerte (vicino a te, in scadenza). **RF13** offline: liste e account in sola lettura, banner dedicato.
- **RF14** recensioni solo dopo un ritiro completato, segnalazioni anonime; sotto 3/5 le prenotazioni sono bloccate.
- **RNF4** prodotto → Prenota → Conferma (orario già proposto). **RNF7** contrasti AA, etichette semantiche, `liveRegion`. **RNF12** il GPS resta solo in memoria.

## Ritiro parziale, negozi itineranti, foto
- In «Nuova prenotazione» si spuntano solo i prodotti da ritirare; la lista della spesa resta intatta.
- Un negozio itinerante ha in più `stops` (giorno della settimana → tappa). Esempio demo: «Banco dei Produttori».
- Le foto dei prodotti sono JPG in `assets/images/products/` (sostituiscono gli SVG di `Demo_Products`).

## Dati demo e backend
`MockApi` (`lib/core/api.dart`) simula il server con le stesse regole di D1 e persiste su SharedPreferences. Per la produzione, sostituisci il corpo dei suoi metodi
con chiamate HTTPS (la forma delle funzioni è già quella). Account demo (password `Quali2026!`): `mario.rossi@email.it` (4.6) e `lucia.bianchi@email.it` (2.4, prenotazioni bloccate).
Il pulsante "Simula ritiro" è solo demo: `flutter run --dart-define=DEMO_MODE=false` lo nasconde. L'hash SHA-256 delle password è solo per la demo; il token Google va verificato dal backend.
