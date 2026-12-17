// US-01 / T-11: profilo cittadino MU-Fig.4 (provv. AC-US01-08..10 lato mobile).
// SP01 consultazione, SP02 modifica, SP03 email fissa + rappresentazione 400.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/profilo/profilo_page.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/models/accesso.dart';
import 'package:qualit_mobile/src/models/profilo.dart';
import 'package:qualit_mobile/src/theme/theme.dart';

class FakeApiProfilo extends ApiClient {
  FakeApiProfilo()
    : super(
        baseUrl: 'http://test',
        client: MockClient((_) async => http.Response('{}', 200)),
      );

  int chiamateGet = 0;
  int chiamatePatch = 0;
  Object? erroreGet;
  Object? errorePatch;
  Map<String, Object?>? campiRicevuti;
  String? tokenPatchRicevuto;
  ProfiloCittadino salvato = const ProfiloCittadino(
    idUtente: 7,
    nome: 'Mario',
    cognome: 'Rossi',
    email: 'mario.rossi@email.it',
    telefono: '0461000000',
    indirizzo: 'Via Roma 1, Trento',
    foto: 'foto/profilo.png',
    notificheOfferte: true,
    notificheEmail: true,
    notificheSms: false,
  );

  @override
  Future<ProfiloCittadino> ottieniProfilo(String token) async {
    chiamateGet++;
    if (erroreGet != null) throw erroreGet!;
    return salvato;
  }

  @override
  Future<ProfiloCittadino> aggiornaProfilo(
    String token,
    Map<String, Object?> campi,
  ) async {
    chiamatePatch++;
    tokenPatchRicevuto = token;
    campiRicevuti = campi;
    if (errorePatch != null) throw errorePatch!;
    salvato = ProfiloCittadino(
      idUtente: salvato.idUtente,
      nome: campi['nome'] as String? ?? salvato.nome,
      cognome: campi['cognome'] as String? ?? salvato.cognome,
      email: salvato.email,
      telefono: campi.containsKey('telefono')
          ? campi['telefono'] as String?
          : salvato.telefono,
      indirizzo: campi.containsKey('indirizzo')
          ? campi['indirizzo'] as String?
          : salvato.indirizzo,
      foto: campi.containsKey('foto') ? campi['foto'] as String? : salvato.foto,
      notificheOfferte:
          campi['notifiche_offerte'] as bool? ?? salvato.notificheOfferte,
      notificheEmail:
          campi['notifiche_email'] as bool? ?? salvato.notificheEmail,
      notificheSms: campi['notifiche_sms'] as bool? ?? salvato.notificheSms,
    );
    return salvato;
  }

  @override
  Future<Sessione> cambiaPassword(
    String token,
    String passwordAttuale,
    String nuovaPassword,
  ) async => const Sessione(
    token: 'tok-profilo-2',
    ruolo: 'cittadino',
    email: 'mario.rossi@email.it',
  );
}

class EsitoProfilo {
  final FakeApiProfilo api = FakeApiProfilo();
  Sessione? nuovaSessione;
  bool uscito = false;
}

