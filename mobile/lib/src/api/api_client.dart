// US-02 / T-17: client HTTP dell'API di registrazione.
// Timeout 15 s; le risposte di errore { error, codice } diventano
// ApiException(codice, statusCode) cosi' la UI puo' localizzare per codice.
// Il token di verifica e l'id_token viaggiano solo nel body, mai in query.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:qualit_mobile/src/models/esito.dart';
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
  })  : _baseUrl = baseUrl.endsWith('/')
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

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, Object?> body,
    int atteso,
  ) async {
    http.Response risposta;
    try {
      risposta = await _client
          .post(_url(path), headers: _headers, body: jsonEncode(body))
          .timeout(timeout);
    } on TimeoutException {
      throw const ApiException('TIMEOUT', 0);
    } on SocketException {
      throw const ApiException('ERRORE_RETE', 0);
    }

    if (risposta.statusCode != atteso) {
      throw _erroreDaRisposta(risposta);
    }
    final dynamic decodificato = jsonDecode(risposta.body);
    return (decodificato as Map).cast<String, dynamic>();
  }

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
    final json =
        await _post('/utenti/verifica-email/reinvio', {'email': email}, 202);
    return MessaggioReinvio.fromJson(json);
  }

  Future<RegistrazioneResponse> registraConGoogle(String idToken) async {
    final json = await _post('/utenti/google', {'id_token': idToken}, 201);
    return RegistrazioneResponse.fromJson(json);
  }
}
