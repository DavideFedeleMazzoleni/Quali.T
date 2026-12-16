// US-02 / T-19: deep link di verifica qualit://verifica-email?token=…
// Il token viaggia solo nel body della POST (mai in query string lato API);
// qui viene validato nella forma PRIMA di qualsiasi chiamata.
// Token in chiaro mai loggato ne' conservato oltre l'uso.
import 'package:app_links/app_links.dart';

class GestoreDeepLink {
  GestoreDeepLink([AppLinks? links]) : _links = links ?? AppLinks();

  final AppLinks _links;

  static const int lunghezzaMassimaToken = 200;

  /// Estrae il token da un URI gia' parsato, oppure null se la forma e' invalida.
  static String? tokenDaUri(Uri uri) {
    if (uri.scheme != 'qualit' || uri.host != 'verifica-email') return null;
    final String? token = uri.queryParameters['token'];
    if (token == null || token.isEmpty || token.length > lunghezzaMassimaToken) {
      return null;
    }
    return token;
  }

  static String? tokenDaStringa(String raw) {
    try {
      return tokenDaUri(Uri.parse(raw));
    } catch (_) {
      return null;
    }
  }

  /// Token dal cold start (app aperta dal link), se presente e valido.
  Future<String?> get tokenIniziale async {
    final Uri? uri = await _links.getInitialLink();
    return uri == null ? null : tokenDaUri(uri);
  }

  /// Token dai link successivi (app in background), solo forme valide.
  Stream<String> get tokenStream => _links.uriLinkStream
      .map(tokenDaUri)
      .where((token) => token != null)
      .cast<String>();
}
