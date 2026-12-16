// US-02 / T-21: flusso completo registrazione -> reinvio -> verifica (AC-US02-01/04).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qualit_mobile/src/features/registrazione/registrazione_page.dart';
import 'package:qualit_mobile/src/features/verifica/reinvio_sheet.dart';
import 'package:qualit_mobile/src/features/verifica/verifica_page.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/theme/theme.dart';
import '../test_support/fakes.dart';

Widget appCon(Widget home) => MaterialApp(
      theme: creaTema(),
      locale: const Locale('it'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );

void main() {
  testWidgets('registrazione -> reinvio -> verifica in ordine', (tester) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fake = FakeApiCompleto();
    await tester.pumpWidget(
      appCon(
        RegistrazionePage(
          apiClient: fake,
          onReinvia: (email) {
            final BuildContext ctx = tester.element(find.byType(Scaffold));
            mostraReinvio(ctx, apiClient: fake, emailIniziale: email);
          },
        ),
      ),
    );
    await tester.pump();

    final campi = find.byType(TextFormField);
    await tester.enterText(campi.at(0), 'Mario');
    await tester.enterText(campi.at(1), 'Rossi');
    await tester.enterText(campi.at(2), 'mario.rossi@email.it');
    await tester.enterText(campi.at(3), 'Segreta!Trento42');
    await tester.enterText(campi.at(4), 'Segreta!Trento42');
    await tester.tap(find.text('Registrati'));
    await tester.pumpAndSettle();
    expect(find.text('Controlla la tua email'), findsOneWidget);

    // Reinvio dalla schermata di successo.
    await tester.tap(find.text('Reinvia email'));
    await tester.pumpAndSettle();
    expect(find.text('Reinvia link di verifica'), findsOneWidget);
    await tester.tap(find.text('Invia nuovo link'));
    await tester.pumpAndSettle();
    expect(find.textContaining('riceverai una nuova email'), findsOneWidget);
    expect(fake.ordine, ['registra', 'reinvio']);

    // Arrivo del deep link: VerificaPage consuma il nuovo token.
    await tester.pumpWidget(
      appCon(VerificaPage(apiClient: fake, token: 'token-nuovo')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Email confermata'), findsOneWidget);
    expect(fake.ordine, ['registra', 'reinvio', 'verifica']);
  });
}
