// US-02 / T-19: parsing deep link qualit://verifica-email (AC-US02-04).
import 'package:flutter_test/flutter_test.dart';
import 'package:qualit_mobile/src/deeplink/deep_link_handler.dart';

void main() {
  test('6. qualit://verifica-email?token=abc -> token abc', () {
    expect(
      GestoreDeepLink.tokenDaUri(Uri.parse('qualit://verifica-email?token=abc')),
      'abc',
    );
  });

  test('7. token percent-encoded -> decodificato una sola volta', () {
    expect(
      GestoreDeepLink.tokenDaUri(
        Uri.parse('qualit://verifica-email?token=a%2Bb%2Fc'),
      ),
      'a+b/c',
    );
  });

  test('8. schema/host errati, token vuoto o >200 caratteri -> rifiutato', () {
    expect(
      GestoreDeepLink.tokenDaUri(Uri.parse('https://verifica-email?token=abc')),
      isNull,
    );
    expect(
      GestoreDeepLink.tokenDaUri(Uri.parse('qualit://altro-host?token=abc')),
      isNull,
    );
    expect(
      GestoreDeepLink.tokenDaUri(Uri.parse('qualit://verifica-email?token=')),
      isNull,
    );
    expect(
      GestoreDeepLink.tokenDaUri(Uri.parse('qualit://verifica-email')),
      isNull,
    );
    final lungo = 'a' * 201;
    expect(
      GestoreDeepLink.tokenDaUri(
        Uri.parse('qualit://verifica-email?token=$lungo'),
      ),
      isNull,
    );
  });

  test('9. stringhe malformate -> null (nessuna chiamata API a monte)', () {
    expect(GestoreDeepLink.tokenDaStringa(':::non-un-uri:::'), isNull);
    expect(GestoreDeepLink.tokenDaStringa(''), isNull);
    expect(
      GestoreDeepLink.tokenDaStringa('qualit://verifica-email?token=ok'),
      'ok',
    );
  });
}
