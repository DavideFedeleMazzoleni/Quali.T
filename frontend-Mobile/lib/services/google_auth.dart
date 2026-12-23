import 'package:google_sign_in/google_sign_in.dart';

class GoogleIdentity {
  const GoogleIdentity({required this.email, required this.name});
  final String email;
  final String name;
}

/// Accesso con Google (google_sign_in 6.x). Richiede la configurazione OAuth della piattaforma
/// (vedi README: SHA-1 su Android, GoogleService-Info.plist e URL scheme su iOS).
///
/// IMPORTANTE: e-mail e nome servono solo a precompilare l'account. Per considerare l'utente autenticato
/// il backend deve verificare l'ID token (`GoogleSignInAuthentication.idToken`).
class GoogleAuth {
  static final GoogleSignIn _client = GoogleSignIn(scopes: const ['email']);

  /// null se l'utente annulla; lancia un'eccezione se la piattaforma non è configurata.
  static Future<GoogleIdentity?> signIn() async {
    final account = await _client.signIn();
    if (account == null) return null;
    return GoogleIdentity(
        email: account.email, name: account.displayName ?? '');
  }

  static Future<void> signOut() async {
    try {
      await _client.signOut();
    } catch (_) {
      // nessuna sessione Google da chiudere
    }
  }
}
