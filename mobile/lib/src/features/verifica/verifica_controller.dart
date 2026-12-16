// US-02 / T-19: stato della verifica email.
// Il token viene usato una sola volta per la POST e poi scartato dal controller.
import 'package:flutter/foundation.dart';
import 'package:qualit_mobile/src/api/api_client.dart';

enum StatoVerifica { inCorso, successo, linkNonValido, errore }

class VerificaController extends ChangeNotifier {
  VerificaController(this._api);

  final ApiClient _api;

  StatoVerifica stato = StatoVerifica.inCorso;
  String? emailVerificata;
  String? codiceErrore;

  /// Nessun token (link malformato): stato invalido senza chiamate API.
  void senzaToken() {
    stato = StatoVerifica.linkNonValido;
    notifyListeners();
  }

  Future<void> verifica(String token) async {
    if (token.trim().isEmpty) {
      senzaToken();
      return;
    }
    stato = StatoVerifica.inCorso;
    codiceErrore = null;
    notifyListeners();
    try {
      final esito = await _api.verificaEmail(token);
      emailVerificata = esito.email;
      stato = StatoVerifica.successo;
    } on ApiException catch (e) {
      if (e.codice == 'LINK_NON_VALIDO') {
        stato = StatoVerifica.linkNonValido;
      } else {
        stato = StatoVerifica.errore;
        codiceErrore = e.codice;
      }
    } catch (_) {
      stato = StatoVerifica.errore;
      codiceErrore = 'ERRORE_INTERNO';
    }
    notifyListeners();
  }
}
