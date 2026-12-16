// US-02 / T-20: Google Sign-In dalla schermata di registrazione (AC-US02-05).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/google/google_sign_in_service.dart';
import 'package:qualit_mobile/src/features/registrazione/registrazione_page.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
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

  @override
  Future<RegistrazioneResponse> registraConGoogle(String idToken) async {
    chiamateGoogle++;
    if (errore != null) throw errore!;
    return const RegistrazioneResponse(
      idUtente: 43,
      nome: 'Giulia',
      cognome: 'Bianchi',
      email: 'giulia.bianchi@gmail.com',
      stato: 'attivo',
    );
  }
}

Future<(FakeApiGoogle, FakeGoogleServizio)> pompaGoogle(
  WidgetTester tester,
  EsitoGoogle esito,
) async {
  // Viewport piu' alto del default: il pulsante Google e' in fondo alla form.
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
}

void main() {
  testWidgets('1. annullamento -> nessuna chiamata, nessun messaggio',
      (tester) async {
    final (fakeApi, fakeGoogle) = await pompaGoogle(
      tester,
      const EsitoGoogle(annullato: true),
    );
    await toccaGoogle(tester);
    await tester.pumpAndSettle();
    expect(fakeGoogle.chiamate, 1);
    expect(fakeApi.chiamateGoogle, 0);
    expect(find.textContaining('Impossibile completare'), findsNothing);
    expect(find.text('Registrati'), findsOneWidget);
  });

  testWidgets('2. token presente -> POST google, schermata account attivo',
      (tester) async {
    final (fakeApi, _) = await pompaGoogle(
      tester,
      const EsitoGoogle(idToken: 'id.token.valido'),
    );
    await toccaGoogle(tester);
    await tester.pumpAndSettle();
    expect(fakeApi.chiamateGoogle, 1);
    expect(find.text('Account attivo'), findsOneWidget);
  });

  testWidgets('3. 409 -> messaggio account gia esistente', (tester) async {
    final (fakeApi, _) = await pompaGoogle(
      tester,
      const EsitoGoogle(idToken: 'id.token.valido'),
    );
    fakeApi.errore = const ApiException('ACCOUNT_GIA_ESISTENTE', 409);
    await toccaGoogle(tester);
    await tester.pumpAndSettle();
    expect(find.textContaining('un account con questa email'), findsOneWidget);
  });

  testWidgets('4. 503 -> messaggio servizio non disponibile', (tester) async {
    final (fakeApi, _) = await pompaGoogle(
      tester,
      const EsitoGoogle(idToken: 'id.token.valido'),
    );
    fakeApi.errore =
        const ApiException('SERVIZIO_GOOGLE_NON_DISPONIBILE', 503);
    await toccaGoogle(tester);
    await tester.pumpAndSettle();
    expect(find.textContaining('Servizio Google non disponibile'), findsOneWidget);
  });

  testWidgets('5. id_token null -> messaggio generico, nessuna chiamata',
      (tester) async {
    final (fakeApi, _) = await pompaGoogle(tester, const EsitoGoogle());
    await toccaGoogle(tester);
    await tester.pumpAndSettle();
    expect(fakeApi.chiamateGoogle, 0);
    expect(find.textContaining('Impossibile completare'), findsOneWidget);
  });
}
