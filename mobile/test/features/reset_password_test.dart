// US-01 / T-10: reset password cittadino e cambio password (AC-US01-06, 07).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/accesso/cambio_password_page.dart';
import 'package:qualit_mobile/src/features/accesso/reset_password_page.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/models/accesso.dart';
import 'package:qualit_mobile/src/theme/theme.dart';

class FakeApiReset extends ApiClient {
  FakeApiReset()
    : super(
        baseUrl: 'http://test',
        client: MockClient((_) async => http.Response('{}', 200)),
      );

  int chiamateRichiesta = 0;
  int chiamateConferma = 0;
  int chiamateCambio = 0;
  Object? erroreRichiesta;
  Object? erroreConferma;
  Object? erroreCambio;
  String? emailRicevuta;
  String? tokenConfermaRicevuto;
  String? tokenCambioRicevuto;

  @override
  Future<String> richiediResetPassword(String email) async {
    chiamateRichiesta++;
    emailRicevuta = email;
    if (erroreRichiesta != null) throw erroreRichiesta!;
    return "Se l'indirizzo è registrato, riceverai un'email per reimpostare la password.";
  }

  @override
  Future<String> confermaResetPassword(
    String token,
    String nuovaPassword,
  ) async {
    chiamateConferma++;
    tokenConfermaRicevuto = token;
    if (erroreConferma != null) throw erroreConferma!;
    return 'Password aggiornata, accedi con la nuova password.';
  }

  @override
  Future<Sessione> cambiaPassword(
    String token,
    String passwordAttuale,
    String nuovaPassword,
  ) async {
    chiamateCambio++;
    tokenCambioRicevuto = token;
    if (erroreCambio != null) throw erroreCambio!;
    return const Sessione(
      token: 'tok-nuovo-2',
      ruolo: 'cittadino',
      email: 'mario.rossi@email.it',
    );
  }
}

