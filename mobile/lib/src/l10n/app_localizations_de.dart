// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Quali.T';

  @override
  String get creaProfilo => 'Erstelle dein Profil';

  @override
  String get nome => 'Vorname';

  @override
  String get cognome => 'Nachname';

  @override
  String get email => 'E-Mail';

  @override
  String get password => 'Passwort';

  @override
  String get confermaPassword => 'Passwort bestätigen';

  @override
  String get registrati => 'Registrieren';

  @override
  String get haiGiaAccount => 'Hast du schon ein Konto?';

  @override
  String get campoObbligatorio => 'Pflichtfeld';

  @override
  String get nomeNonValido => 'Ungültiger Vorname';

  @override
  String get cognomeNonValido => 'Ungültiger Nachname';

  @override
  String get emailNonValida => 'Bitte eine gültige E-Mail-Adresse eingeben';

  @override
  String get passwordNonValida =>
      'Das Passwort muss 8 bis 128 Zeichen lang sein';

  @override
  String get passwordComune =>
      'Dieses Passwort ist zu verbreitet, bitte ein anderes wählen';

  @override
  String get confermaDiversa => 'Die Passwörter stimmen nicht überein';

  @override
  String get emailGiaRegistrata => 'Diese E-Mail ist bereits registriert';

  @override
  String get emailGiaRegistrataAiuto =>
      'Melde dich an oder stelle dein Passwort wieder her.';

  @override
  String get controllaEmailTitolo => 'Prüfe deine E-Mails';

  @override
  String controllaEmailCorpo(String email) {
    return 'Wir haben einen Bestätigungslink an $email gesendet. Öffne ihn, um dein Konto zu aktivieren.';
  }

  @override
  String get reinviaEmail => 'E-Mail erneut senden';

  @override
  String get verificaInCorso => 'Bestätigung läuft…';

  @override
  String get verificaSuccessoTitolo => 'E-Mail bestätigt';

  @override
  String get verificaSuccessoCorpo =>
      'Dein Konto ist aktiv. Du kannst dich jetzt anmelden.';

  @override
  String get linkNonValidoTitolo => 'Link ungültig oder abgelaufen';

  @override
  String get linkNonValidoCorpo =>
      'Dieser Link funktioniert nicht mehr: Er ist möglicherweise abgelaufen oder wurde bereits verwendet.';

  @override
  String get richiediNuovoLink => 'Neuen Link anfordern';

  @override
  String get erroreRete =>
      'Verbindungsproblem. Prüfe dein Netzwerk und versuche es erneut.';

  @override
  String get richiestaScaduta =>
      'Die Anfrage hat zu lange gedauert. Bitte versuche es erneut.';

  @override
  String get riprova => 'Erneut versuchen';

  @override
  String get reinvioTitolo => 'Bestätigungslink erneut senden';

  @override
  String get reinvioCorpo =>
      'Gib die bei der Registrierung verwendete E-Mail ein: Wir senden dir einen neuen Bestätigungslink.';

  @override
  String get inviaReinvio => 'Neuen Link senden';

  @override
  String get messaggioGenericoReinvio =>
      'Falls die Adresse registriert und noch nicht bestätigt ist, erhältst du eine neue E-Mail.';

  @override
  String attesaSecondi(int secondi) {
    return 'Warte noch $secondi Sekunden, bevor du es erneut versuchst';
  }

  @override
  String get troppeRichieste =>
      'Zu viele Anfragen: Bitte versuche es später erneut.';

  @override
  String get googleRegistrati => 'Mit Google registrieren';

  @override
  String get googleImpossibile =>
      'Registrierung mit Google konnte nicht abgeschlossen werden. Bitte versuche es erneut.';

  @override
  String get accountGiaEsistente =>
      'Ein Konto mit dieser E-Mail existiert bereits. Melde dich stattdessen an.';

  @override
  String get servizioGoogleNonDisponibile =>
      'Google-Dienst nicht verfügbar. Bitte versuche es bald erneut.';

  @override
  String get googleSuccessoTitolo => 'Konto aktiv';

  @override
  String get googleSuccessoCorpo =>
      'Deine E-Mail ist bereits über Google bestätigt. Du kannst dich jetzt anmelden.';

  @override
  String get erroreGenerico =>
      'Ein unerwarteter Fehler ist aufgetreten. Bitte versuche es erneut.';
}
