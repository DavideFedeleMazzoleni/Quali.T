// US-02 / T-16: entrypoint app minima di registrazione.
// La schermata vera e' RegistrazionePage (T-18); qui QualitApp monta tema e
// localizzazioni. Il deep link iniziale e' gestito dal T-19 tramite
// `tokenStream` iniettato.
import 'package:flutter/material.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/theme/theme.dart';

void main() {
  runApp(const QualitApp());
}

class QualitApp extends StatelessWidget {
  const QualitApp({super.key, this.localeOverride});

  /// Solo per i test: forza la locale senza cambiare quella di sistema.
  final Locale? localeOverride;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quali.T',
      theme: creaTema(),
      themeMode: ThemeMode.light,
      locale: localeOverride,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const _PaginaIniziale(),
    );
  }
}

/// Segnaposto del T-16: sostituita da RegistrazionePage nel T-18.
class _PaginaIniziale extends StatelessWidget {
  const _PaginaIniziale();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Text(l10n.creaProfilo, style: Theme.of(context).textTheme.titleLarge),
      ),
    );
  }
}
