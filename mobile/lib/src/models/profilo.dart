// US-01 / T-11: ProfiloCittadino (spec §7.6, MU-Fig.4).
// Il backend non espone mai pw/google_sub/punti/stato/token_version:
// `stato` e' volutamente assente dal modello (divergenza nota §7.6).

class ProfiloCittadino {
  const ProfiloCittadino({
    required this.idUtente,
    required this.nome,
    required this.cognome,
    required this.email,
    this.telefono,
    this.indirizzo,
    this.foto,
    required this.notificheOfferte,
    required this.notificheEmail,
    required this.notificheSms,
  });

  factory ProfiloCittadino.fromJson(Map<String, dynamic> json) =>
      ProfiloCittadino(
        idUtente: (json['id_utente'] as num).toInt(),
        nome: json['nome'] as String,
        cognome: json['cognome'] as String,
        email: json['email'] as String,
        telefono: json['telefono'] as String?,
        indirizzo: json['indirizzo'] as String?,
        foto: json['foto'] as String?,
        notificheOfferte: json['notifiche_offerte'] as bool? ?? false,
        notificheEmail: json['notifiche_email'] as bool? ?? false,
        notificheSms: json['notifiche_sms'] as bool? ?? false,
      );

  final int idUtente;
  final String nome;
  final String cognome;
  final String email;
  final String? telefono;
  final String? indirizzo;

  /// Solo riferimento (URL http(s) o percorso relativo), mai binario (§5.1).
  final String? foto;
  final bool notificheOfferte;
  final bool notificheEmail;
  final bool notificheSms;
}
