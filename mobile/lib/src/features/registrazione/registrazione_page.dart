// US-02 / T-18: schermata di registrazione (MU-Fig.2) â€” nome, cognome, email,
// password e conferma. Successo: "controlla la tua email" con pulsante reinvio
// (collegato alla sheet nel T-19 tramite onReinvia).
import 'package:flutter/material.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/google/google_button.dart';
import 'package:qualit_mobile/src/features/google/google_sign_in_service.dart';
import 'package:qualit_mobile/src/features/messaggi_errore.dart';
import 'package:qualit_mobile/src/features/registrazione/registrazione_controller.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/theme/tokens.dart';

class RegistrazionePage extends StatefulWidget {
  const RegistrazionePage({
    super.key,
    required this.apiClient,
    this.controller,
    this.onReinvia,
    this.googleService,
  });

  final ApiClient apiClient;
  final RegistrazioneController? controller;

  /// Azione "Reinvia email" dalla schermata di successo (T-19), con l'email
  /// registrata; null = pulsante disabilitato.
  final ValueChanged<String>? onReinvia;

  /// Servizio Google Sign-In (T-20); null = pulsante Google nascosto.
  final GoogleSignInServizio? googleService;

  @override
  State<RegistrazionePage> createState() => _RegistrazionePageState();
}

class _RegistrazionePageState extends State<RegistrazionePage> {
  late final RegistrazioneController _controller =
      widget.controller ?? RegistrazioneController(widget.apiClient);
  final TextEditingController _nome = TextEditingController();
  final TextEditingController _cognome = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _conferma = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_aggiorna);
  }

  void _aggiorna() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_aggiorna);
    if (widget.controller == null) _controller.dispose();
    _nome.dispose();
    _cognome.dispose();
    _email.dispose();
    _password.dispose();
    _conferma.dispose();
    super.dispose();
  }

  Future<void> _invia() async {
    await _controller.invia(
      nome: _nome.text,
      cognome: _cognome.text,
      email: _email.text,
      password: _password.text,
      confermaPassword: _conferma.text,
    );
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
    final bool giaRegistrata = codice == 'EMAIL_GIA_REGISTRATA';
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
                    if (giaRegistrata) Text(l10n.emailGiaRegistrataAiuto),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _successo(AppLocalizations l10n) {
    final String emailMostrata =
        _controller.risposta?.email ?? _controller.emailInserita ?? '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(DesignToken.spazioL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.mark_email_read_outlined,
              size: 48,
              color: DesignToken.verde,
            ),
            const SizedBox(height: DesignToken.spazioM),
            Text(
              l10n.controllaEmailTitolo,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DesignToken.spazioS),
            Text(
              l10n.controllaEmailCorpo(emailMostrata),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DesignToken.spazioL),
            FilledButton(
              onPressed: widget.onReinvia == null
                  ? null
                  : () => widget.onReinvia!(emailMostrata),
              child: Text(l10n.reinviaEmail),
            ),
          ],
        ),
      ),
    );
  }

  Widget _form(AppLocalizations l10n) {
    final bool caricamento = _controller.inCaricamento;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _nome,
          decoration: InputDecoration(labelText: l10n.nome),
          textInputAction: TextInputAction.next,
        ),
        _campoErrore('nome', l10n),
        const SizedBox(height: DesignToken.spazioM),
        TextFormField(
          controller: _cognome,
          decoration: InputDecoration(labelText: l10n.cognome),
          textInputAction: TextInputAction.next,
        ),
        _campoErrore('cognome', l10n),
        const SizedBox(height: DesignToken.spazioM),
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
          textInputAction: TextInputAction.next,
        ),
        _campoErrore('password', l10n),
        const SizedBox(height: DesignToken.spazioM),
        TextFormField(
          controller: _conferma,
          decoration: InputDecoration(labelText: l10n.confermaPassword),
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _invia(),
        ),
        _campoErrore('confermaPassword', l10n),
        const SizedBox(height: DesignToken.spazioL),
        _banner(l10n),
        FilledButton(
          onPressed: caricamento ? null : _invia,
          child: caricamento
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: Colors.white),
                )
              : Text(l10n.registrati),
        ),
        if (widget.googleService != null) ...[
          const SizedBox(height: DesignToken.spazioM),
          GoogleButton(
            inCaricamento: _controller.caricamentoGoogle,
            onPressed: _controller.inCaricamento
                ? null
                : () => _controller.registraConGoogle(widget.googleService!),
          ),
        ],
        const SizedBox(height: DesignToken.spazioM),
        TextButton(onPressed: null, child: Text(l10n.haiGiaAccount)),
      ],
    );
  }

  // US-01 / T-11: dopo il sign-in Google chiede la password locale obbligatoria.
  Widget _formPasswordGoogle(AppLocalizations l10n) {
    final bool caricamento = _controller.inCaricamento;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.googlePasswordTitolo,
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: DesignToken.spazioS),
        Text(l10n.googlePasswordCorpo, textAlign: TextAlign.center),
        const SizedBox(height: DesignToken.spazioL),
        TextFormField(
          controller: _password,
          decoration: InputDecoration(labelText: l10n.password),
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.next,
        ),
        _campoErrore('password', l10n),
        const SizedBox(height: DesignToken.spazioM),
        TextFormField(
          controller: _conferma,
          decoration: InputDecoration(labelText: l10n.confermaPassword),
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _controller.confermaPasswordGoogle(
            password: _password.text,
            confermaPassword: _conferma.text,
          ),
        ),
        _campoErrore('confermaPassword', l10n),
        const SizedBox(height: DesignToken.spazioL),
        _banner(l10n),
        FilledButton(
          onPressed: caricamento
              ? null
              : () => _controller.confermaPasswordGoogle(
                  password: _password.text,
                  confermaPassword: _conferma.text,
                ),
          child: caricamento
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: Colors.white),
                )
              : Text(l10n.creaAccountConGoogle),
        ),
      ],
    );
  }

  Widget _successoGoogle(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.check_circle_outline,
          size: 48,
          color: DesignToken.verde,
        ),
        const SizedBox(height: DesignToken.spazioM),
        Text(
          l10n.googleSuccessoTitolo,
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: DesignToken.spazioS),
        Text(l10n.googleSuccessoCorpo, textAlign: TextAlign.center),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(DesignToken.spazioL),
          children: [
            const SizedBox(height: DesignToken.spazioL),
            Text(
              l10n.creaProfilo,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DesignToken.spazioXl),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(DesignToken.spazioL),
                child: _controller.stato == StatoRegistrazione.successo
                    ? _successo(l10n)
                    : _controller.stato == StatoRegistrazione.successoGoogle
                    ? _successoGoogle(l10n)
                    : _controller.stato ==
                          StatoRegistrazione.attendePasswordGoogle
                    ? _formPasswordGoogle(l10n)
                    : _form(l10n),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
