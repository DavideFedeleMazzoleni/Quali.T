// US-02 / T-18: stato e validazione locale della registrazione.
// Regole speculari al server (spec §6.1); la conferma password resta solo
// client. Nessuna password viene salvata o loggata: vive solo nel controller
// del campo, per il tempo dell'invio.
import 'package:flutter/foundation.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/models/registrazione.dart';

enum StatoRegistrazione { idle, caricamento, successo, errore }

class RegistrazioneController extends ChangeNotifier {
  RegistrazioneController(this._api);

  final ApiClient _api;

  StatoRegistrazione stato = StatoRegistrazione.idle;
  RegistrazioneResponse? risposta;
  String? emailInserita;

  /// Errori per campo: chiave campo -> codice (tradotto dalla pagina).
  final Map<String, String> erroriCampi = <String, String>{};

  /// Codice generale (es. EMAIL_GIA_REGISTRATA) da mostrare in banner.
  String? codiceErroreGenerale;

  bool get inCaricamento => stato == StatoRegistrazione.caricamento;

  static final RegExp _regexEmail = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  Future<void> invia({
    required String nome,
    required String cognome,
    required String email,
    required String password,
    required String confermaPassword,
  }) async {
    if (inCaricamento) return; // niente doppio invio (test T-18 #8)
    erroriCampi.clear();
    codiceErroreGenerale = null;
    emailInserita = email.trim();

    if (nome.trim().isEmpty) {
      erroriCampi['nome'] = 'CAMPO_OBBLIGATORIO';
    }
    if (cognome.trim().isEmpty) {
      erroriCampi['cognome'] = 'CAMPO_OBBLIGATORIO';
    }
    if (email.trim().isEmpty) {
      erroriCampi['email'] = 'CAMPO_OBBLIGATORIO';
    } else if (!_regexEmail.hasMatch(email.trim())) {
      erroriCampi['email'] = 'EMAIL_NON_VALIDA';
    }
    if (password.isEmpty) {
      erroriCampi['password'] = 'CAMPO_OBBLIGATORIO';
    } else if (password.length < 8 || password.length > 128) {
      erroriCampi['password'] = 'PASSWORD_NON_VALIDA';
    }
    if (confermaPassword != password) {
      erroriCampi['confermaPassword'] = 'CONFERMA_DIVERSA';
    }

    if (erroriCampi.isNotEmpty) {
      stato = StatoRegistrazione.errore;
      notifyListeners();
      return;
    }

    stato = StatoRegistrazione.caricamento;
    notifyListeners();
    try {
      risposta = await _api.registra(
        RegistrazioneRequest(
          nome: nome.trim(),
          cognome: cognome.trim(),
          email: email.trim(),
          password: password,
        ),
      );
      stato = StatoRegistrazione.successo;
    } on ApiException catch (e) {
      stato = StatoRegistrazione.errore;
      switch (e.codice) {
        case 'PASSWORD_COMUNE':
        case 'PASSWORD_NON_VALIDA':
          erroriCampi['password'] = e.codice;
        case 'EMAIL_NON_VALIDA':
          erroriCampi['email'] = e.codice;
        case 'NOME_NON_VALIDO':
          erroriCampi['nome'] = e.codice;
        case 'COGNOME_NON_VALIDO':
          erroriCampi['cognome'] = e.codice;
        default:
          codiceErroreGenerale = e.codice;
      }
    } catch (_) {
      stato = StatoRegistrazione.errore;
      codiceErroreGenerale = 'ERRORE_INTERNO';
    }
    notifyListeners();
  }
}
