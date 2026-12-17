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

  @override
  String get accediTitolo => 'Accedi al tuo account';

  @override
  String get accedi => 'Accedi';

  @override
  String get accediConGoogle => 'Accedi con Google';

  @override
  String get nonHaiAccount => 'Non hai un account?';

  @override
  String get passwordDimenticata => 'Password dimenticata?';

  @override
  String get credenzialiNonValide => 'Email o password non valide. Riprova.';

  @override
  String get emailNonConfermataMsg =>
      'Conferma la tua email prima di accedere: apri il link ricevuto oppure reinvialo.';

  @override
  String get accountSospesoMsg =>
      'Il tuo account è sospeso. Non puoi accedere.';

  @override
  String get registrazioneNecessariaMsg =>
      'Non esiste nessun account con questa email: registrati prima di accedere con Google.';

  @override
  String get identitaGoogleNonValida => 'Identità Google non valida. Riprova.';

  @override
  String get emailGoogleNonVerificata => 'Email Google non verificata.';

  @override
  String get datiGoogleInsufficienti =>
      'Dati Google insufficienti per accedere.';

  @override
  String get servizioEmailNonDisponibile =>
      'Servizio email non disponibile. Riprova tra poco.';

  @override
  String get resetPasswordTitolo => 'Password dimenticata';

  @override
  String get resetPasswordCorpo =>
      'Inserisci la tua email: se è registrata, riceverai un messaggio per reimpostare la password.';

  @override
  String get inviaEmailReset => 'Invia email per reimpostare la password';

  @override
  String get messaggioGenericoReset =>
      'Se l\'indirizzo è registrato, riceverai le istruzioni per reimpostare la password.';

  @override
  String get reimpostaPasswordTitolo => 'Reimposta la password';

  @override
  String get reimpostaPassword => 'Reimposta password';

  @override
  String get nuovaPassword => 'Nuova password';

  @override
  String get passwordAttuale => 'Password attuale';

  @override
  String get cambiaPassword => 'Cambia password';

  @override
  String get vaiAlLogin => 'Torna al login';

  @override
  String get resetConfermaSuccesso =>
      'Password aggiornata. Accedi con la nuova password.';

  @override
  String get nonAutenticato => 'Sessione scaduta: accedi di nuovo.';

  @override
  String get ruoloNonAutorizzato => 'Ruolo non autorizzato per questa area.';

  @override
  String get emailNonModificabile => 'L\'email non può essere modificata.';

  @override
  String get campoNonValido => 'Valore non valido per questo campo.';

  @override
  String get esciDallAccount => 'Esci dall\'account';

  @override
  String get areaCittadinoTitolo => 'La tua area';

  @override
  String get telefono => 'Telefono';

  @override
  String get indirizzo => 'Indirizzo';

  @override
  String get foto => 'Foto';

  @override
  String get fotoRiferimento => 'Foto (link o percorso)';

  @override
  String get fotoAlt => 'Foto del profilo';

  @override
  String get notificheOfferte => 'Notifiche offerte';

  @override
  String get notificheEmail => 'Notifiche email';

  @override
  String get notificheSms => 'Notifiche SMS';

  @override
  String get salvaModifiche => 'Salva modifiche';

  @override
  String get ilTuoProfilo => 'Il tuo profilo';

  @override
  String get ilTuoAccount => 'Il tuo account';

  @override
  String get profiloSalvato => 'Profilo salvato.';

  @override
  String get caricamentoProfilo => 'Caricamento profilo…';

  @override
  String get vaiAlProfilo => 'Vai al profilo';

  @override
  String get googlePasswordTitolo => 'Crea la tua password locale';

  @override
  String get googlePasswordCorpo =>
      'Per finire la registrazione con Google, crea una password locale per accedere anche con email e password.';

  @override
  String get creaAccountConGoogle => 'Crea account con Google';
}
