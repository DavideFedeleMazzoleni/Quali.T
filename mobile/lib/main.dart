// US-02 + US-01 / T-10: entrypoint. Senza sessione mostra il login cittadino
// (MU-Fig.3); a login riuscito l'area cittadino (profilo in T-11). I deep
// link di verifica (US-02) e di reset password (US-01) aprono la pagina
// dedicata sopra la home, dal cold start e a app in background.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/api/api_config.dart';
import 'package:qualit_mobile/src/deeplink/deep_link_handler.dart';
import 'package:qualit_mobile/src/features/accesso/cambio_password_page.dart';
import 'package:qualit_mobile/src/features/accesso/login_page.dart';
import 'package:qualit_mobile/src/features/accesso/reset_password_page.dart';
import 'package:qualit_mobile/src/features/google/google_sign_in_service.dart';
import 'package:qualit_mobile/src/features/profilo/profilo_page.dart';
import 'package:qualit_mobile/src/features/registrazione/registrazione_page.dart';
import 'package:qualit_mobile/src/features/verifica/reinvio_sheet.dart';
import 'package:qualit_mobile/src/features/verifica/verifica_page.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/models/accesso.dart';
import 'package:qualit_mobile/src/theme/theme.dart';
import 'package:qualit_mobile/src/theme/tokens.dart';

void main() {
  final GestoreDeepLink gestore = GestoreDeepLink();
  runApp(
    QualitApp(
      linkStream: gestore.linkStream,
      linkIniziale: gestore.linkIniziale,
    ),
  );
}

class QualitApp extends StatelessWidget {
  const QualitApp({
    super.key,
    this.localeOverride,
    this.tokenStream,
    this.tokenIniziale,
    this.linkStream,
    this.linkIniziale,
  });

  /// Solo per i test: forza la locale senza cambiare quella di sistema.
  final Locale? localeOverride;

  /// Flusso token di verifica dai deep link (compatibilita' US-02).
  final Stream<String>? tokenStream;

  /// Token di verifica dal cold start (compatibilita' US-02).
  final Future<String?>? tokenIniziale;

  /// Flusso unificato verifica/reset (US-01).
  final Stream<LinkInArrivo>? linkStream;

  /// Link unificato dal cold start (US-01).
  final Future<LinkInArrivo?>? linkIniziale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quali.T',
      theme: creaTema(),
      themeMode: ThemeMode.light,
      locale: localeOverride,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: _HomeApp(
        tokenStream: tokenStream,
        tokenIniziale: tokenIniziale,
        linkStream: linkStream,
        linkIniziale: linkIniziale,
      ),
    );
  }
}

class _HomeApp extends StatefulWidget {
  const _HomeApp({
    this.tokenStream,
    this.tokenIniziale,
    this.linkStream,
    this.linkIniziale,
  });

  final Stream<String>? tokenStream;
  final Future<String?>? tokenIniziale;
  final Stream<LinkInArrivo>? linkStream;
  final Future<LinkInArrivo?>? linkIniziale;

  @override
  State<_HomeApp> createState() => _HomeAppState();
}

class _HomeAppState extends State<_HomeApp> {
  late final ApiClient _apiClient = ApiClient(baseUrl: apiBaseUrl());
  late final GoogleSignInServizio _google = GoogleSignInServizioReale();
  StreamSubscription<String>? _sottoscrizioneToken;
  StreamSubscription<LinkInArrivo>? _sottoscrizioneLink;
  Sessione? _sessione;

  @override
  void initState() {
    super.initState();
    final Stream<String>? flussoToken = widget.tokenStream;
    if (flussoToken != null) {
      _sottoscrizioneToken = flussoToken.listen(
        (token) =>
            _vaiA(LinkInArrivo(tipo: TipoLink.verificaEmail, token: token)),
      );
    }
    final Future<String?>? inizialeToken = widget.tokenIniziale;
    if (inizialeToken != null) {
      inizialeToken.then((token) {
        if (token != null && mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _vaiA(LinkInArrivo(tipo: TipoLink.verificaEmail, token: token));
            }
          });
        }
      });
    }
    final Stream<LinkInArrivo>? flussoLink = widget.linkStream;
    if (flussoLink != null) {
      _sottoscrizioneLink = flussoLink.listen(_vaiA);
    }
    final Future<LinkInArrivo?>? inizialeLink = widget.linkIniziale;
    if (inizialeLink != null) {
      inizialeLink.then((link) {
        if (link != null && mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _vaiA(link);
          });
        }
      });
    }
  }

  void _vaiA(LinkInArrivo link) {
    if (!mounted) return;
    final Widget pagina = switch (link.tipo) {
      TipoLink.verificaEmail => VerificaPage(
        apiClient: _apiClient,
        token: link.token,
      ),
      TipoLink.reimpostaPassword => ReimpostaPasswordPage(
        apiClient: _apiClient,
        token: link.token,
        onSuccesso: () => Navigator.of(context).pop(),
      ),
    };
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => pagina));
  }

  void _vaiARegistrazione() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RegistrazionePage(
          apiClient: _apiClient,
          googleService: _google,
          onReinvia: (email) => mostraReinvio(
            context,
            apiClient: _apiClient,
            emailIniziale: email,
          ),
        ),
      ),
    );
  }

  void _vaiAReset() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RichiestaResetPage(apiClient: _apiClient),
      ),
    );
  }

  void _vaiAProfilo() {
    final Sessione? sessione = _sessione;
    if (sessione == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfiloPage(
          apiClient: _apiClient,
          token: sessione.token,
          onEsci: () {
            if (mounted) setState(() => _sessione = null);
            Navigator.of(context).pop();
          },
          onNuovaSessione: (nuova) {
            if (mounted) setState(() => _sessione = nuova);
          },
        ),
      ),
    );
  }

  void _vaiACambioPassword() {
    final Sessione? sessione = _sessione;
    if (sessione == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CambioPasswordPage(
          apiClient: _apiClient,
          token: sessione.token,
          onNuovaSessione: (nuova) {
            // Sostituzione immediata del token salvato (S13).
            if (mounted) setState(() => _sessione = nuova);
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _sottoscrizioneToken?.cancel();
    _sottoscrizioneLink?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Sessione? sessione = _sessione;
    if (sessione == null) {
      return LoginPage(
        apiClient: _apiClient,
        googleService: _google,
        onAccessoRiuscito: (s) {
          if (mounted) setState(() => _sessione = s);
        },
        onReinviaVerifica: (email) =>
            mostraReinvio(context, apiClient: _apiClient, emailIniziale: email),
        onVaiRegistrazione: _vaiARegistrazione,
        onPasswordDimenticata: _vaiAReset,
      );
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(DesignToken.spazioL),
          children: [
            const SizedBox(height: DesignToken.spazioL),
            Text(
              l10n.areaCittadinoTitolo,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DesignToken.spazioS),
            Text(sessione.email, textAlign: TextAlign.center),
            const SizedBox(height: DesignToken.spazioXl),
            FilledButton(
              onPressed: _vaiAProfilo,
              child: Text(l10n.vaiAlProfilo),
            ),
            const SizedBox(height: DesignToken.spazioM),
            OutlinedButton(
              onPressed: _vaiACambioPassword,
              child: Text(l10n.cambiaPassword),
            ),
            const SizedBox(height: DesignToken.spazioM),
            OutlinedButton(
              onPressed: () {
                if (mounted) setState(() => _sessione = null);
              },
              child: Text(l10n.esciDallAccount),
            ),
          ],
        ),
      ),
    );
  }
}
