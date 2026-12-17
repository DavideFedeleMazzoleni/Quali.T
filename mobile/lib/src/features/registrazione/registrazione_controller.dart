// US-02 / T-18: stato e validazione locale della registrazione.
// Regole speculari al server (spec §6.1); la conferma password resta solo
// client. Nessuna password viene salvata o loggata: vive solo nel controller
// del campo, per il tempo dell'invio.
import 'package:flutter/foundation.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/google/google_sign_in_service.dart';
import 'package:qualit_mobile/src/models/registrazione.dart';

enum StatoRegistrazione {
  idle,
  caricamento,
  successo,
  successoGoogle,
  errore,

  // US-01 / T-11: sign-in Google riuscito, in attesa della password locale.
  attendePasswordGoogle,
}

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

  bool caricamentoGoogle = false;

  // US-01 / T-11: id_token Google trattenuto solo tra sign-in e conferma
  // password; mai mostrato in UI ne' loggato (S24 lato client).
  String? _idTokenGooglePendente;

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

  // US-02 / T-20 + US-01 / T-11: sign-in Google. Annullamento: silenzio.
  // Token assente: messaggio generico. Con US-01 il sign-in NON crea piu'
  // l'account da solo: passa allo stato attendePasswordGoogle e la chiamata
  // POST /utenti/google avviene solo in confermaPasswordGoogle(), con la
  // password locale obbligatoria (CH-ACC-19, S07c).
  Future<void> registraConGoogle(GoogleSignInServizio servizio) async {
    if (inCaricamento || stato == StatoRegistrazione.attendePasswordGoogle) {
      return;
    }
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
      stato = StatoRegistrazione.errore;
      codiceErroreGenerale = 'GOOGLE_IMPOSSIBILE';
      notifyListeners();
      return;
    }

    _idTokenGooglePendente = token;
    stato = StatoRegistrazione.attendePasswordGoogle;
    notifyListeners();
  }

  // US-01 / T-11: conferma registrazione Google con password locale.
  // 400 PASSWORD_* -> errore sul campo password; 409/503 -> banner.
  Future<void> confermaPasswordGoogle({
    required String password,
    required String confermaPassword,
  }) async {
    if (inCaricamento) return;
    final String? token = _idTokenGooglePendente;
    if (token == null) return;
    erroriCampi.clear();
    codiceErroreGenerale = null;

    if (password.isEmpty) {
      erroriCampi['password'] = 'CAMPO_OBBLIGATORIO';
    } else if (password.length < 8 || password.length > 128) {
      erroriCampi['password'] = 'PASSWORD_NON_VALIDA';
    }
    if (confermaPassword != password) {
      erroriCampi['confermaPassword'] = 'CONFERMA_DIVERSA';
    }
    if (erroriCampi.isNotEmpty) {
      stato = StatoRegistrazione.attendePasswordGoogle;
      notifyListeners();
      return;
    }

    stato = StatoRegistrazione.caricamento;
    caricamentoGoogle = true;
    notifyListeners();
    try {
      risposta = await _api.registraConGoogle(token, password);
      _idTokenGooglePendente = null;
      stato = StatoRegistrazione.successoGoogle;
    } on ApiException catch (e) {
      // Torna alla form password (non a quella di registrazione) salvo 409:
      // con account gia' esistente non ha senso riprovare la password.
      if (e.codice == 'ACCOUNT_GIA_ESISTENTE') {
        _idTokenGooglePendente = null;
        stato = StatoRegistrazione.errore;
        codiceErroreGenerale = e.codice;
      } else if (e.codice == 'PASSWORD_COMUNE' ||
          e.codice == 'PASSWORD_NON_VALIDA') {
        stato = StatoRegistrazione.attendePasswordGoogle;
        erroriCampi['password'] = e.codice;
      } else {
        stato = StatoRegistrazione.attendePasswordGoogle;
        codiceErroreGenerale = switch (e.codice) {
          'SERVIZIO_GOOGLE_NON_DISPONIBILE' ||
          'SERVIZIO_NON_DISPONIBILE' => 'SERVIZIO_GOOGLE_NON_DISPONIBILE',
          'TIMEOUT' => 'TIMEOUT',
          'ERRORE_RETE' => 'ERRORE_RETE',
          _ => 'GOOGLE_IMPOSSIBILE',
        };
      }
    } catch (_) {
      stato = StatoRegistrazione.attendePasswordGoogle;
      codiceErroreGenerale = 'GOOGLE_IMPOSSIBILE';
    }
    caricamentoGoogle = false;
    notifyListeners();
  }
}
