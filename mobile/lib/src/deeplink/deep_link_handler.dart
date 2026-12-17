// US-02 / T-19 + US-01 / T-10: deep link qualit://verifica-email e
// qualit://reimposta-password. Il token viaggia solo nel body della POST
// (mai in query string lato API); qui viene validato nella forma PRIMA di
// qualsiasi chiamata. Token in chiaro mai loggato ne' conservato oltre l'uso.
import 'package:app_links/app_links.dart';

enum TipoLink { verificaEmail, reimpostaPassword }

class LinkInArrivo {
  const LinkInArrivo({required this.tipo, required this.token});

  final TipoLink tipo;
  final String token;
}

class GestoreDeepLink {
  GestoreDeepLink([AppLinks? links]) : _links = links ?? AppLinks();

  final AppLinks _links;

  static const int lunghezzaMassimaToken = 200;

  static String? _tokenValido(Uri uri) {
    final String? token = uri.queryParameters['token'];
    if (token == null ||
        token.isEmpty ||
        token.length > lunghezzaMassimaToken) {
      return null;
    }
    return token;
  }

  /// Estrae il token di verifica da un URI gia' parsato, oppure null.
  static String? tokenDaUri(Uri uri) {
    if (uri.scheme != 'qualit' || uri.host != 'verifica-email') return null;
    return _tokenValido(uri);
  }

  /// US-01 / T-10: token di reset da qualit://reimposta-password, oppure null.
  static String? tokenResetDaUri(Uri uri) {
    if (uri.scheme != 'qualit' || uri.host != 'reimposta-password') return null;
    return _tokenValido(uri);
  }

  /// Link unificato: distingue verifica e reset per host, mai per contenuto.
  static LinkInArrivo? linkDaUri(Uri uri) {
    final String? verifica = tokenDaUri(uri);
    if (verifica != null) {
      return LinkInArrivo(tipo: TipoLink.verificaEmail, token: verifica);
    }
    final String? reset = tokenResetDaUri(uri);
    if (reset != null) {
      return LinkInArrivo(tipo: TipoLink.reimpostaPassword, token: reset);
    }
    return null;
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

  /// Link unificato dal cold start (verifica o reset).
  Future<LinkInArrivo?> get linkIniziale async {
    final Uri? uri = await _links.getInitialLink();
    return uri == null ? null : linkDaUri(uri);
  }

  /// Link unificati successivi (verifica o reset), solo forme valide.
  Stream<LinkInArrivo> get linkStream => _links.uriLinkStream
      .map(linkDaUri)
      .where((link) => link != null)
      .cast<LinkInArrivo>();
}
