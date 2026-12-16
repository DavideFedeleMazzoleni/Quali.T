// US-02 / T-19: verifica email, reinvio e stati della schermata (AC-US02-04).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/verifica/reinvio_sheet.dart';
import 'package:qualit_mobile/src/features/verifica/verifica_page.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/models/esito.dart';
import 'package:qualit_mobile/src/theme/theme.dart';

class FakeApiVerifica extends ApiClient {
  FakeApiVerifica()
      : super(
          baseUrl: 'http://test',
          client: MockClient((_) async => http.Response('{}', 200)),
        );

  int chiamateVerifica = 0;
  int chiamateReinvio = 0;
  Object? erroreVerifica;
  Object? erroreReinvio;

  @override
  Future<EsitoVerifica> verificaEmail(String token) async {
    chiamateVerifica++;
    if (erroreVerifica != null) throw erroreVerifica!;
    return const EsitoVerifica(email: 'mario.rossi@email.it', stato: 'attivo');
  }

  @override
  Future<MessaggioReinvio> reinvioVerifica(String email) async {
    chiamateReinvio++;
    if (erroreReinvio != null) throw erroreReinvio!;
    return const MessaggioReinvio(message: 'generico');
  }
}

Widget appCon(Widget home) => MaterialApp(
      theme: creaTema(),
      locale: const Locale('it'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: home),
    );

void main() {
  testWidgets('1. token valido -> schermata di successo', (tester) async {
    final fake = FakeApiVerifica();
    await tester.pumpWidget(appCon(VerificaPage(apiClient: fake, token: 'tok')));
    await tester.pumpAndSettle();
    expect(fake.chiamateVerifica, 1);
    expect(find.text('Email confermata'), findsOneWidget);
  });

  testWidgets('2. 410 -> link non valido + azione reinvio', (tester) async {
    final fake = FakeApiVerifica()
      ..erroreVerifica = const ApiException('LINK_NON_VALIDO', 410);
    await tester.pumpWidget(appCon(VerificaPage(apiClient: fake, token: 'tok')));
    await tester.pumpAndSettle();
    expect(find.text('Link non valido o scaduto'), findsOneWidget);
    expect(find.text('Richiedi un nuovo link'), findsOneWidget);
  });

  testWidgets('3. errore di rete -> Riprova, poi successo', (tester) async {
    final fake = FakeApiVerifica()
      ..erroreVerifica = const ApiException('ERRORE_RETE', 0);
    await tester.pumpWidget(appCon(VerificaPage(apiClient: fake, token: 'tok')));
    await tester.pumpAndSettle();
    expect(find.textContaining('connessione'), findsOneWidget);
    expect(find.text('Riprova'), findsOneWidget);

    fake.erroreVerifica = null;
    await tester.tap(find.text('Riprova'));
    await tester.pumpAndSettle();
    expect(find.text('Email confermata'), findsOneWidget);
    expect(fake.chiamateVerifica, 2);
  });

  testWidgets('4. reinvio -> messaggio generico localizzato', (tester) async {
    final fake = FakeApiVerifica();
    await tester.pumpWidget(appCon(ReinvioSheet(apiClient: fake)));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField), 'mario.rossi@email.it');
    await tester.tap(find.text('Invia nuovo link'));
    await tester.pumpAndSettle();
    expect(fake.chiamateReinvio, 1);
    expect(
      find.textContaining('riceverai una nuova email'),
      findsOneWidget,
    );
  });

  testWidgets('5. 429 -> countdown visibile e pulsante disabilitato',
      (tester) async {
    final fake = FakeApiVerifica()
      ..erroreReinvio = const ApiException('TROPPE_RICHIESTE', 429);
    await tester.pumpWidget(appCon(ReinvioSheet(apiClient: fake)));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField), 'mario.rossi@email.it');
    await tester.tap(find.text('Invia nuovo link'));
    await tester.pump();
    expect(find.textContaining('Attendi ancora 60 secondi'), findsOneWidget);
    final bottone = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Invia nuovo link'),
    );
    expect(bottone.onPressed, isNull);
    // Smonta per cancellare il timer del countdown.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('6. token assente -> link non valido senza chiamata API',
      (tester) async {
    final fake = FakeApiVerifica();
    await tester.pumpWidget(appCon(VerificaPage(apiClient: fake)));
    await tester.pumpAndSettle();
    expect(fake.chiamateVerifica, 0);
    expect(find.text('Link non valido o scaduto'), findsOneWidget);
  });
}
