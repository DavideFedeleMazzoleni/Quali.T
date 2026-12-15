// US-02 / T-17: modelli JSON della registrazione (contratto OAS T-15).
// Nessun campo segreto nelle risposte: la password esiste solo nella Request.

class RegistrazioneRequest {
  const RegistrazioneRequest({
    required this.nome,
    required this.cognome,
    required this.email,
    required this.password,
  });

  final String nome;
  final String cognome;
  final String email;
  final String password;

  Map<String, Object?> toJson() => {
        'nome': nome,
        'cognome': cognome,
        'email': email,
        'password': password,
      };
}

class RegistrazioneResponse {
  const RegistrazioneResponse({
    required this.idUtente,
    required this.nome,
    required this.cognome,
    required this.email,
    required this.stato,
  });

  factory RegistrazioneResponse.fromJson(Map<String, dynamic> json) =>
      RegistrazioneResponse(
        idUtente: (json['id_utente'] as num).toInt(),
        nome: json['nome'] as String,
        cognome: json['cognome'] as String,
        email: json['email'] as String,
        stato: json['stato'] as String,
      );

  final int idUtente;
  final String nome;
  final String cognome;
  final String email;
  final String stato;

  Map<String, Object?> toJson() => {
        'id_utente': idUtente,
        'nome': nome,
        'cognome': cognome,
        'email': email,
        'stato': stato,
      };
}
