// US-02 / T-17: esiti di verifica email e reinvio (contratto OAS T-15).

class EsitoVerifica {
  const EsitoVerifica({required this.email, required this.stato});

  factory EsitoVerifica.fromJson(Map<String, dynamic> json) => EsitoVerifica(
        email: json['email'] as String,
        stato: json['stato'] as String,
      );

  final String email;
  final String stato;
}

class MessaggioReinvio {
  const MessaggioReinvio({required this.message});

  factory MessaggioReinvio.fromJson(Map<String, dynamic> json) =>
      MessaggioReinvio(message: json['message'] as String);

  final String message;
}
