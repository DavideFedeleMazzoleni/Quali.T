// US-01 / T-10: login cittadino MU-Fig.3 (AC-US01-01, 03, 04 lato mobile).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/accesso/login_page.dart';
import 'package:qualit_mobile/src/features/google/google_sign_in_service.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/models/accesso.dart';
import 'package:qualit_mobile/src/theme/theme.dart';

class FakeGoogle implements GoogleSignInServizio {
  FakeGoogle(this.esito);
  EsitoGoogle esito;
  int chiamate = 0;
  @override
  Future<EsitoGoogle> ottieniEsito() async {
    chiamate++;
    return esito;
  }
}

class FakeApiLogin extends ApiClient {
  FakeApiLogin()
    : super(
        baseUrl: 'http://test',
        client: MockClient((_) async => http.Response('{}', 200)),
      );

  int chiamateLogin = 0;
  int chiamateGoogleLogin = 0;
  Object? erroreLogin;
  Object? erroreGoogleLogin;
  String? emailRicevuta;
  String? idTokenRicevuto;

  @override
  Future<Sessione> login(String email, String password) async {
    chiamateLogin++;
    emailRicevuta = email;
    if (erroreLogin != null) throw erroreLogin!;
    return const Sessione(
      token: 'tok-cittadino-1',
      ruolo: 'cittadino',
      email: 'mario.rossi@email.it',
    );
  }

  @override
  Future<Sessione> loginConGoogle(String idToken) async {
    chiamateGoogleLogin++;
    idTokenRicevuto = idToken;
    if (erroreGoogleLogin != null) throw erroreGoogleLogin!;
    return const Sessione(
      token: 'tok-google-1',
      ruolo: 'cittadino',
      email: 'mario.rossi@email.it',
    );
  }

  @override
  Future<Sessione> cambiaPassword(
    String token,
    String passwordAttuale,
    String nuovaPassword,
  ) async {
    return const Sessione(
      token: 'tok-cittadino-2',
      ruolo: 'cittadino',
      email: 'mario.rossi@email.it',
    );
  }
}

class EsitoPompa {
  final FakeApiLogin api = FakeApiLogin();
  Sessione? sessione;
  String? emailReinvio;
  bool vaiRegistrazione = false;
}

Future<EsitoPompa> pompaLogin(
  WidgetTester tester, {
  GoogleSignInServizio? google,
}) async {
  tester.view.physicalSize = const Size(1000, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final esito = EsitoPompa();
  await tester.pumpWidget(
    MaterialApp(
      theme: creaTema(),
      locale: const Locale('it'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: LoginPage(
        apiClient: esito.api,
        googleService: google,
        onAccessoRiuscito: (s) => esito.sessione = s,
        onReinviaVerifica: (email) => esito.emailReinvio = email,
        onVaiRegistrazione: () => esito.vaiRegistrazione = true,
      ),
    ),
  );
  await tester.pump();
  return esito;
}

Future<void> compilaLogin(WidgetTester tester) async {
  final campi = find.byType(TextFormField);
  await tester.enterText(campi.at(0), 'Mario.Rossi@Email.IT');
  await tester.enterText(campi.at(1), 'Segreta!Trento42');
}

void main() {
  testWidgets('1. login OK -> callback con sessione cittadino (S01)', (
    tester,
  ) async {
    final esito = await pompaLogin(tester);
    await compilaLogin(tester);
    await tester.tap(find.text('Accedi'));
    await tester.pumpAndSettle();
    expect(esito.api.chiamateLogin, 1);
    expect(esito.sessione?.token, 'tok-cittadino-1');
    expect(esito.sessione?.ruolo, 'cittadino');
  });

  testWidgets(
    '2. campi vuoti -> errori locali, nessuna chiamata (S05 lato client)',
    (tester) async {
      final esito = await pompaLogin(tester);
      await tester.tap(find.text('Accedi'));
      await tester.pump();
      expect(find.text('Campo obbligatorio'), findsNWidgets(2));
      expect(esito.api.chiamateLogin, 0);
    },
  );

  testWidgets('3. 401 CREDENZIALI_NON_VALIDE -> messaggio generico', (
    tester,
  ) async {
    final esito = await pompaLogin(tester);
    esito.api.erroreLogin = const ApiException('CREDENZIALI_NON_VALIDE', 401);
    await compilaLogin(tester);
    await tester.tap(find.text('Accedi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Email o password non valide'), findsOneWidget);
    expect(esito.sessione, isNull);
  });

  testWidgets(
    '4. 403 EMAIL_NON_CONFERMATA -> distinta + azione reinvio (S06b)',
    (tester) async {
      final esito = await pompaLogin(tester);
      esito.api.erroreLogin = const ApiException('EMAIL_NON_CONFERMATA', 403);
      await compilaLogin(tester);
      await tester.tap(find.text('Accedi'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Conferma la tua email'), findsOneWidget);
      await tester.ensureVisible(find.text('Reinvia email'));
      await tester.tap(find.text('Reinvia email'));
      await tester.pump();
      expect(esito.emailReinvio, 'Mario.Rossi@Email.IT');
    },
  );

  testWidgets('5. 403 ACCOUNT_SOSPESO -> messaggio distinto (S06c)', (
    tester,
  ) async {
    final esito = await pompaLogin(tester);
    esito.api.erroreLogin = const ApiException('ACCOUNT_SOSPESO', 403);
    await compilaLogin(tester);
    await tester.tap(find.text('Accedi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('account è sospeso'), findsOneWidget);
  });

  testWidgets('6. Google login OK -> callback sessione (S07)', (tester) async {
    final google = FakeGoogle(const EsitoGoogle(idToken: 'id.token.valido'));
    final esito = await pompaLogin(tester, google: google);
    await tester.ensureVisible(find.text('Accedi con Google'));
    await tester.tap(find.text('Accedi con Google'));
    await tester.pumpAndSettle();
    expect(esito.api.chiamateGoogleLogin, 1);
    expect(esito.api.idTokenRicevuto, 'id.token.valido');
    expect(esito.sessione?.token, 'tok-google-1');
  });

  testWidgets(
    '7. Google login 403 REGISTRAZIONE_NECESSARIA -> CTA registrazione (S09b)',
    (tester) async {
      final google = FakeGoogle(const EsitoGoogle(idToken: 'id.token.valido'));
      final esito = await pompaLogin(tester, google: google);
      esito.api.erroreGoogleLogin = const ApiException(
        'REGISTRAZIONE_NECESSARIA',
        403,
      );
      await tester.ensureVisible(find.text('Accedi con Google'));
      await tester.tap(find.text('Accedi con Google'));
      await tester.pumpAndSettle();
      expect(find.textContaining('nessun account'), findsOneWidget);
      // Due "Registrati" (CTA banner e riga in fondo): si usa il primo.
      await tester.ensureVisible(find.text('Registrati').first);
      await tester.tap(find.text('Registrati').first);
      await tester.pump();
      expect(esito.vaiRegistrazione, isTrue);
    },
  );

  testWidgets('8. annullamento Google -> silenzio, nessuna chiamata', (
    tester,
  ) async {
    final google = FakeGoogle(const EsitoGoogle(annullato: true));
    final esito = await pompaLogin(tester, google: google);
    await tester.ensureVisible(find.text('Accedi con Google'));
    await tester.tap(find.text('Accedi con Google'));
    await tester.pumpAndSettle();
    expect(esito.api.chiamateGoogleLogin, 0);
    expect(esito.sessione, isNull);
  });
}
