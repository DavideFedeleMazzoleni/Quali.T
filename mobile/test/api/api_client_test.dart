// US-02 / T-17: client API e modelli con MockClient (AC-US02-01, 02, 04, 05).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/models/registrazione.dart';

ApiClient clientCon(
  Future<http.Response> Function(http.Request) handler, {
  Duration? timeout,
}) => ApiClient(
  baseUrl: 'http://localhost:3000',
  client: MockClient(handler.call),
  timeout: timeout ?? const Duration(seconds: 15),
);

http.Response jsonResponse(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  test('1. registra invia POST /utenti con JSON e Content-Type', () async {
    late http.Request vista;
    final api = clientCon((req) async {
      vista = req;
      return jsonResponse({
        'id_utente': 42,
        'nome': 'Mario',
        'cognome': 'Rossi',
        'email': 'mario.rossi@email.it',
        'stato': 'in_attesa',
      }, 201);
    });

    await api.registra(
      const RegistrazioneRequest(
        nome: 'Mario',
        cognome: 'Rossi',
        email: 'mario.rossi@email.it',
        password: 'Segreta!Trento42',
      ),
    );

    expect(vista.method, 'POST');
    expect(vista.url.path, '/utenti');
    expect(vista.headers['content-type'], contains('application/json'));
    expect(jsonDecode(vista.body), {
      'nome': 'Mario',
      'cognome': 'Rossi',
      'email': 'mario.rossi@email.it',
      'password': 'Segreta!Trento42',
    });
  });

  test('2. 201 -> modello popolato, nessun campo segreto', () async {
    final api = clientCon(
      (_) async => jsonResponse({
        'id_utente': 42,
        'nome': 'Mario',
        'cognome': 'Rossi',
        'email': 'mario.rossi@email.it',
        'stato': 'in_attesa',
      }, 201),
    );
    final res = await api.registra(
      const RegistrazioneRequest(
        nome: 'Mario',
        cognome: 'Rossi',
        email: 'mario.rossi@email.it',
        password: 'x',
      ),
    );
    expect(res.idUtente, 42);
    expect(res.stato, 'in_attesa');
    expect(res.email, 'mario.rossi@email.it');
    final json = res.toJson().toString();
    expect(json, isNot(contains('password')));
    expect(json, isNot(contains('token')));
  });

  test('3. 409 EMAIL_GIA_REGISTRATA -> ApiException con quel codice', () async {
    final api = clientCon(
      (_) async => jsonResponse({
        'error': 'email gia registrata',
        'codice': 'EMAIL_GIA_REGISTRATA',
      }, 409),
    );
    await expectLater(
      api.registra(
        const RegistrazioneRequest(
          nome: 'Mario',
          cognome: 'Rossi',
          email: 'm@e.it',
          password: 'x',
        ),
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.codice, 'codice', 'EMAIL_GIA_REGISTRATA')
            .having((e) => e.statusCode, 'statusCode', 409),
      ),
    );
  });

  test('4. 410 LINK_NON_VALIDO su verifica -> ApiException', () async {
    final api = clientCon(
      (_) async => jsonResponse({
        'error': 'link di verifica non valido o scaduto',
        'codice': 'LINK_NON_VALIDO',
      }, 410),
    );
    await expectLater(
      api.verificaEmail('token-qualsiasi'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.codice,
          'codice',
          'LINK_NON_VALIDO',
        ),
      ),
    );
  });

  test(
    '5. 503 decodificato e 500 non-JSON -> ApiException, nessun crash',
    () async {
      final api503 = clientCon(
        (_) async => jsonResponse({
          'error': 'servizio email non disponibile',
          'codice': 'SERVIZIO_EMAIL_NON_DISPONIBILE',
        }, 503),
      );
      await expectLater(
        api503.registra(
          const RegistrazioneRequest(
            nome: 'Mario',
            cognome: 'Rossi',
            email: 'm@e.it',
            password: 'x',
          ),
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.codice,
            'codice',
            'SERVIZIO_EMAIL_NON_DISPONIBILE',
          ),
        ),
      );

      final api500 = clientCon(
        (_) async => http.Response('boom non json', 500),
      );
      await expectLater(
        api500.verificaEmail('tok'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.codice, 'codice', 'ERRORE_INTERNO')
              .having((e) => e.statusCode, 'statusCode', 500),
        ),
      );
    },
  );

  test('6. timeout -> ApiException TIMEOUT', () async {
    final api = clientCon((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      return jsonResponse({}, 201);
    }, timeout: const Duration(milliseconds: 50));
    await expectLater(
      api.registra(
        const RegistrazioneRequest(
          nome: 'Mario',
          cognome: 'Rossi',
          email: 'm@e.it',
          password: 'x',
        ),
      ),
      throwsA(isA<ApiException>().having((e) => e.codice, 'codice', 'TIMEOUT')),
    );
  });

  test('7. verificaEmail invia token nel body, mai in query string', () async {
    late http.Request vista;
    final api = clientCon((req) async {
      vista = req;
      return jsonResponse({
        'email': 'mario.rossi@email.it',
        'stato': 'attivo',
      }, 200);
    });
    final esito = await api.verificaEmail('il-mio-token');
    expect(vista.url.path, '/utenti/verifica-email');
    expect(vista.url.query, isEmpty);
    expect(jsonDecode(vista.body), {'token': 'il-mio-token'});
    expect(esito.stato, 'attivo');
  });

  // US-01 / T-10: login, reset e cambio (AC-US01-01, 04, 06, 07).
  test('9. login invia POST /utenti/login e parsa SessioneResponse', () async {
    late http.Request vista;
    final api = clientCon((req) async {
      vista = req;
      return jsonResponse({
        'token': 'tok-1',
        'ruolo': 'cittadino',
        'email': 'm@e.it',
      }, 200);
    });
    final sessione = await api.login('m@e.it', 'Segreta!Trento42');
    expect(vista.method, 'POST');
    expect(vista.url.path, '/utenti/login');
    expect(jsonDecode(vista.body), {
      'email': 'm@e.it',
      'password': 'Segreta!Trento42',
    });
    expect(sessione.token, 'tok-1');
    expect(sessione.ruolo, 'cittadino');
    expect(sessione.email, 'm@e.it');
  });

  test(
    '10. loginConGoogle invia POST /utenti/google/login con id_token',
    () async {
      late http.Request vista;
      final api = clientCon((req) async {
        vista = req;
        return jsonResponse({
          'token': 'tok-g',
          'ruolo': 'cittadino',
          'email': 'g@e.it',
        }, 200);
      });
      final sessione = await api.loginConGoogle('id.token');
      expect(vista.url.path, '/utenti/google/login');
      expect(jsonDecode(vista.body), {'id_token': 'id.token'});
      expect(sessione.token, 'tok-g');
    },
  );

  test(
    '11. richiediResetPassword 202 e confermaResetPassword nel body',
    () async {
      late http.Request vistaConferma;
      final api = clientCon((req) async {
        if (req.url.path.endsWith('/conferma')) {
          vistaConferma = req;
          return jsonResponse({'message': 'ok'}, 200);
        }
        return jsonResponse({'message': 'generico'}, 202);
      });
      final msg = await api.richiediResetPassword('m@e.it');
      expect(msg, contains('generico'));
      final msg2 = await api.confermaResetPassword(
        'tok-reset',
        'Nuova!Trento42',
      );
      expect(vistaConferma.url.path, '/utenti/password-reset/conferma');
      expect(vistaConferma.url.query, isEmpty);
      expect(jsonDecode(vistaConferma.body), {
        'token': 'tok-reset',
        'newPassword': 'Nuova!Trento42',
      });
      expect(msg2, 'ok');
    },
  );

  test(
    '12. cambiaPassword invia Bearer e restituisce la nuova sessione',
    () async {
      late http.Request vista;
      final api = clientCon((req) async {
        vista = req;
        return jsonResponse({
          'token': 'tok-2',
          'ruolo': 'cittadino',
          'email': 'm@e.it',
        }, 200);
      });
      final sessione = await api.cambiaPassword(
        'tok-1',
        'Vecchia!Trento42',
        'Nuova!Trento42',
      );
      expect(vista.url.path, '/utenti/me/password');
      expect(vista.headers['authorization'], 'Bearer tok-1');
      expect(jsonDecode(vista.body), {
        'currentPassword': 'Vecchia!Trento42',
        'newPassword': 'Nuova!Trento42',
      });
      expect(sessione.token, 'tok-2');
    },
  );

  test('8. registraConGoogle invia id_token nel body', () async {
    late http.Request vista;
    final api = clientCon((req) async {
      vista = req;
      return jsonResponse({
        'id_utente': 7,
        'nome': 'Giulia',
        'cognome': 'Bianchi',
        'email': 'giulia.bianchi@gmail.com',
        'stato': 'attivo',
      }, 201);
    });
    // US-01 / T-11 (breaking CH-ACC-19): la password locale e' obbligatoria.
    final res = await api.registraConGoogle(
        'id.token.finto', 'Segreta!Trento42');
    expect(vista.url.path, '/utenti/google');
    expect(jsonDecode(vista.body), {
      'id_token': 'id.token.finto',
      'password': 'Segreta!Trento42',
    });
    expect(res.stato, 'attivo');
  });
}
