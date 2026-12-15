// US-02: entrypoint dell'app minima di registrazione (T-16..T-20).
// Tema e localizzazioni in QualitApp; la home e' la registrazione.
// Il deep link di verifica (cold start e background) arriva dal
// GestoreDeepLink (T-19) e apre la VerificaPage sopra la registrazione.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/api/api_config.dart';
import 'package:qualit_mobile/src/deeplink/deep_link_handler.dart';
import 'package:qualit_mobile/src/features/google/google_sign_in_service.dart';
import 'package:qualit_mobile/src/features/registrazione/registrazione_page.dart';
import 'package:qualit_mobile/src/features/verifica/reinvio_sheet.dart';
import 'package:qualit_mobile/src/features/verifica/verifica_page.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/theme/theme.dart';

void main() {
  final GestoreDeepLink gestore = GestoreDeepLink();
  final Future<String?> iniziale = gestore.tokenIniziale;
  runApp(QualitApp(tokenStream: gestore.tokenStream, tokenIniziale: iniziale));
}

class QualitApp extends StatelessWidget {
  const QualitApp({
    super.key,
    this.localeOverride,
    this.tokenStream,
    this.tokenIniziale,
  });

  /// Solo per i test: forza la locale senza cambiare quella di sistema.
  final Locale? localeOverride;

  /// Flusso token dai deep link a app aperta/in background (null nei test).
  final Stream<String>? tokenStream;

  /// Token dal cold start (null nei test).
  final Future<String?>? tokenIniziale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quali.T',
      theme: creaTema(),
      themeMode: ThemeMode.light,
      locale: localeOverride,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: _HomeApp(tokenStream: tokenStream, tokenIniziale: tokenIniziale),
    );
  }
}

class _HomeApp extends StatefulWidget {
  const _HomeApp({this.tokenStream, this.tokenIniziale});

  final Stream<String>? tokenStream;
  final Future<String?>? tokenIniziale;

  @override
  State<_HomeApp> createState() => _HomeAppState();
}

class _HomeAppState extends State<_HomeApp> {
  late final ApiClient _apiClient = ApiClient(baseUrl: apiBaseUrl());
  late final GoogleSignInServizio _google = GoogleSignInServizioReale();
  StreamSubscription<String>? _sottoscrizione;

  @override
  void initState() {
    super.initState();
    final Stream<String>? flusso = widget.tokenStream;
    if (flusso != null) {
      _sottoscrizione = flusso.listen(_vaiAVerifica);
    }
    final Future<String?>? iniziale = widget.tokenIniziale;
    if (iniziale != null) {
      iniziale.then((token) {
        if (token != null && mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _vaiAVerifica(token);
          });
        }
      });
    }
  }

  void _vaiAVerifica(String token) {
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VerificaPage(apiClient: _apiClient, token: token),
      ),
    );
  }

  @override
  void dispose() {
    _sottoscrizione?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RegistrazionePage(
      apiClient: _apiClient,
      googleService: _google,
      onReinvia: (email) => mostraReinvio(
        context,
        apiClient: _apiClient,
        emailIniziale: email,
      ),
    );
  }
}