Widget appCon(Widget home) => MaterialApp(
  theme: creaTema(),
  locale: const Locale('it'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void main() {
  setUp(() {
    // Viewport alto per i form lunghi nei widget test.
  });

  void viewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets(
    '1. richiesta reset 202 -> messaggio uniforme (S17 lato client)',
    (tester) async {
      viewport(tester);
      final api = FakeApiReset();
      await tester.pumpWidget(appCon(RichiestaResetPage(apiClient: api)));
      await tester.pump();
      await tester.enterText(find.byType(TextFormField).at(0), 'mario@x.it');
      await tester.tap(find.text('Invia email per reimpostare la password'));
      await tester.pumpAndSettle();
      expect(api.chiamateRichiesta, 1);
      expect(api.emailRicevuta, 'mario@x.it');
      expect(find.textContaining('riceverai una nuova email'), findsNothing);
      expect(find.textContaining('riceverai'), findsOneWidget);
    },
  );

  testWidgets(
    '2. conferma da deep link OK -> torna al login, token mai in UI (S18/S24)',
    (tester) async {
      viewport(tester);
      final api = FakeApiReset();
      var tornatoAlLogin = false;
      await tester.pumpWidget(
        appCon(
          ReimpostaPasswordPage(
            apiClient: api,
            token: 'token-reset-segreto',
            onSuccesso: () => tornatoAlLogin = true,
          ),
        ),
      );
      await tester.pump();
      // S24: il token in chiaro non deve apparire in nessun Text.
      expect(find.textContaining('token-reset-segreto'), findsNothing);
      final campi = find.byType(TextFormField);
      await tester.enterText(campi.at(0), 'Nuova!Trento42');
      await tester.enterText(campi.at(1), 'Nuova!Trento42');
      await tester.tap(find.text('Reimposta password'));
      await tester.pumpAndSettle();
      expect(api.chiamateConferma, 1);
      expect(api.tokenConfermaRicevuto, 'token-reset-segreto');
      // F-15: il ritorno al login e' un'azione esplicita dopo il successo.
      await tester.tap(find.text('Torna al login'));
      await tester.pumpAndSettle();
      expect(tornatoAlLogin, isTrue);
    },
  );

  testWidgets(
    '3. conferma 410 LINK_NON_VALIDO -> messaggio distinto (S19 lato client)',
    (tester) async {
      viewport(tester);
      final api = FakeApiReset()
        ..erroreConferma = const ApiException('LINK_NON_VALIDO', 410);
      await tester.pumpWidget(
        appCon(
          ReimpostaPasswordPage(
            apiClient: api,
            token: 'token-reset',
            onSuccesso: () {},
          ),
        ),
      );
      await tester.pump();
      final campi = find.byType(TextFormField);
      await tester.enterText(campi.at(0), 'Nuova!Trento42');
      await tester.enterText(campi.at(1), 'Nuova!Trento42');
      await tester.tap(find.text('Reimposta password'));
      await tester.pumpAndSettle();
      expect(find.textContaining('non funziona più'), findsOneWidget);
    },
  );

  testWidgets(
    '4. conferma senza token valido in pagina -> nessun campo segreto esposto',
    (tester) async {
      viewport(tester);
      final api = FakeApiReset();
      await tester.pumpWidget(
        appCon(
          ReimpostaPasswordPage(
            apiClient: api,
            token: 'altro-token-segreto',
            onSuccesso: () {},
          ),
        ),
      );
      await tester.pump();
      final testi = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .join(' ');
      expect(testi, isNot(contains('altro-token-segreto')));
    },
  );

  testWidgets(
    '5. cambio password OK -> token sostituito con la nuova sessione (S13)',
    (tester) async {
      viewport(tester);
      final api = FakeApiReset();
      Sessione? nuova;
      await tester.pumpWidget(
        appCon(
          CambioPasswordPage(
            apiClient: api,
            token: 'tok-vecchio-1',
            onNuovaSessione: (s) => nuova = s,
          ),
        ),
      );
      await tester.pump();
      final campi = find.byType(TextFormField);
      expect(campi, findsNWidgets(3));
      await tester.enterText(campi.at(0), 'Segreta!Trento42');
      await tester.enterText(campi.at(1), 'Nuova!Trento42');
      await tester.enterText(campi.at(2), 'Nuova!Trento42');
      await tester.tap(find.widgetWithText(FilledButton, 'Cambia password'));
      await tester.pumpAndSettle();
      expect(api.chiamateCambio, 1);
      expect(api.tokenCambioRicevuto, 'tok-vecchio-1');
      expect(nuova?.token, 'tok-nuovo-2');
    },
  );

  testWidgets(
    '6. cambio con attuale errata 401 -> generico, token invariato (S14)',
    (tester) async {
      viewport(tester);
      final api = FakeApiReset()
        ..erroreCambio = const ApiException('CREDENZIALI_NON_VALIDE', 401);
      Sessione? nuova;
      await tester.pumpWidget(
        appCon(
          CambioPasswordPage(
            apiClient: api,
            token: 'tok-vecchio-1',
            onNuovaSessione: (s) => nuova = s,
          ),
        ),
      );
      await tester.pump();
      final campi = find.byType(TextFormField);
      await tester.enterText(campi.at(0), 'sbagliata');
      await tester.enterText(campi.at(1), 'Nuova!Trento42');
      await tester.enterText(campi.at(2), 'Nuova!Trento42');
      await tester.tap(find.widgetWithText(FilledButton, 'Cambia password'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Email o password non valide'),
        findsOneWidget,
      );
      expect(nuova, isNull);
    },
  );

  testWidgets(
    '7. F-15: dopo conferma riuscita pulsante esplicito Torna al login',
    (tester) async {
      viewport(tester);
      final api = FakeApiReset();
      var ritorniAlLogin = 0;
      await tester.pumpWidget(
        appCon(
          ReimpostaPasswordPage(
            apiClient: api,
            token: 'token-reset-segreto',
            onSuccesso: () => ritorniAlLogin++,
          ),
        ),
      );
      await tester.pump();
      // Prima del successo nessuna azione di ritorno al login.
      expect(find.text('Torna al login'), findsNothing);
      final campi = find.byType(TextFormField);
      await tester.enterText(campi.at(0), 'Nuova!Trento42');
      await tester.enterText(campi.at(1), 'Nuova!Trento42');
      await tester.tap(find.text('Reimposta password'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Password aggiornata'), findsOneWidget);
      expect(find.text('Torna al login'), findsOneWidget);
      // Nessuna navigazione implicita: serve il tap esplicito (S18).
      expect(ritorniAlLogin, 0);
      await tester.tap(find.text('Torna al login'));
      await tester.pumpAndSettle();
      expect(ritorniAlLogin, 1);
    },
  );

  testWidgets('8. F-15: senza onSuccesso il pulsante fa pop verso il login', (
    tester,
  ) async {
    viewport(tester);
    final api = FakeApiReset();
    await tester.pumpWidget(
      appCon(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ReimpostaPasswordPage(
                      apiClient: api,
                      token: 'token-reset-segreto',
                    ),
                  ),
                ),
                child: const Text('Apri reimposta'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Apri reimposta'));
    await tester.pumpAndSettle();
    final campi = find.byType(TextFormField);
    await tester.enterText(campi.at(0), 'Nuova!Trento42');
    await tester.enterText(campi.at(1), 'Nuova!Trento42');
    await tester.tap(find.text('Reimposta password'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Torna al login'));
    await tester.pumpAndSettle();
    expect(find.text('Apri reimposta'), findsOneWidget);
  });
}
