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

  @override
  String get accediTitolo => 'Sign in to your account';

  @override
  String get accedi => 'Sign in';

  @override
  String get accediConGoogle => 'Sign in with Google';

  @override
  String get nonHaiAccount => 'No account yet?';

  @override
  String get passwordDimenticata => 'Forgot password?';

  @override
  String get credenzialiNonValide =>
      'Invalid email or password. Please try again.';

  @override
  String get emailNonConfermataMsg =>
      'Confirm your email before signing in: open the link you received or resend it.';

  @override
  String get accountSospesoMsg =>
      'Your account is suspended. You cannot sign in.';

  @override
  String get registrazioneNecessariaMsg =>
      'No account exists with this email: sign up before signing in with Google.';

  @override
  String get identitaGoogleNonValida =>
      'Invalid Google identity. Please try again.';

  @override
  String get emailGoogleNonVerificata => 'Google email not verified.';

  @override
  String get datiGoogleInsufficienti => 'Insufficient Google data to sign in.';

  @override
  String get servizioEmailNonDisponibile =>
      'Email service unavailable. Please try again soon.';

  @override
  String get resetPasswordTitolo => 'Forgot password';

  @override
  String get resetPasswordCorpo =>
      'Enter your email: if it is registered, you will receive a message to reset your password.';

  @override
  String get inviaEmailReset => 'Send password reset email';

  @override
  String get messaggioGenericoReset =>
      'If the address is registered, you will receive instructions to reset your password.';

  @override
  String get reimpostaPasswordTitolo => 'Reset your password';

  @override
  String get reimpostaPassword => 'Reset password';

  @override
  String get nuovaPassword => 'New password';

  @override
  String get passwordAttuale => 'Current password';

  @override
  String get cambiaPassword => 'Change password';

  @override
  String get vaiAlLogin => 'Back to sign in';

  @override
  String get resetConfermaSuccesso =>
      'Password updated. Sign in with your new password.';

  @override
  String get nonAutenticato => 'Session expired: sign in again.';

  @override
  String get ruoloNonAutorizzato => 'Role not authorised for this area.';

  @override
  String get emailNonModificabile => 'Email cannot be changed.';

  @override
  String get campoNonValido => 'Invalid value for this field.';

  @override
  String get esciDallAccount => 'Sign out';

  @override
  String get areaCittadinoTitolo => 'Your area';

  @override
  String get telefono => 'Phone';

  @override
  String get indirizzo => 'Address';

  @override
  String get foto => 'Photo';

  @override
  String get fotoRiferimento => 'Photo (link or path)';

  @override
  String get fotoAlt => 'Profile photo';

  @override
  String get notificheOfferte => 'Offer notifications';

  @override
  String get notificheEmail => 'Email notifications';

  @override
  String get notificheSms => 'SMS notifications';

  @override
  String get salvaModifiche => 'Save changes';

  @override
  String get ilTuoProfilo => 'Your profile';

  @override
  String get ilTuoAccount => 'Your account';

  @override
  String get profiloSalvato => 'Profile saved.';

  @override
  String get caricamentoProfilo => 'Loading profile…';

  @override
  String get vaiAlProfilo => 'Go to your profile';

  @override
  String get googlePasswordTitolo => 'Create your local password';

  @override
  String get googlePasswordCorpo =>
      'To finish signing up with Google, create a local password to also sign in with email and password.';

  @override
  String get creaAccountConGoogle => 'Create account with Google';
}
