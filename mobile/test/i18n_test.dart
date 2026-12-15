// US-02 / T-21: completezza i18n it/en/de e assenza di stringhe hardcoded.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Set<String> chiaviDiArb(String path) {
  final dynamic json = jsonDecode(File(path).readAsStringSync());
  return (json as Map<String, dynamic>)
      .keys
      .where((k) => !k.startsWith('@'))
      .toSet();
}

void main() {
  test('ogni chiave di app_it.arb esiste in en e de', () {
    final it = chiaviDiArb('lib/src/l10n/app_it.arb');
    final en = chiaviDiArb('lib/src/l10n/app_en.arb');
    final de = chiaviDiArb('lib/src/l10n/app_de.arb');
    expect(en, it, reason: 'chiavi en divergenti da it');
    expect(de, it, reason: 'chiavi de divergenti da it');
    expect(it.length, greaterThan(30));
  });

  test('nessuna stringa UI hardcoded nelle pagine (solo logo G)', () {
    const pagine = [
      'lib/src/features/registrazione/registrazione_page.dart',
      'lib/src/features/verifica/verifica_page.dart',
      'lib/src/features/verifica/reinvio_sheet.dart',
      'lib/src/features/google/google_button.dart',
    ];
    final RegExp reText = RegExp(r"""Text\(\s*'([^']*)'""");
    for (final path in pagine) {
      final String sorgente = File(path).readAsStringSync();
      for (final match in reText.allMatches(sorgente)) {
        final String letterale = match.group(1)!;
        // Eccezione: il logo testuale "G" del pulsante Google.
        expect(letterale, 'G', reason: '$path: hardcoded "$letterale"');
      }
      expect(
        sorgente,
        contains('AppLocalizations.of(context)'),
        reason: '$path non usa le localizzazioni',
      );
    }
  });
}
