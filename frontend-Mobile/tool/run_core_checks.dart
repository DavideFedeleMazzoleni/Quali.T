import 'dart:io';

import '../test/core_checks.dart';

Future<void> main() async {
  final result = await runCoreChecks();
  stdout.writeln(
      '${result.total - result.failures.length}/${result.total} verifiche superate');
  for (final f in result.failures) {
    stdout.writeln('  FALLITA: $f');
  }
  exit(result.failures.isEmpty ? 0 : 1);
}
