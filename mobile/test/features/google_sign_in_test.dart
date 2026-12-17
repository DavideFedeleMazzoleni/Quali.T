// US-02 / T-20 + US-01 / T-11: registrazione Google con password locale
// obbligatoria (AC-US02-05 contratto aggiornato, AC-US01-04 S07c).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/google/google_sign_in_service.dart';
import 'package:qualit_mobile/src/features/registrazione/registrazione_page.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/models/accesso.dart';
import 'package:qualit_mobile/src/models/profilo.dart';
import 'package:qualit_mobile/src/models/registrazione.dart';
import 'package:qualit_mobile/src/theme/theme.dart';

class FakeGoogleServizio implements GoogleSignInServizio {
  FakeGoogleServizio(this.esito);
  EsitoGoogle esito;
  int chiamate = 0;

  @override
  Future<EsitoGoogle> ottieniEsito() async {
    chiamate++;
    return esito;
  }
}

class FakeApiGoogle extends ApiClient {
  FakeApiGoogle()
    : super(
        baseUrl: 'http://test',
        client: MockClient((_) async => http.Response('{}', 200)),
      );

  int chiamateGoogle = 0;
  Object? errore;
  String? passwordRicevuta;
  String? idTokenRicevuto;

  @override
  Future<RegistrazioneResponse> registraConGoogle(
    String idToken,
    String password,
  ) async {
    chiamateGoogle++;
    idTokenRicevuto = idToken;
    passwordRicevuta = password;
    if (errore != null) throw errore!;
    return const RegistrazioneResponse(
      idUtente: 43,
      nome: 'Giulia',
      cognome: 'Bianchi',
      email: 'giulia.bianchi@gmail.com',
      stato: 'attivo',
    );
  }

  // Necessari perche' la pagina/profilo compila con la stessa classe fake.
  @override
  Future<ProfiloCittadino> ottieniProfilo(String token) async =>
      const ProfiloCittadino(
        idUtente: 43,
        nome: 'Giulia',
        cognome: 'Bianchi',
        email: 'giulia.bianchi@gmail.com',
        notificheOfferte: true,
        notificheEmail: true,
        notificheSms: false,
      );

  @override
  Future<Sessione> cambiaPassword(
    String token,
    String passwordAttuale,
    String nuovaPassword,
  ) async => const Sessione(
    token: 'tok-2',
    ruolo: 'cittadino',
    email: 'giulia.bianchi@gmail.com',
  );
}

Future<(FakeApiGoogle, FakeGoogleServizio)> pompaGoogle(
  WidgetTester tester,
  EsitoGoogle esito,
) async {
  tester.view.physicalSize = const Size(1000, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final fakeApi = FakeApiGoogle();
  final fakeGoogle = FakeGoogleServizio(esito);
  await tester.pumpWidget(
    MaterialApp(
      theme: creaTema(),
      locale: const Locale('it'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: RegistrazionePage(apiClient: fakeApi, googleService: fakeGoogle),
    ),
  );
  await tester.pump();
  return (fakeApi, fakeGoogle);
}

Future<void> toccaGoogle(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Registrati con Google'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Registrati con Google'));
  await tester.pumpAndSettle();
}

Future<void> compilaPasswordGoogle(WidgetTester tester) async {
  final campi = find.byType(TextFormField);
  // Nella form Google compaiono solo password locale e conferma.
  await tester.enterText(campi.at(0), 'Segreta!Trento42');
  await tester.enterText(campi.at(1), 'Segreta!Trento42');
  await tester.ensureVisible(find.text('Crea account con Google'));
  await tester.tap(find.text('Crea account con Google'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('1. annullamento -> nessuna chiamata, nessun messaggio', (
    tester,
  ) async {
    final (fakeApi, fakeGoogle) = await pompaGoogle(
      tester,
      const EsitoGoogle(annullato: true),
    );
    await toccaGoogle(tester);
    expect(fakeGoogle.chiamate, 1);
    expect(fakeApi.chiamateGoogle, 0);
    expect(find.textContaining('Impossibile completare'), findsNothing);
    expect(find.text('Registrati'), findsOneWidget);
  });

  testWidgets(
    '2. token + password locale valida -> POST con password, account attivo (S07c)',
    (tester) async {
      final (fakeApi, _) = await pompaGoogle(
        tester,
        const EsitoGoogle(idToken: 'id.token.valido'),
      );
      await toccaGoogle(tester);
      // Dopo il sign-in Google il form chiede la password locale (US-01).
      expect(find.textContaining('password locale'), findsWidgets);
      expect(fakeApi.chiamateGoogle, 0);
      await compilaPasswordGoogle(tester);
      expect(fakeApi.chiamateGoogle, 1);
      expect(fakeApi.idTokenRicevuto, 'id.token.valido');
      expect(fakeApi.passwordRicevuta, 'Segreta!Trento42');
      expect(find.text('Account attivo'), findsOneWidget);
      // Il token Google non deve apparire in UI (S24 lato client).
      expect(find.textContaining('id.token.valido'), findsNothing);
    },
  );

  testWidgets(
    '3. password Google mancante/corta -> errore locale, nessuna POST',
    (tester) async {
      final (fakeApi, _) = await pompaGoogle(
        tester,
        const EsitoGoogle(idToken: 'id.token.valido'),
      );
      await toccaGoogle(tester);
      await tester.ensureVisible(find.text('Crea account con Google'));
      await tester.tap(find.text('Crea account con Google'));
      await tester.pump();
      expect(find.text('Campo obbligatorio'), findsWidgets);
      expect(fakeApi.chiamateGoogle, 0);
    },
  );

  testWidgets('4. 409 -> messaggio account gia esistente', (tester) async {
    final (fakeApi, _) = await pompaGoogle(
      tester,
      const EsitoGoogle(idToken: 'id.token.valido'),
    );
    fakeApi.errore = const ApiException('ACCOUNT_GIA_ESISTENTE', 409);
    await toccaGoogle(tester);
    await compilaPasswordGoogle(tester);
    expect(find.textContaining('un account con questa email'), findsOneWidget);
  });

  testWidgets('5. 503 -> messaggio servizio non disponibile', (tester) async {
    final (fakeApi, _) = await pompaGoogle(
      tester,
      const EsitoGoogle(idToken: 'id.token.valido'),
    );
    fakeApi.errore = const ApiException('SERVIZIO_GOOGLE_NON_DISPONIBILE', 503);
    await toccaGoogle(tester);
    await compilaPasswordGoogle(tester);
    expect(
      find.textContaining('Servizio Google non disponibile'),
      findsOneWidget,
    );
  });

  testWidgets('6. id_token null -> messaggio generico, nessuna chiamata', (
    tester,
  ) async {
    final (fakeApi, _) = await pompaGoogle(tester, const EsitoGoogle());
    await toccaGoogle(tester);
    expect(fakeApi.chiamateGoogle, 0);
    expect(find.textContaining('Impossibile completare'), findsOneWidget);
  });

  testWidgets('7. 400 PASSWORD_COMUNE -> errore sul campo password locale', (
    tester,
  ) async {
    final (fakeApi, _) = await pompaGoogle(
      tester,
      const EsitoGoogle(idToken: 'id.token.valido'),
    );
    fakeApi.errore = const ApiException('PASSWORD_COMUNE', 400);
    await toccaGoogle(tester);
    await compilaPasswordGoogle(tester);
    expect(find.textContaining('troppo comune'), findsOneWidget);
    expect(fakeApi.chiamateGoogle, 1);
  });
}