Future<EsitoProfilo> pompaProfilo(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1000, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final esito = EsitoProfilo();
  await tester.pumpWidget(
    MaterialApp(
      theme: creaTema(),
      locale: const Locale('it'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ProfiloPage(
        apiClient: esito.api,
        token: 'tok-cittadino-1',
        onEsci: () => esito.uscito = true,
        onNuovaSessione: (s) => esito.nuovaSessione = s,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return esito;
}

void main() {
  testWidgets(
    '1. SP01: caricamento mostra i dati correnti, email sola lettura',
    (tester) async {
      final esito = await pompaProfilo(tester);
      expect(esito.api.chiamateGet, 1);
      expect(find.text('Mario'), findsWidgets);
      expect(find.text('mario.rossi@email.it'), findsOneWidget);
      // Email in sola lettura: il campo email e' disabilitato.
      final campoEmail = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'mario.rossi@email.it'),
      );
      expect(campoEmail.enabled, isFalse);
      expect(find.text('Telefono'), findsOneWidget);
      expect(find.text('Indirizzo'), findsOneWidget);
      // Toggle notifiche presenti con i valori caricati.
      expect(find.byType(Switch), findsNWidgets(3));
    },
  );

  testWidgets('2. SP02: salvataggio campi + toggle, telefono vuoto -> null', (
    tester,
  ) async {
    final esito = await pompaProfilo(tester);
    final campi = find.byType(TextFormField);
    // Ordine campi: nome, cognome, email, telefono, indirizzo, foto.
    expect(campi, findsNWidgets(6));
    await tester.enterText(campi.at(0), 'Luigi');
    await tester.enterText(campi.at(3), '');
    // Attiva SMS (terzo toggle).
    await tester.tap(find.byType(Switch).at(2));
    await tester.ensureVisible(find.text('Salva modifiche'));
    await tester.tap(find.text('Salva modifiche'));
    await tester.pumpAndSettle();
    expect(esito.api.chiamatePatch, 1);
    expect(esito.api.tokenPatchRicevuto, 'tok-cittadino-1');
    expect(esito.api.campiRicevuti?['nome'], 'Luigi');
    expect(esito.api.campiRicevuti?.containsKey('telefono'), isTrue);
    expect(esito.api.campiRicevuti?['telefono'], isNull);
    expect(esito.api.campiRicevuti?['notifiche_sms'], isTrue);
    expect(esito.api.campiRicevuti?.containsKey('email'), isFalse);
    expect(find.textContaining('Profilo salvato'), findsOneWidget);
  });

  testWidgets(
    '3. SP03: 400 CAMPO_NON_VALIDO -> banner, dati non salvati lato client',
    (tester) async {
      final esito = await pompaProfilo(tester);
      esito.api.errorePatch = const ApiException('CAMPO_NON_VALIDO', 400);
      final campi = find.byType(TextFormField);
      await tester.enterText(campi.at(3), 'telefono-non-valido!');
      await tester.ensureVisible(find.text('Salva modifiche'));
      await tester.tap(find.text('Salva modifiche'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Valore non valido'), findsOneWidget);
      // Il fake non ha salvato: il profilo resta quello caricato.
      expect(esito.api.salvato.telefono, '0461000000');
    },
  );

  testWidgets(
    '4. SP03: 400 EMAIL_NON_MODIFICABILE rappresentato se dal server',
    (tester) async {
      final esito = await pompaProfilo(tester);
      esito.api.errorePatch = const ApiException('EMAIL_NON_MODIFICABILE', 400);
      await tester.ensureVisible(find.text('Salva modifiche'));
      await tester.tap(find.text('Salva modifiche'));
      await tester.pumpAndSettle();
      expect(find.textContaining('non può essere modificata'), findsOneWidget);
    },
  );

  testWidgets('5. nome vuoto -> errore locale, nessuna PATCH', (tester) async {
    final esito = await pompaProfilo(tester);
    final campi = find.byType(TextFormField);
    await tester.enterText(campi.at(0), '   ');
    await tester.ensureVisible(find.text('Salva modifiche'));
    await tester.tap(find.text('Salva modifiche'));
    await tester.pump();
    expect(find.text('Nome non valido'), findsOneWidget);
    expect(esito.api.chiamatePatch, 0);
  });

  testWidgets('6. cambio password dal profilo -> nuova sessione al chiamante', (
    tester,
  ) async {
    final esito = await pompaProfilo(tester);
    await tester.ensureVisible(find.text('Cambia password'));
    await tester.tap(find.text('Cambia password'));
    await tester.pumpAndSettle();
    final campi = find.byType(TextFormField);
    await tester.enterText(campi.at(0), 'Segreta!Trento42');
    await tester.enterText(campi.at(1), 'Nuova!Trento42');
    await tester.enterText(campi.at(2), 'Nuova!Trento42');
    await tester.tap(find.widgetWithText(FilledButton, 'Cambia password'));
    await tester.pumpAndSettle();
    expect(esito.nuovaSessione?.token, 'tok-profilo-2');
  });

  testWidgets('7. GET 401 -> messaggio sessione scaduta', (tester) async {
    final esito = EsitoProfilo();
    esito.api.erroreGet = const ApiException('NON_AUTENTICATO', 401);
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: creaTema(),
        locale: const Locale('it'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProfiloPage(apiClient: esito.api, token: 'tok-scaduto'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Sessione scaduta'), findsOneWidget);
  });
}
