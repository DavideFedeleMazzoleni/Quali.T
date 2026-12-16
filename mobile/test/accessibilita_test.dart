// US-02 / T-21: accessibilita' WCAG della schermata di registrazione (RNF7).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qualit_mobile/src/features/google/google_sign_in_service.dart';
import 'package:qualit_mobile/src/features/registrazione/registrazione_page.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/theme/theme.dart';
import 'test_support/fakes.dart';

void main() {
  Future<void> pompa(WidgetTester tester) async {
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
        home: RegistrazionePage(
          apiClient: FakeApiCompleto(),
          googleService: FakeGoogleServizio(const EsitoGoogle()),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('target di tocco >= 48dp', (tester) async {
    await pompa(tester);
    expect(tester, meetsGuideline(androidTapTargetGuideline));
  });

  testWidgets('etichette su tutti i target interattivi', (tester) async {
    await pompa(tester);
    expect(tester, meetsGuideline(labeledTapTargetGuideline));
  });

  testWidgets('contrasto testo >= 4.5:1', (tester) async {
    await pompa(tester);
    expect(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('ogni campo ha labelText localizzata', (tester) async {
    await pompa(tester);
    expect(find.byType(TextFormField), findsNWidgets(5));
    for (final label in ['Nome', 'Cognome', 'Email', 'Password', 'Conferma password']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });
}
