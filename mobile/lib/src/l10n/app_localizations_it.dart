// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'Quali.T';

  @override
  String get creaProfilo => 'Crea il tuo profilo';

  @override
  String get nome => 'Nome';

  @override
  String get cognome => 'Cognome';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get confermaPassword => 'Conferma password';

  @override
  String get registrati => 'Registrati';

  @override
  String get haiGiaAccount => 'Hai già un account?';

  @override
  String get campoObbligatorio => 'Campo obbligatorio';

  @override
  String get nomeNonValido => 'Nome non valido';

  @override
  String get cognomeNonValido => 'Cognome non valido';

  @override
  String get emailNonValida => 'Inserisci un indirizzo email valido';

  @override
  String get passwordNonValida => 'La password deve avere da 8 a 128 caratteri';

  @override
  String get passwordComune => 'Password troppo comune, scegline un\'altra';

  @override
  String get confermaDiversa => 'Le password non coincidono';

  @override
  String get emailGiaRegistrata => 'Questa email è già registrata';

  @override
  String get emailGiaRegistrataAiuto =>
      'Prova ad accedere oppure recupera la password.';

  @override
  String get controllaEmailTitolo => 'Controlla la tua email';

  @override
  String controllaEmailCorpo(String email) {
    return 'Abbiamo inviato un link di verifica a $email. Aprirlo per attivare il tuo account.';
  }

  @override
  String get reinviaEmail => 'Reinvia email';

  @override
  String get verificaInCorso => 'Verifica in corso…';

  @override
  String get verificaSuccessoTitolo => 'Email confermata';

  @override
  String get verificaSuccessoCorpo =>
      'Il tuo account è attivo. Ora puoi accedere.';

  @override
  String get linkNonValidoTitolo => 'Link non valido o scaduto';

  @override
  String get linkNonValidoCorpo =>
      'Questo link non funziona più: potrebbe essere scaduto o già usato.';

  @override
  String get richiediNuovoLink => 'Richiedi un nuovo link';

  @override
  String get erroreRete =>
      'Problema di connessione. Controlla la rete e riprova.';

  @override
  String get richiestaScaduta =>
      'La richiesta ha impiegato troppo tempo. Riprova.';

  @override
  String get riprova => 'Riprova';

  @override
  String get reinvioTitolo => 'Reinvia link di verifica';

  @override
  String get reinvioCorpo =>
      'Inserisci l\'email usata per registrarti: ti invieremo un nuovo link di conferma.';

  @override
  String get inviaReinvio => 'Invia nuovo link';

  @override
  String get messaggioGenericoReinvio =>
      'Se l\'indirizzo è registrato e non ancora verificato, riceverai una nuova email.';

  @override
  String attesaSecondi(int secondi) {
    return 'Attendi ancora $secondi secondi prima di riprovare';
  }

  @override
  String get troppeRichieste => 'Troppe richieste: riprova più tardi.';

  @override
  String get googleRegistrati => 'Registrati con Google';

  @override
  String get googleImpossibile =>
      'Impossibile completare la registrazione con Google. Riprova.';

  @override
  String get accountGiaEsistente =>
      'Esiste già un account con questa email. Accedi invece di registrarti.';

  @override
  String get servizioGoogleNonDisponibile =>
      'Servizio Google non disponibile. Riprova tra poco.';

  @override
  String get googleSuccessoTitolo => 'Account attivo';

  @override
  String get googleSuccessoCorpo =>
      'La tua email è già verificata tramite Google. Ora puoi accedere.';

  @override
  String get erroreGenerico => 'Si è verificato un errore imprevisto. Riprova.';
}
