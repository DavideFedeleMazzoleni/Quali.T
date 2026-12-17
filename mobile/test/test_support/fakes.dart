// US-02 / T-21: fake condivisi per i widget test (nessuna rete vera).
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/google/google_sign_in_service.dart';
import 'package:qualit_mobile/src/models/esito.dart';
import 'package:qualit_mobile/src/models/registrazione.dart';

class FakeGoogleServizio implements GoogleSignInServizio {
  FakeGoogleServizio(this.esito);
  EsitoGoogle esito;
  int chiamate = 0;

  @override
  Future<EsitoGoogle> ottieniEsito() async {
    chiamate++;
    return esito;
  }
}

/// Registra le richieste in ordine e puo' fallire per metodo.
class FakeApiCompleto extends ApiClient {
  FakeApiCompleto()
    : super(
        baseUrl: 'http://test',
        client: MockClient((_) async => http.Response('{}', 200)),
      );

  final List<String> ordine = <String>[];
  Object? erroreRegistra;
  Object? erroreVerifica;
  Object? erroreReinvio;
  Object? erroreGoogle;

  @override
  Future<RegistrazioneResponse> registra(RegistrazioneRequest richiesta) async {
    ordine.add('registra');
    if (erroreRegistra != null) throw erroreRegistra!;
    return RegistrazioneResponse(
      idUtente: 42,
      nome: richiesta.nome,
      cognome: richiesta.cognome,
      email: richiesta.email.toLowerCase(),
      stato: 'in_attesa',
    );
  }

  @override
  Future<EsitoVerifica> verificaEmail(String token) async {
    ordine.add('verifica');
    if (erroreVerifica != null) throw erroreVerifica!;
    return const EsitoVerifica(email: 'mario.rossi@email.it', stato: 'attivo');
  }

  @override
  Future<MessaggioReinvio> reinvioVerifica(String email) async {
    ordine.add('reinvio');
    if (erroreReinvio != null) throw erroreReinvio!;
    return const MessaggioReinvio(message: 'generico');
  }

  @override
  Future<RegistrazioneResponse> registraConGoogle(
    String idToken,
    String password,
  ) async {
    ordine.add('google');
    if (erroreGoogle != null) throw erroreGoogle!;
    return const RegistrazioneResponse(
      idUtente: 43,
      nome: 'Giulia',
      cognome: 'Bianchi',
      email: 'giulia.bianchi@gmail.com',
      stato: 'attivo',
    );
  }
}
