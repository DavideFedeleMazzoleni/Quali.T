import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In it, this message translates to:
  /// **'Quali.T'**
  String get appTitle;

  /// No description provided for @creaProfilo.
  ///
  /// In it, this message translates to:
  /// **'Crea il tuo profilo'**
  String get creaProfilo;

  /// No description provided for @nome.
  ///
  /// In it, this message translates to:
  /// **'Nome'**
  String get nome;

  /// No description provided for @cognome.
  ///
  /// In it, this message translates to:
  /// **'Cognome'**
  String get cognome;

  /// No description provided for @email.
  ///
  /// In it, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In it, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @confermaPassword.
  ///
  /// In it, this message translates to:
  /// **'Conferma password'**
  String get confermaPassword;

  /// No description provided for @registrati.
  ///
  /// In it, this message translates to:
  /// **'Registrati'**
  String get registrati;

  /// No description provided for @haiGiaAccount.
  ///
  /// In it, this message translates to:
  /// **'Hai già un account?'**
  String get haiGiaAccount;

  /// No description provided for @campoObbligatorio.
  ///
  /// In it, this message translates to:
  /// **'Campo obbligatorio'**
  String get campoObbligatorio;

  /// No description provided for @nomeNonValido.
  ///
  /// In it, this message translates to:
  /// **'Nome non valido'**
  String get nomeNonValido;

  /// No description provided for @cognomeNonValido.
  ///
  /// In it, this message translates to:
  /// **'Cognome non valido'**
  String get cognomeNonValido;

  /// No description provided for @emailNonValida.
  ///
  /// In it, this message translates to:
  /// **'Inserisci un indirizzo email valido'**
  String get emailNonValida;

  /// No description provided for @passwordNonValida.
  ///
  /// In it, this message translates to:
  /// **'La password deve avere da 8 a 128 caratteri'**
  String get passwordNonValida;

  /// No description provided for @passwordComune.
  ///
  /// In it, this message translates to:
  /// **'Password troppo comune, scegline un\'altra'**
  String get passwordComune;

  /// No description provided for @confermaDiversa.
  ///
  /// In it, this message translates to:
  /// **'Le password non coincidono'**
  String get confermaDiversa;

  /// No description provided for @emailGiaRegistrata.
  ///
  /// In it, this message translates to:
  /// **'Questa email è già registrata'**
  String get emailGiaRegistrata;

  /// No description provided for @emailGiaRegistrataAiuto.
  ///
  /// In it, this message translates to:
  /// **'Prova ad accedere oppure recupera la password.'**
  String get emailGiaRegistrataAiuto;

  /// No description provided for @controllaEmailTitolo.
  ///
  /// In it, this message translates to:
  /// **'Controlla la tua email'**
  String get controllaEmailTitolo;

  /// No description provided for @controllaEmailCorpo.
  ///
  /// In it, this message translates to:
  /// **'Abbiamo inviato un link di verifica a {email}. Aprirlo per attivare il tuo account.'**
  String controllaEmailCorpo(String email);

  /// No description provided for @reinviaEmail.
  ///
  /// In it, this message translates to:
  /// **'Reinvia email'**
  String get reinviaEmail;

  /// No description provided for @verificaInCorso.
  ///
  /// In it, this message translates to:
  /// **'Verifica in corso…'**
  String get verificaInCorso;

  /// No description provided for @verificaSuccessoTitolo.
  ///
  /// In it, this message translates to:
  /// **'Email confermata'**
  String get verificaSuccessoTitolo;

  /// No description provided for @verificaSuccessoCorpo.
  ///
  /// In it, this message translates to:
  /// **'Il tuo account è attivo. Ora puoi accedere.'**
  String get verificaSuccessoCorpo;

  /// No description provided for @linkNonValidoTitolo.
  ///
  /// In it, this message translates to:
  /// **'Link non valido o scaduto'**
  String get linkNonValidoTitolo;

  /// No description provided for @linkNonValidoCorpo.
  ///
  /// In it, this message translates to:
  /// **'Questo link non funziona più: potrebbe essere scaduto o già usato.'**
  String get linkNonValidoCorpo;

  /// No description provided for @richiediNuovoLink.
  ///
  /// In it, this message translates to:
  /// **'Richiedi un nuovo link'**
  String get richiediNuovoLink;

  /// No description provided for @erroreRete.
  ///
  /// In it, this message translates to:
  /// **'Problema di connessione. Controlla la rete e riprova.'**
  String get erroreRete;

  /// No description provided for @richiestaScaduta.
  ///
  /// In it, this message translates to:
  /// **'La richiesta ha impiegato troppo tempo. Riprova.'**
  String get richiestaScaduta;

  /// No description provided for @riprova.
  ///
  /// In it, this message translates to:
  /// **'Riprova'**
  String get riprova;

  /// No description provided for @reinvioTitolo.
  ///
  /// In it, this message translates to:
  /// **'Reinvia link di verifica'**
  String get reinvioTitolo;

  /// No description provided for @reinvioCorpo.
  ///
  /// In it, this message translates to:
  /// **'Inserisci l\'email usata per registrarti: ti invieremo un nuovo link di conferma.'**
  String get reinvioCorpo;

  /// No description provided for @inviaReinvio.
  ///
  /// In it, this message translates to:
  /// **'Invia nuovo link'**
  String get inviaReinvio;

  /// No description provided for @messaggioGenericoReinvio.
  ///
  /// In it, this message translates to:
  /// **'Se l\'indirizzo è registrato e non ancora verificato, riceverai una nuova email.'**
  String get messaggioGenericoReinvio;

  /// No description provided for @attesaSecondi.
  ///
  /// In it, this message translates to:
  /// **'Attendi ancora {secondi} secondi prima di riprovare'**
  String attesaSecondi(int secondi);

  /// No description provided for @troppeRichieste.
  ///
  /// In it, this message translates to:
  /// **'Troppe richieste: riprova più tardi.'**
  String get troppeRichieste;

  /// No description provided for @googleRegistrati.
  ///
  /// In it, this message translates to:
  /// **'Registrati con Google'**
  String get googleRegistrati;

  /// No description provided for @googleImpossibile.
  ///
  /// In it, this message translates to:
  /// **'Impossibile completare la registrazione con Google. Riprova.'**
  String get googleImpossibile;

  /// No description provided for @accountGiaEsistente.
  ///
  /// In it, this message translates to:
  /// **'Esiste già un account con questa email. Accedi invece di registrarti.'**
  String get accountGiaEsistente;

  /// No description provided for @servizioGoogleNonDisponibile.
  ///
  /// In it, this message translates to:
  /// **'Servizio Google non disponibile. Riprova tra poco.'**
  String get servizioGoogleNonDisponibile;

  /// No description provided for @googleSuccessoTitolo.
  ///
  /// In it, this message translates to:
  /// **'Account attivo'**
  String get googleSuccessoTitolo;

  /// No description provided for @googleSuccessoCorpo.
  ///
  /// In it, this message translates to:
  /// **'La tua email è già verificata tramite Google. Ora puoi accedere.'**
  String get googleSuccessoCorpo;

  /// No description provided for @erroreGenerico.
  ///
  /// In it, this message translates to:
  /// **'Si è verificato un errore imprevisto. Riprova.'**
  String get erroreGenerico;

  /// No description provided for @accediTitolo.
  ///
  /// In it, this message translates to:
  /// **'Accedi al tuo account'**
  String get accediTitolo;

  /// No description provided for @accedi.
  ///
  /// In it, this message translates to:
  /// **'Accedi'**
  String get accedi;

  /// No description provided for @accediConGoogle.
  ///
  /// In it, this message translates to:
  /// **'Accedi con Google'**
  String get accediConGoogle;

  /// No description provided for @nonHaiAccount.
  ///
  /// In it, this message translates to:
  /// **'Non hai un account?'**
  String get nonHaiAccount;

  /// No description provided for @passwordDimenticata.
  ///
  /// In it, this message translates to:
  /// **'Password dimenticata?'**
  String get passwordDimenticata;

  /// No description provided for @credenzialiNonValide.
  ///
  /// In it, this message translates to:
  /// **'Email o password non valide. Riprova.'**
  String get credenzialiNonValide;

  /// No description provided for @emailNonConfermataMsg.
  ///
  /// In it, this message translates to:
  /// **'Conferma la tua email prima di accedere: apri il link ricevuto oppure reinvialo.'**
  String get emailNonConfermataMsg;

  /// No description provided for @accountSospesoMsg.
  ///
  /// In it, this message translates to:
  /// **'Il tuo account è sospeso. Non puoi accedere.'**
  String get accountSospesoMsg;

  /// No description provided for @registrazioneNecessariaMsg.
  ///
  /// In it, this message translates to:
  /// **'Non esiste nessun account con questa email: registrati prima di accedere con Google.'**
  String get registrazioneNecessariaMsg;

  /// No description provided for @identitaGoogleNonValida.
  ///
  /// In it, this message translates to:
  /// **'Identità Google non valida. Riprova.'**
  String get identitaGoogleNonValida;

  /// No description provided for @emailGoogleNonVerificata.
  ///
  /// In it, this message translates to:
  /// **'Email Google non verificata.'**
  String get emailGoogleNonVerificata;

  /// No description provided for @datiGoogleInsufficienti.
  ///
  /// In it, this message translates to:
  /// **'Dati Google insufficienti per accedere.'**
  String get datiGoogleInsufficienti;

  /// No description provided for @servizioEmailNonDisponibile.
  ///
  /// In it, this message translates to:
  /// **'Servizio email non disponibile. Riprova tra poco.'**
  String get servizioEmailNonDisponibile;

  /// No description provided for @resetPasswordTitolo.
  ///
  /// In it, this message translates to:
  /// **'Password dimenticata'**
  String get resetPasswordTitolo;

  /// No description provided for @resetPasswordCorpo.
  ///
  /// In it, this message translates to:
  /// **'Inserisci la tua email: se è registrata, riceverai un messaggio per reimpostare la password.'**
  String get resetPasswordCorpo;

  /// No description provided for @inviaEmailReset.
  ///
  /// In it, this message translates to:
  /// **'Invia email per reimpostare la password'**
  String get inviaEmailReset;

  /// No description provided for @messaggioGenericoReset.
  ///
  /// In it, this message translates to:
  /// **'Se l\'indirizzo è registrato, riceverai le istruzioni per reimpostare la password.'**
  String get messaggioGenericoReset;

  /// No description provided for @reimpostaPasswordTitolo.
  ///
  /// In it, this message translates to:
  /// **'Reimposta la password'**
  String get reimpostaPasswordTitolo;

  /// No description provided for @reimpostaPassword.
  ///
  /// In it, this message translates to:
  /// **'Reimposta password'**
  String get reimpostaPassword;

  /// No description provided for @nuovaPassword.
  ///
  /// In it, this message translates to:
  /// **'Nuova password'**
  String get nuovaPassword;

  /// No description provided for @passwordAttuale.
  ///
  /// In it, this message translates to:
  /// **'Password attuale'**
  String get passwordAttuale;

  /// No description provided for @cambiaPassword.
  ///
  /// In it, this message translates to:
  /// **'Cambia password'**
  String get cambiaPassword;

  /// No description provided for @vaiAlLogin.
  ///
  /// In it, this message translates to:
  /// **'Torna al login'**
  String get vaiAlLogin;

  /// No description provided for @resetConfermaSuccesso.
  ///
  /// In it, this message translates to:
  /// **'Password aggiornata. Accedi con la nuova password.'**
  String get resetConfermaSuccesso;

  /// No description provided for @nonAutenticato.
  ///
  /// In it, this message translates to:
  /// **'Sessione scaduta: accedi di nuovo.'**
  String get nonAutenticato;

  /// No description provided for @ruoloNonAutorizzato.
  ///
  /// In it, this message translates to:
  /// **'Ruolo non autorizzato per questa area.'**
  String get ruoloNonAutorizzato;

  /// No description provided for @emailNonModificabile.
  ///
  /// In it, this message translates to:
  /// **'L\'email non può essere modificata.'**
  String get emailNonModificabile;

  /// No description provided for @campoNonValido.
  ///
  /// In it, this message translates to:
  /// **'Valore non valido per questo campo.'**
  String get campoNonValido;

  /// No description provided for @esciDallAccount.
  ///
  /// In it, this message translates to:
  /// **'Esci dall\'account'**
  String get esciDallAccount;

  /// No description provided for @areaCittadinoTitolo.
  ///
  /// In it, this message translates to:
  /// **'La tua area'**
  String get areaCittadinoTitolo;

  /// No description provided for @telefono.
  ///
  /// In it, this message translates to:
  /// **'Telefono'**
  String get telefono;

  /// No description provided for @indirizzo.
  ///
  /// In it, this message translates to:
  /// **'Indirizzo'**
  String get indirizzo;

  /// No description provided for @foto.
  ///
  /// In it, this message translates to:
  /// **'Foto'**
  String get foto;

  /// No description provided for @fotoRiferimento.
  ///
  /// In it, this message translates to:
  /// **'Foto (link o percorso)'**
  String get fotoRiferimento;

  /// No description provided for @fotoAlt.
  ///
  /// In it, this message translates to:
  /// **'Foto del profilo'**
  String get fotoAlt;

  /// No description provided for @notificheOfferte.
  ///
  /// In it, this message translates to:
  /// **'Notifiche offerte'**
  String get notificheOfferte;

  /// No description provided for @notificheEmail.
  ///
  /// In it, this message translates to:
  /// **'Notifiche email'**
  String get notificheEmail;

  /// No description provided for @notificheSms.
  ///
  /// In it, this message translates to:
  /// **'Notifiche SMS'**
  String get notificheSms;

  /// No description provided for @salvaModifiche.
  ///
  /// In it, this message translates to:
  /// **'Salva modifiche'**
  String get salvaModifiche;

  /// No description provided for @ilTuoProfilo.
  ///
  /// In it, this message translates to:
  /// **'Il tuo profilo'**
  String get ilTuoProfilo;

  /// No description provided for @ilTuoAccount.
  ///
  /// In it, this message translates to:
  /// **'Il tuo account'**
  String get ilTuoAccount;

  /// No description provided for @profiloSalvato.
  ///
  /// In it, this message translates to:
  /// **'Profilo salvato.'**
  String get profiloSalvato;

  /// No description provided for @caricamentoProfilo.
  ///
  /// In it, this message translates to:
  /// **'Caricamento profilo…'**
  String get caricamentoProfilo;

  /// No description provided for @vaiAlProfilo.
  ///
  /// In it, this message translates to:
  /// **'Vai al profilo'**
  String get vaiAlProfilo;

  /// No description provided for @googlePasswordTitolo.
  ///
  /// In it, this message translates to:
  /// **'Crea la tua password locale'**
  String get googlePasswordTitolo;

  /// No description provided for @googlePasswordCorpo.
  ///
  /// In it, this message translates to:
  /// **'Per finire la registrazione con Google, crea una password locale per accedere anche con email e password.'**
  String get googlePasswordCorpo;

  /// No description provided for @creaAccountConGoogle.
  ///
  /// In it, this message translates to:
  /// **'Crea account con Google'**
  String get creaAccountConGoogle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
