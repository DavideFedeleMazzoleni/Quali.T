// US-02 / T-16: entrypoint app minima di registrazione.
// La schermata vera e' RegistrazionePage (T-18); qui QualitApp monta tema e
// localizzazioni. Il deep link iniziale e' gestito dal T-19 tramite
// `tokenStream` iniettato.
import 'package:flutter/material.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/api/api_config.dart';
import 'package:qualit_mobile/src/features/registrazione/registrazione_page.dart';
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

/// Home dell'app minima: la registrazione (T-18). Il pulsante Google arriva
/// nel T-20 e il reinvio dalla schermata di successo nel T-19.
class _PaginaIniziale extends StatefulWidget {
  const _PaginaIniziale();

  @override
  State<_PaginaIniziale> createState() => _PaginaInizialeState();
}

class _PaginaInizialeState extends State<_PaginaIniziale> {
  late final ApiClient _apiClient = ApiClient(baseUrl: apiBaseUrl());

  @override
  Widget build(BuildContext context) {
    return RegistrazionePage(apiClient: _apiClient);
  }
}
