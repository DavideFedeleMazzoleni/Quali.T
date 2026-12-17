// US-01 / T-10: stato di richiesta reset e conferma reset (spec §6, §8.1).
// Richiesta: il backend risponde sempre 202 uniforme; la UI mostra sempre il
// messaggio generico. Conferma: token solo nel body, mai in UI/log (S24);
// a successo nessun auto-login, si torna al login (S18).
import 'package:flutter/foundation.dart';
import 'package:qualit_mobile/src/api/api_client.dart';

enum StatoReset { idle, caricamento, successo, errore }

class ResetController extends ChangeNotifier {
  ResetController(this._api);

  final ApiClient _api;

  StatoReset statoRichiesta = StatoReset.idle;
  StatoReset statoConferma = StatoReset.idle;
  final Map<String, String> erroriCampi = <String, String>{};
  String? codiceErroreGenerale;
  String? codiceErroreConferma;

  bool get inCaricamentoRichiesta => statoRichiesta == StatoReset.caricamento;
  bool get inCaricamentoConferma => statoConferma == StatoReset.caricamento;

  static final RegExp _regexEmail = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  Future<void> richiedi(String email) async {
    if (inCaricamentoRichiesta) return;
    erroriCampi.clear();
    codiceErroreGenerale = null;
    final String pulita = email.trim();
    if (pulita.isEmpty) {
      erroriCampi['email'] = 'CAMPO_OBBLIGATORIO';
      statoRichiesta = StatoReset.errore;
      notifyListeners();
      return;
    }
    if (!_regexEmail.hasMatch(pulita)) {
      erroriCampi['email'] = 'EMAIL_NON_VALIDA';
      statoRichiesta = StatoReset.errore;
      notifyListeners();
      return;
    }
    statoRichiesta = StatoReset.caricamento;
    notifyListeners();
    try {
      await _api.richiediResetPassword(pulita);
      statoRichiesta = StatoReset.successo;
    } on ApiException catch (e) {
      statoRichiesta = StatoReset.errore;
      // Email malformata lato server: errore di campo, mai rilievo sull'esistenza.
      if (e.codice == 'EMAIL_NON_VALIDA') {
        erroriCampi['email'] = e.codice;
      } else {
        codiceErroreGenerale = e.codice;
      }
    } catch (_) {
      statoRichiesta = StatoReset.errore;
      codiceErroreGenerale = 'ERRORE_INTERNO';
    }
    notifyListeners();
  }

  Future<void> conferma({
    required String token,
    required String nuovaPassword,
    required String confermaPassword,
  }) async {
    if (inCaricamentoConferma) return;
    erroriCampi.clear();
    codiceErroreConferma = null;

    if (token.isEmpty) {
      codiceErroreConferma = 'LINK_NON_VALIDO';
      statoConferma = StatoReset.errore;
      notifyListeners();
      return;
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
      statoConferma = StatoReset.errore;
      notifyListeners();
      return;
    }

    statoConferma = StatoReset.caricamento;
    notifyListeners();
    try {
      await _api.confermaResetPassword(token, nuovaPassword);
      statoConferma = StatoReset.successo;
    } on ApiException catch (e) {
      statoConferma = StatoReset.errore;
      if (e.codice == 'PASSWORD_COMUNE' || e.codice == 'PASSWORD_NON_VALIDA') {
        erroriCampi['nuovaPassword'] = e.codice;
      } else {
        codiceErroreConferma = e.codice;
      }
    } catch (_) {
      statoConferma = StatoReset.errore;
      codiceErroreConferma = 'ERRORE_INTERNO';
    }
    notifyListeners();
  }
}
