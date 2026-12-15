// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Quali.T';

  @override
  String get creaProfilo => 'Create your profile';

  @override
  String get nome => 'First name';

  @override
  String get cognome => 'Last name';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get confermaPassword => 'Confirm password';

  @override
  String get registrati => 'Sign up';

  @override
  String get haiGiaAccount => 'Already have an account?';

  @override
  String get campoObbligatorio => 'Required field';

  @override
  String get nomeNonValido => 'Invalid first name';

  @override
  String get cognomeNonValido => 'Invalid last name';

  @override
  String get emailNonValida => 'Enter a valid email address';

  @override
  String get passwordNonValida => 'Password must be 8 to 128 characters long';

  @override
  String get passwordComune =>
      'This password is too common, please choose another';

  @override
  String get confermaDiversa => 'Passwords do not match';

  @override
  String get emailGiaRegistrata => 'This email is already registered';

  @override
  String get emailGiaRegistrataAiuto =>
      'Try signing in or recover your password.';

  @override
  String get controllaEmailTitolo => 'Check your email';

  @override
  String controllaEmailCorpo(String email) {
    return 'We sent a verification link to $email. Open it to activate your account.';
  }

  @override
  String get reinviaEmail => 'Resend email';

  @override
  String get verificaInCorso => 'Verifying…';

  @override
  String get verificaSuccessoTitolo => 'Email confirmed';

  @override
  String get verificaSuccessoCorpo =>
      'Your account is active. You can now sign in.';

  @override
  String get linkNonValidoTitolo => 'Link invalid or expired';

  @override
  String get linkNonValidoCorpo =>
      'This link no longer works: it may have expired or already been used.';

  @override
  String get richiediNuovoLink => 'Request a new link';

  @override
  String get erroreRete =>
      'Connection problem. Check your network and try again.';

  @override
  String get richiestaScaduta => 'The request took too long. Please try again.';

  @override
  String get riprova => 'Try again';

  @override
  String get reinvioTitolo => 'Resend verification link';

  @override
  String get reinvioCorpo =>
      'Enter the email you signed up with: we will send you a new confirmation link.';

  @override
  String get inviaReinvio => 'Send new link';

  @override
  String get messaggioGenericoReinvio =>
      'If the address is registered and not yet verified, you will receive a new email.';

  @override
  String attesaSecondi(int secondi) {
    return 'Wait another $secondi seconds before trying again';
  }

  @override
  String get troppeRichieste => 'Too many requests: please try again later.';

  @override
  String get googleRegistrati => 'Sign up with Google';

  @override
  String get googleImpossibile =>
      'Could not complete Google sign-up. Please try again.';

  @override
  String get accountGiaEsistente =>
      'An account with this email already exists. Sign in instead.';

  @override
  String get servizioGoogleNonDisponibile =>
      'Google service unavailable. Please try again soon.';

  @override
  String get googleSuccessoTitolo => 'Account active';

  @override
  String get googleSuccessoCorpo =>
      'Your email is already verified through Google. You can now sign in.';

  @override
  String get erroreGenerico =>
      'An unexpected error occurred. Please try again.';
}
