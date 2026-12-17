// US-01 / T-10: schermata di login cittadino (MU-Fig.3, spec §8.1).
// Email/password e pulsante Google di LOGIN (distinto dalla registrazione).
// Su EMAIL_NON_CONFERMATA mostra l'azione di reinvio verifica US-02; su
// REGISTRAZIONE_NECESSARIA la CTA alla registrazione; 401/sospeso hanno
// testi dedicati senza rivelare altro (§3).
import 'package:flutter/material.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/accesso/login_controller.dart';
import 'package:qualit_mobile/src/features/google/google_button.dart';
import 'package:qualit_mobile/src/features/google/google_sign_in_service.dart';
import 'package:qualit_mobile/src/features/messaggi_errore.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/models/accesso.dart';
import 'package:qualit_mobile/src/theme/tokens.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.apiClient,
    this.controller,
    this.googleService,
    this.onAccessoRiuscito,
    this.onReinviaVerifica,
    this.onVaiRegistrazione,
    this.onPasswordDimenticata,
  });

  final ApiClient apiClient;
  final LoginController? controller;
  final GoogleSignInServizio? googleService;
  final ValueChanged<Sessione>? onAccessoRiuscito;
  final ValueChanged<String>? onReinviaVerifica;
  final VoidCallback? onVaiRegistrazione;
  final VoidCallback? onPasswordDimenticata;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final LoginController _controller =
      widget.controller ?? LoginController(widget.apiClient);
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _notificatoSuccesso = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_aggiorna);
  }

  void _aggiorna() {
    if (!mounted) return;
    setState(() {});
    if (_controller.stato == StatoLogin.successo &&
        !_notificatoSuccesso &&
        _controller.sessione != null) {
      _notificatoSuccesso = true;
      widget.onAccessoRiuscito?.call(_controller.sessione!);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_aggiorna);
    if (widget.controller == null) _controller.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Widget _campoErrore(String campo, AppLocalizations l10n) {
    final String? codice = _controller.erroriCampi[campo];
    if (codice == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      container: true,
      child: Padding(
        padding: const EdgeInsets.only(
          top: DesignToken.spazioXs,
          left: DesignToken.spazioS,
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            messaggioPerCodiceErrore(l10n, codice),
            style: const TextStyle(color: DesignToken.erroreTesto),
          ),
        ),
      ),
    );
  }

  Widget _banner(AppLocalizations l10n) {
    final String? codice = _controller.codiceErroreGenerale;
    if (codice == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      container: true,
      child: Card(
        color: const Color(0xFFFBEFE9),
        child: Padding(
          padding: const EdgeInsets.all(DesignToken.spazioM),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline, color: DesignToken.arancio),
              const SizedBox(width: DesignToken.spazioS),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      messaggioPerCodiceErrore(l10n, codice),
                      style: const TextStyle(
                        color: DesignToken.erroreTesto,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_controller.mostraReinvioVerifica &&
                        widget.onReinviaVerifica != null) ...[
                      const SizedBox(height: DesignToken.spazioS),
                      TextButton(
                        onPressed: () => widget.onReinviaVerifica!(
                          _controller.emailInserita ?? _email.text.trim(),
                        ),
                        child: Text(l10n.reinviaEmail),
                      ),
                    ],
                    if (_controller.mostraRegistrazione &&
                        widget.onVaiRegistrazione != null) ...[
                      const SizedBox(height: DesignToken.spazioS),
                      TextButton(
                        onPressed: widget.onVaiRegistrazione,
                        child: Text(l10n.registrati),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool caricamento = _controller.inCaricamento;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(DesignToken.spazioL),
          children: [
            const SizedBox(height: DesignToken.spazioL),
            Text(
              l10n.accediTitolo,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DesignToken.spazioXl),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(DesignToken.spazioL),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _email,
                      decoration: InputDecoration(labelText: l10n.email),
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.next,
                    ),
                    _campoErrore('email', l10n),
                    const SizedBox(height: DesignToken.spazioM),
                    TextFormField(
                      controller: _password,
                      decoration: InputDecoration(labelText: l10n.password),
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _controller.accedi(
                        email: _email.text,
                        password: _password.text,
                      ),
                    ),
                    _campoErrore('password', l10n),
                    const SizedBox(height: DesignToken.spazioL),
                    _banner(l10n),
                    FilledButton(
                      onPressed: caricamento
                          ? null
                          : () => _controller.accedi(
                              email: _email.text,
                              password: _password.text,
                            ),
                      child: caricamento
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            )
                          : Text(l10n.accedi),
                    ),
                    if (widget.googleService != null) ...[
                      const SizedBox(height: DesignToken.spazioM),
                      GoogleButton(
                        etichetta: l10n.accediConGoogle,
                        inCaricamento: caricamento,
                        onPressed: caricamento
                            ? null
                            : () => _controller.accediConGoogle(
                                widget.googleService!,
                              ),
                      ),
                    ],
                    const SizedBox(height: DesignToken.spazioM),
                    TextButton(
                      onPressed: widget.onPasswordDimenticata,
                      child: Text(l10n.passwordDimenticata),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(l10n.nonHaiAccount),
                        TextButton(
                          onPressed: widget.onVaiRegistrazione,
                          child: Text(l10n.registrati),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
