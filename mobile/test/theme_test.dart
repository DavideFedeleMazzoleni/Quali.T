// US-02 / T-16: scaffold, design token e localizzazioni (AC-US02-01).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qualit_mobile/main.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/theme/tokens.dart';

void main() {
  testWidgets('1. QualitApp monta senza eccezioni', (tester) async {
    await tester.pumpWidget(const QualitApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('2. primary #41513b e scaffoldBackgroundColor #f4ede7',
      (tester) async {
    await tester.pumpWidget(const QualitApp());
    // Context DISCENDENTE da MaterialApp: Theme/Localizations vivono sotto.
    final context = tester.element(find.byType(Scaffold));
    final theme = Theme.of(context);
    expect(theme.colorScheme.primary, DesignToken.verdeScuro);
    expect(DesignToken.verdeScuro, const Color(0xFF41513B));
    expect(theme.scaffoldBackgroundColor, DesignToken.crema);
    expect(DesignToken.crema, const Color(0xFFF4EDE7));
  });

  testWidgets('3. titolo Fraunces, body Inter', (tester) async {
    await tester.pumpWidget(const QualitApp());
    final context = tester.element(find.byType(Scaffold));
    final textTheme = Theme.of(context).textTheme;
    expect(textTheme.titleLarge?.fontFamily, contains('Fraunces'));
    expect(textTheme.bodyMedium?.fontFamily, contains('Inter'));
  });

  testWidgets('4. localizzazioni it/en/de caricano senza null', (tester) async {
    for (final locale in const [
      Locale('it'),
      Locale('en'),
      Locale('de'),
    ]) {
      await tester.pumpWidget(
        QualitApp(localeOverride: locale),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(Scaffold));
      final l10n = AppLocalizations.of(context);
      expect(l10n.registrati, isNotEmpty, reason: locale.toString());
    }
  });
}
