// US-02 / T-21: E2E opzionale contro backend locale (tag `e2e`).
// Escluso da `flutter test`: si lancia con un device/web e il backend attivo,
// es. `flutter test integration_test -d edge` con API_BASE_URL impostata.
@Tags(['e2e'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:qualit_mobile/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('la schermata di registrazione e visibile', (tester) async {
    await tester.pumpWidget(const QualitApp());
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(5));
    expect(find.text('Registrati'), findsOneWidget);
  });
}
