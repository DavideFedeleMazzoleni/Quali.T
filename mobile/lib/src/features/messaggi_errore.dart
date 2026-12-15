// US-02 / T-18: mappa codice errore (backend o locale) -> testo localizzato.
// Il campo `codice` e' stabile e indipendente dalla lingua (CH-ACC-11).
import 'package:qualit_mobile/src/l10n/app_localizations.dart';

String messaggioPerCodiceErrore(AppLocalizations l10n, String codice) {
  return switch (codice) {
    'CAMPO_OBBLIGATORIO' => l10n.campoObbligatorio,
    'NOME_NON_VALIDO' => l10n.nomeNonValido,
    'COGNOME_NON_VALIDO' => l10n.cognomeNonValido,
    'EMAIL_NON_VALIDA' => l10n.emailNonValida,
    'PASSWORD_NON_VALIDA' => l10n.passwordNonValida,
    'PASSWORD_COMUNE' => l10n.passwordComune,
    'CONFERMA_DIVERSA' => l10n.confermaDiversa,
    'EMAIL_GIA_REGISTRATA' => l10n.emailGiaRegistrata,
    'ACCOUNT_GIA_ESISTENTE' => l10n.accountGiaEsistente,
    'LINK_NON_VALIDO' => l10n.linkNonValidoCorpo,
    'TOKEN_OBBLIGATORIO' => l10n.linkNonValidoCorpo,
    'TROPPE_RICHIESTE' => l10n.troppeRichieste,
    'TIMEOUT' => l10n.richiestaScaduta,
    'ERRORE_RETE' => l10n.erroreRete,
    'GOOGLE_IMPOSSIBILE' => l10n.googleImpossibile,
    'SERVIZIO_GOOGLE_NON_DISPONIBILE' => l10n.servizioGoogleNonDisponibile,
    'SERVIZIO_NON_DISPONIBILE' ||
    'SERVIZIO_EMAIL_NON_DISPONIBILE' =>
      l10n.servizioGoogleNonDisponibile,
    _ => l10n.erroreGenerico,
  };
}
