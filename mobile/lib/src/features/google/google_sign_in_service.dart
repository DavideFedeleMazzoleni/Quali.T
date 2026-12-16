// US-02 / T-20: wrapper di google_sign_in (v7, GoogleSignIn.instance).
// Distingue annullamento utente (silenzioso) da token assente (messaggio).
import 'package:google_sign_in/google_sign_in.dart';

class EsitoGoogle {
  const EsitoGoogle({this.idToken, this.annullato = false});

  final String? idToken;
  final bool annullato;
}

abstract class GoogleSignInServizio {
  Future<EsitoGoogle> ottieniEsito();
}

class GoogleSignInServizioReale implements GoogleSignInServizio {
  GoogleSignInServizioReale([GoogleSignIn? signIn])
      : _signIn = signIn ?? GoogleSignIn.instance;

  final GoogleSignIn _signIn;

  // Su web serve il client ID OAuth: --dart-define=GOOGLE_WEB_CLIENT_ID=...
  static const String _webClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  @override
  Future<EsitoGoogle> ottieniEsito() async {
    try {
      await _signIn.initialize(
        clientId: _webClientId.isEmpty ? null : _webClientId,
      );
      final GoogleSignInAccount account = await _signIn.authenticate();
      return EsitoGoogle(idToken: account.authentication.idToken);
    } on GoogleSignInException catch (e) {
      const Set<GoogleSignInExceptionCode> silenziosi = {
        GoogleSignInExceptionCode.canceled,
        GoogleSignInExceptionCode.interrupted,
      };
      if (silenziosi.contains(e.code)) {
        return const EsitoGoogle(annullato: true);
      }
      return const EsitoGoogle();
    } catch (_) {
      return const EsitoGoogle();
    }
  }
}
