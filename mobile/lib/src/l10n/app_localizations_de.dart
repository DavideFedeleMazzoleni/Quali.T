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

  @override
  String get accediTitolo => 'Melde dich in deinem Konto an';

  @override
  String get accedi => 'Anmelden';

  @override
  String get accediConGoogle => 'Mit Google anmelden';

  @override
  String get nonHaiAccount => 'Noch kein Konto?';

  @override
  String get passwordDimenticata => 'Passwort vergessen?';

  @override
  String get credenzialiNonValide =>
      'Ungültige E-Mail oder ungültiges Passwort. Bitte versuche es erneut.';

  @override
  String get emailNonConfermataMsg =>
      'Bestätige deine E-Mail, bevor du dich anmeldest: Öffne den erhaltenen Link oder sende ihn erneut.';

  @override
  String get accountSospesoMsg =>
      'Dein Konto ist gesperrt. Du kannst dich nicht anmelden.';

  @override
  String get registrazioneNecessariaMsg =>
      'Mit dieser E-Mail existiert kein Konto: Registriere dich zuerst, bevor du dich mit Google anmeldest.';

  @override
  String get identitaGoogleNonValida =>
      'Ungültige Google-Identität. Bitte versuche es erneut.';

  @override
  String get emailGoogleNonVerificata => 'Google-E-Mail nicht bestätigt.';

  @override
  String get datiGoogleInsufficienti =>
      'Unzureichende Google-Daten für die Anmeldung.';

  @override
  String get servizioEmailNonDisponibile =>
      'E-Mail-Dienst nicht verfügbar. Bitte versuche es bald erneut.';

  @override
  String get resetPasswordTitolo => 'Passwort vergessen';

  @override
  String get resetPasswordCorpo =>
      'Gib deine E-Mail ein: Falls sie registriert ist, erhältst du eine Nachricht zum Zurücksetzen deines Passworts.';

  @override
  String get inviaEmailReset => 'E-Mail zum Zurücksetzen senden';

  @override
  String get messaggioGenericoReset =>
      'Falls die Adresse registriert ist, erhältst du Anweisungen zum Zurücksetzen deines Passworts.';

  @override
  String get reimpostaPasswordTitolo => 'Passwort zurücksetzen';

  @override
  String get reimpostaPassword => 'Passwort zurücksetzen';

  @override
  String get nuovaPassword => 'Neues Passwort';

  @override
  String get passwordAttuale => 'Aktuelles Passwort';

  @override
  String get cambiaPassword => 'Passwort ändern';

  @override
  String get vaiAlLogin => 'Zurück zur Anmeldung';

  @override
  String get resetConfermaSuccesso =>
      'Passwort aktualisiert. Melde dich mit deinem neuen Passwort an.';

  @override
  String get nonAutenticato => 'Sitzung abgelaufen: Melde dich erneut an.';

  @override
  String get ruoloNonAutorizzato =>
      'Rolle für diesen Bereich nicht berechtigt.';

  @override
  String get emailNonModificabile => 'Die E-Mail kann nicht geändert werden.';

  @override
  String get campoNonValido => 'Ungültiger Wert für dieses Feld.';

  @override
  String get esciDallAccount => 'Abmelden';

  @override
  String get areaCittadinoTitolo => 'Dein Bereich';

  @override
  String get telefono => 'Telefon';

  @override
  String get indirizzo => 'Adresse';

  @override
  String get foto => 'Foto';

  @override
  String get fotoRiferimento => 'Foto (Link oder Pfad)';

  @override
  String get fotoAlt => 'Profilfoto';

  @override
  String get notificheOfferte => 'Angebotsbenachrichtigungen';

  @override
  String get notificheEmail => 'E-Mail-Benachrichtigungen';

  @override
  String get notificheSms => 'SMS-Benachrichtigungen';

  @override
  String get salvaModifiche => 'Änderungen speichern';

  @override
  String get ilTuoProfilo => 'Dein Profil';

  @override
  String get ilTuoAccount => 'Dein Konto';

  @override
  String get profiloSalvato => 'Profil gespeichert.';

  @override
  String get caricamentoProfilo => 'Profil wird geladen…';

  @override
  String get vaiAlProfilo => 'Zu deinem Profil';

  @override
  String get googlePasswordTitolo => 'Erstelle dein lokales Passwort';

  @override
  String get googlePasswordCorpo =>
      'Um die Registrierung mit Google abzuschließen, erstelle ein lokales Passwort, um dich auch mit E-Mail und Passwort anzumelden.';

  @override
  String get creaAccountConGoogle => 'Konto mit Google erstellen';
}
