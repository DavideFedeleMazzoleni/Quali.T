// US-01 / T-10: stato del login cittadino (spec §8.1, MU-Fig.3).
// Mappa i `codice` stabili del backend: generico 401 resta indistinto,
// EMAIL_NON_CONFERMATA espone l'azione di reinvio verifica US-02,
// ACCOUNT_SOSPESO e REGISTRAZIONE_NECESSARIA hanno testi dedicati.
// Nessuna password e' conservata oltre l'invio.
import 'package:flutter/foundation.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/google/google_sign_in_service.dart';
import 'package:qualit_mobile/src/models/accesso.dart';

enum StatoLogin { idle, caricamento, successo, errore }

class LoginController extends ChangeNotifier {
  LoginController(this._api);

  final ApiClient _api;

  StatoLogin stato = StatoLogin.idle;
  Sessione? sessione;
  final Map<String, String> erroriCampi = <String, String>{};
  String? codiceErroreGenerale;
  String? emailInserita;

  bool get inCaricamento => stato == StatoLogin.caricamento;
  bool get mostraReinvioVerifica =>
      codiceErroreGenerale == 'EMAIL_NON_CONFERMATA';
  bool get mostraRegistrazione =>
      codiceErroreGenerale == 'REGISTRAZIONE_NECESSARIA';

  Future<void> accedi({required String email, required String password}) async {
    if (inCaricamento) return;
    erroriCampi.clear();
    codiceErroreGenerale = null;
    emailInserita = email.trim();

    if (email.trim().isEmpty) erroriCampi['email'] = 'CAMPO_OBBLIGATORIO';
    if (password.isEmpty) erroriCampi['password'] = 'CAMPO_OBBLIGATORIO';
    if (erroriCampi.isNotEmpty) {
      stato = StatoLogin.errore;
      notifyListeners();
      return;
    }

    stato = StatoLogin.caricamento;
    notifyListeners();
    try {
      sessione = await _api.login(email.trim(), password);
      stato = StatoLogin.successo;
    } on ApiException catch (e) {
      stato = StatoLogin.errore;
      codiceErroreGenerale = e.codice;
    } catch (_) {
      stato = StatoLogin.errore;
      codiceErroreGenerale = 'ERRORE_INTERNO';
    }
    notifyListeners();
  }

  // US-01 / T-10: login Google (POST /utenti/google/login), distinto dalla
  // registrazione US-02. Annullamento: silenzio. REGISTRAZIONE_NECESSARIA
  // non crea mai un account da qui (S09b).
  Future<void> accediConGoogle(GoogleSignInServizio servizio) async {
    if (inCaricamento) return;
    erroriCampi.clear();
    codiceErroreGenerale = null;

    EsitoGoogle esito;
    try {
      esito = await servizio.ottieniEsito();
    } catch (_) {
      esito = const EsitoGoogle();
    }
    if (esito.annullato) return;

    final String? token = esito.idToken;
    if (token == null || token.isEmpty) {
      stato = StatoLogin.errore;
      codiceErroreGenerale = 'GOOGLE_IMPOSSIBILE';
      notifyListeners();
      return;
    }

    stato = StatoLogin.caricamento;
    notifyListeners();
    try {
      sessione = await _api.loginConGoogle(token);
      stato = StatoLogin.successo;
    } on ApiException catch (e) {
      stato = StatoLogin.errore;
      codiceErroreGenerale = e.codice;
    } catch (_) {
      stato = StatoLogin.errore;
      codiceErroreGenerale = 'GOOGLE_IMPOSSIBILE';
    }
    notifyListeners();
  }
}
