// US-01 / T-11: stato del profilo cittadino MU-Fig.4 (spec §7.6, SP01-SP03).
// GET all'apertura; PATCH atomica lato server: l'email non viene mai inviata
// (non modificabile, SP03) e un 400 lascia invariati i dati salvati — la UI
// mostra l'errore per campo/banner senza dichiarare salvataggi avvenuti.
// telefono/indirizzo/foto vuoti diventano null esplicito (unica via per
// azzerarli, §7.6); mai upload binario, solo riferimento (§5.1).
import 'package:flutter/foundation.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/models/profilo.dart';

enum StatoProfilo { caricamento, pronto, errore }

class ProfiloController extends ChangeNotifier {
  // ignore: prefer_initializing_formals -- token mutabile (sostituzione S13).
  ProfiloController(this._api, {required String token}) : _token = token;

  final ApiClient _api;
  String _token;

  StatoProfilo stato = StatoProfilo.caricamento;
  ProfiloCittadino? profilo;
  final Map<String, String> erroriCampi = <String, String>{};
  String? codiceErroreGenerale;
  bool salvato = false;
  bool inSalvataggio = false;

  String get tokenCorrente => _token;

  /// Sostituzione del token dopo un cambio password riuscito (S13).
  void sostituisciToken(String nuovoToken) {
    _token = nuovoToken;
  }

  Future<void> carica() async {
    stato = StatoProfilo.caricamento;
    salvato = false;
    notifyListeners();
    try {
      profilo = await _api.ottieniProfilo(_token);
      stato = StatoProfilo.pronto;
    } on ApiException catch (e) {
      stato = StatoProfilo.errore;
      codiceErroreGenerale = e.codice;
    } catch (_) {
      stato = StatoProfilo.errore;
      codiceErroreGenerale = 'ERRORE_INTERNO';
    }
    notifyListeners();
  }

  Future<void> salva({
    required String nome,
    required String cognome,
    required String telefono,
    required String indirizzo,
    required String foto,
    required bool notificheOfferte,
    required bool notificheEmail,
    required bool notificheSms,
  }) async {
    if (inSalvataggio) return;
    erroriCampi.clear();
    codiceErroreGenerale = null;
    salvato = false;

    if (nome.trim().isEmpty) erroriCampi['nome'] = 'NOME_NON_VALIDO';
    if (cognome.trim().isEmpty) {
      erroriCampi['cognome'] = 'COGNOME_NON_VALIDO';
    }
    if (erroriCampi.isNotEmpty) {
      notifyListeners();
      return;
    }

    inSalvataggio = true;
    notifyListeners();
    try {
      profilo = await _api.aggiornaProfilo(_token, {
        'nome': nome.trim(),
        'cognome': cognome.trim(),
        'telefono': telefono.trim().isEmpty ? null : telefono.trim(),
        'indirizzo': indirizzo.trim().isEmpty ? null : indirizzo.trim(),
        'foto': foto.trim().isEmpty ? null : foto.trim(),
        'notifiche_offerte': notificheOfferte,
        'notifiche_email': notificheEmail,
        'notifiche_sms': notificheSms,
      });
      salvato = true;
      stato = StatoProfilo.pronto;
    } on ApiException catch (e) {
      // Nessuna conferma di salvataggio: il server e' atomico (SP03), i dati
      // correnti restano quelli caricati e l'errore viene rappresentato.
      salvato = false;
      switch (e.codice) {
        case 'NOME_NON_VALIDO':
          erroriCampi['nome'] = e.codice;
        case 'COGNOME_NON_VALIDO':
          erroriCampi['cognome'] = e.codice;
        default:
          codiceErroreGenerale = e.codice;
      }
    } catch (_) {
      salvato = false;
      codiceErroreGenerale = 'ERRORE_INTERNO';
    }
    inSalvataggio = false;
    notifyListeners();
  }
}
