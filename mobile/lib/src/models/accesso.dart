// US-01 / T-10: SessioneResponse del backend ({ token, ruolo, email }, §4).
// Il token vive solo in memoria finche' la schermata lo sostituisce o lo
// scarta al logout; mai loggato o mostrato in UI (S24).

class Sessione {
  const Sessione({
    required this.token,
    required this.ruolo,
    required this.email,
  });

  factory Sessione.fromJson(Map<String, dynamic> json) => Sessione(
    token: json['token'] as String,
    ruolo: json['ruolo'] as String,
    email: json['email'] as String,
  );

  final String token;
  final String ruolo;
  final String email;

  Sessione conToken(String nuovoToken) =>
      Sessione(token: nuovoToken, ruolo: ruolo, email: email);
}
