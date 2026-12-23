import 'package:flutter_test/flutter_test.dart';

import 'core_checks.dart';

void main() {
  test(
      'regole D1 nel nucleo (disponibilità, blocco per valutazione, scadenza, recensioni, offline)',
      () async {
    final result = await runCoreChecks();
    expect(result.failures, isEmpty, reason: result.failures.join('\n'));
    expect(result.total, greaterThan(50));
  });
}
