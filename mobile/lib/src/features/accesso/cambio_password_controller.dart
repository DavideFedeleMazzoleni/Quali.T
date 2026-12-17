// US-01 / T-10: cambio password autenticato con nuova sessione (spec §6, S13).
// A successo il controller sostituisce il token salvato con quello restituito
// dal backend (JWT al nuovo tv): tutti i token precedenti sono invalidati.
import 'package:flutter/foundation.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/models/accesso.dart';

enum StatoCambio { idle, caricamento, successo, errore }

class CambioPasswordController extends ChangeNotifier {
  // ignore: prefer_initializing_formals -- il campo e' mutabile (sostituzione token, S13).
  CambioPasswordController(this._api, {required String token}) : _token = token;

  final ApiClient _api;
  String _token;

  StatoCambio stato = StatoCambio.idle;
  Sessione? sessione;
  final Map<String, String> erroriCampi = <String, String>{};
  String? codiceErroreGenerale;

  bool get inCaricamento => stato == StatoCambio.caricamento;
  String get tokenCorrente => _token;

  Future<void> cambia({
    required String passwordAttuale,
    required String nuovaPassword,
    required String confermaPassword,
  }) async {
    if (inCaricamento) return;
    erroriCampi.clear();
    codiceErroreGenerale = null;

    if (passwordAttuale.isEmpty) {
      erroriCampi['passwordAttuale'] = 'CAMPO_OBBLIGATORIO';
    }
    if (nuovaPassword.isEmpty) {
      erroriCampi['nuovaPassword'] = 'CAMPO_OBBLIGATORIO';
    } else if (nuovaPassword.length < 8 || nuovaPassword.length > 128) {
      erroriCampi['nuovaPassword'] = 'PASSWORD_NON_VALIDA';
    }
    if (confermaPassword != nuovaPassword) {
      erroriCampi['confermaPassword'] = 'CONFERMA_DIVERSA';
    }
    if (erroriCampi.isNotEmpty) {
      stato = StatoCambio.errore;
      notifyListeners();
      return;
    }

    stato = StatoCambio.caricamento;
    notifyListeners();
    try {
      sessione = await _api.cambiaPassword(
        _token,
        passwordAttuale,
        nuovaPassword,
      );
      // Sostituzione immediata del token in memoria con la nuova sessione.
      _token = sessione!.token;
      stato = StatoCambio.successo;
    } on ApiException catch (e) {
      stato = StatoCambio.errore;
      if (e.codice == 'PASSWORD_COMUNE' || e.codice == 'PASSWORD_NON_VALIDA') {
        erroriCampi['nuovaPassword'] = e.codice;
      } else {
        codiceErroreGenerale = e.codice;
      }
    } catch (_) {
      stato = StatoCambio.errore;
      codiceErroreGenerale = 'ERRORE_INTERNO';
    }
    notifyListeners();
  }
}
