// US-02 / T-17: base URL dell'API.
// Override da build: --dart-define=API_BASE_URL=http://...
// Default: emulatore Android -> 10.0.2.2; altrove (web/desktop) -> localhost.
import 'package:flutter/foundation.dart';

String apiBaseUrl() {
  const definita = String.fromEnvironment('API_BASE_URL');
  if (definita.trim().isNotEmpty) return definita.trim();
  if (defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:3000';
  }
  return 'http://localhost:3000';
}
