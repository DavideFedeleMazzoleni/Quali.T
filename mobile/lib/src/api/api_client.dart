// US-02 / T-17: client HTTP dell'API di registrazione.
// Timeout 15 s; le risposte di errore { error, codice } diventano
// ApiException(codice, statusCode) cosi' la UI puo' localizzare per codice.
// Il token di verifica e l'id_token viaggiano solo nel body, mai in query.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:qualit_mobile/src/models/accesso.dart';
import 'package:qualit_mobile/src/models/esito.dart';
import 'package:qualit_mobile/src/models/profilo.dart';
import 'package:qualit_mobile/src/models/registrazione.dart';

class ApiException implements Exception {
  const ApiException(this.codice, this.statusCode, [this.messaggio]);

  final String codice;
  final int statusCode;
  final String? messaggio;

  @override
  String toString() => 'ApiException($codice, $statusCode)';
}

class ApiClient {
  ApiClient({
    required String baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  }) : _baseUrl = baseUrl.endsWith('/')
           ? baseUrl.substring(0, baseUrl.length - 1)
           : baseUrl,
       _client = client ?? http.Client();

  final String _baseUrl;
  final http.Client _client;
  final Duration timeout;

  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
  };

  Uri _url(String path) => Uri.parse('$_baseUrl$path');

  Map<String, String> _intestazioni({String? token}) => {
    ..._headers,
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  Future<Map<String, dynamic>> _richiesta(
    String metodo,
    String path,
    Map<String, Object?>? body,
    int atteso, {
    String? token,
  }) async {
    http.Response risposta;
    try {
      final Uri url = _url(path);
      final Future<http.Response> chiamata = switch (metodo) {
        'GET' => _client.get(url, headers: _intestazioni(token: token)),
        'PATCH' => _client.patch(
          url,
          headers: _intestazioni(token: token),
          body: body == null ? null : jsonEncode(body),
        ),
        _ => _client.post(
          url,
          headers: _intestazioni(token: token),
          body: body == null ? null : jsonEncode(body),
        ),
      };
      risposta = await chiamata.timeout(timeout);
    } on TimeoutException {
      throw const ApiException('TIMEOUT', 0);
    } on SocketException {
      throw const ApiException('ERRORE_RETE', 0);
    }

    if (risposta.statusCode != atteso) {
      throw _erroreDaRisposta(risposta);
    }
    if (risposta.body.isEmpty) return <String, dynamic>{};
    final dynamic decodificato = jsonDecode(risposta.body);
    return (decodificato as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, Object?> body,
    int atteso, {
    String? token,
  }) => _richiesta('POST', path, body, atteso, token: token);

  ApiException _erroreDaRisposta(http.Response risposta) {
    try {
      final dynamic decodificato = jsonDecode(risposta.body);
      if (decodificato is Map &&
          decodificato['codice'] is String &&
          (decodificato['codice'] as String).isNotEmpty) {
        return ApiException(
          decodificato['codice'] as String,
          risposta.statusCode,
          decodificato['error']?.toString(),
        );
      }
    } catch (_) {
      // Body non JSON: fallback per status, nessun crash.
    }
    final String codice = switch (risposta.statusCode) {
      503 => 'SERVIZIO_NON_DISPONIBILE',
      400 => 'RICHIESTA_NON_VALIDA',
      _ => 'ERRORE_INTERNO',
    };
    return ApiException(codice, risposta.statusCode);
  }

  Future<RegistrazioneResponse> registra(RegistrazioneRequest richiesta) async {
    final json = await _post('/utenti', richiesta.toJson(), 201);
    return RegistrazioneResponse.fromJson(json);
  }

  Future<EsitoVerifica> verificaEmail(String token) async {
    final json = await _post('/utenti/verifica-email', {'token': token}, 200);
    return EsitoVerifica.fromJson(json);
  }

  Future<MessaggioReinvio> reinvioVerifica(String email) async {
    final json = await _post('/utenti/verifica-email/reinvio', {
      'email': email,
    }, 202);
    return MessaggioReinvio.fromJson(json);
  }

  // US-01 / T-11 (breaking CH-ACC-19): la password locale e' obbligatoria
  // anche per la registrazione Google; i nuovi account nascono con pw impostata.
  Future<RegistrazioneResponse> registraConGoogle(
    String idToken,
    String password,
  ) async {
    final json = await _post('/utenti/google', {
      'id_token': idToken,
      'password': password,
    }, 201);
    return RegistrazioneResponse.fromJson(json);
  }

  // US-01 / T-10: login cittadino email/password (spec §4.1, S01).
  Future<Sessione> login(String email, String password) async {
    final json = await _post('/utenti/login', {
      'email': email,
      'password': password,
    }, 200);
    return Sessione.fromJson(json);
  }

  // US-01 / T-10: login Google distinto dalla registrazione (spec §4.3, S07).
  Future<Sessione> loginConGoogle(String idToken) async {
    final json = await _post('/utenti/google/login', {
      'id_token': idToken,
    }, 200);
    return Sessione.fromJson(json);
  }

  // US-01 / T-10: richiesta reset con 202 uniforme (spec §6, S16/S17).
  Future<String> richiediResetPassword(String email) async {
    final json = await _post('/utenti/password-reset', {'email': email}, 202);
    return json['message'] as String? ?? '';
  }

  // US-01 / T-10: conferma reset; il token viaggia solo nel body (S18/S24).
  Future<String> confermaResetPassword(
    String token,
    String nuovaPassword,
  ) async {
    final json = await _post('/utenti/password-reset/conferma', {
      'token': token,
      'newPassword': nuovaPassword,
    }, 200);
    return json['message'] as String? ?? '';
  }

  // US-01 / T-10: cambio password autenticato; la risposta porta la nuova
  // sessione (JWT al nuovo tv) che il chiamante sostituisce a quella salvata.
  Future<Sessione> cambiaPassword(
    String token,
    String passwordAttuale,
    String nuovaPassword,
  ) async {
    final json = await _post(
      '/utenti/me/password',
      {'currentPassword': passwordAttuale, 'newPassword': nuovaPassword},
      200,
      token: token,
    );
    return Sessione.fromJson(json);
  }

  // US-01 / T-11: profilo cittadino MU-Fig.4 (spec §7.6, SP01-SP02).
  Future<ProfiloCittadino> ottieniProfilo(String token) async {
    final json = await _richiesta('GET', '/utenti/me', null, 200, token: token);
    return ProfiloCittadino.fromJson(json);
  }

  // US-01 / T-11: PATCH atomica; `campi` non include mai `email` (fissa, SP03).
  // telefono/indirizzo/foto vuoti vanno inviati come null esplicito dal chiamante.
  Future<ProfiloCittadino> aggiornaProfilo(
    String token,
    Map<String, Object?> campi,
  ) async {
    final json = await _richiesta(
      'PATCH',
      '/utenti/me',
      campi,
      200,
      token: token,
    );
    return ProfiloCittadino.fromJson(json);
  }
}
