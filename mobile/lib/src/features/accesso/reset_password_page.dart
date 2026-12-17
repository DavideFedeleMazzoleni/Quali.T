// US-01 / T-10: pagine reset password cittadino (spec §6, §8.1).
// Richiesta: messaggio generico su 202 uniforme in ogni caso (S17).
// Conferma (da deep link qualit://reimposta-password): il token vive solo
// nel parametro del widget e nel body della POST, mai mostrato in UI (S24);
// a successo si torna al login senza auto-login (S18).
import 'package:flutter/material.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/accesso/reset_controller.dart';
import 'package:qualit_mobile/src/features/messaggi_errore.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/theme/tokens.dart';

class RichiestaResetPage extends StatefulWidget {
  const RichiestaResetPage({
    super.key,
    required this.apiClient,
    this.controller,
  });

  final ApiClient apiClient;
  final ResetController? controller;

  @override
  State<RichiestaResetPage> createState() => _RichiestaResetPageState();
}

class _RichiestaResetPageState extends State<RichiestaResetPage> {
  late final ResetController _controller =
      widget.controller ?? ResetController(widget.apiClient);
  final TextEditingController _email = TextEditingController();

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
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool caricamento = _controller.inCaricamentoRichiesta;
    final bool inviato = _controller.statoRichiesta == StatoReset.successo;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(DesignToken.spazioL),
          children: [
            const SizedBox(height: DesignToken.spazioL),
            Text(
              l10n.resetPasswordTitolo,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DesignToken.spazioXl),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(DesignToken.spazioL),
                child: inviato
                    ? Semantics(
                        liveRegion: true,
                        container: true,
                        child: Text(l10n.messaggioGenericoReset),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(l10n.resetPasswordCorpo),
                          const SizedBox(height: DesignToken.spazioM),
                          TextFormField(
                            controller: _email,
                            decoration: InputDecoration(labelText: l10n.email),
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            enableSuggestions: false,
                          ),
                          if (_controller.erroriCampi['email'] != null)
                            Padding(
                              padding: const EdgeInsets.only(
                                top: DesignToken.spazioXs,
                                left: DesignToken.spazioS,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  messaggioPerCodiceErrore(
                                    l10n,
                                    _controller.erroriCampi['email']!,
                                  ),
                                  style: const TextStyle(
                                    color: DesignToken.erroreTesto,
                                  ),
                                ),
                              ),
                            ),
                          if (_controller.codiceErroreGenerale != null) ...[
                            const SizedBox(height: DesignToken.spazioS),
                            Semantics(
                              liveRegion: true,
                              container: true,
                              child: Text(
                                messaggioPerCodiceErrore(
                                  l10n,
                                  _controller.codiceErroreGenerale!,
                                ),
                                style: const TextStyle(
                                  color: DesignToken.erroreTesto,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: DesignToken.spazioL),
                          FilledButton(
                            onPressed: caricamento
                                ? null
                                : () => _controller.richiedi(_email.text),
                            child: caricamento
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(l10n.inviaEmailReset),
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

class ReimpostaPasswordPage extends StatefulWidget {
  const ReimpostaPasswordPage({
    super.key,
    required this.apiClient,
    required this.token,
    this.controller,
    this.onSuccesso,
  });

  final ApiClient apiClient;

  /// Token di reset dal deep link. Non viene mai renderizzato in UI.
  final String token;
  final ResetController? controller;

  /// US-01 / F-15: invocato solo dal pulsante esplicito "Torna al login"
  /// mostrato dopo la conferma riuscita (nessun auto-login, S18). Se null,
  /// il pulsante fa un semplice pop della pagina.
  final VoidCallback? onSuccesso;

  @override
  State<ReimpostaPasswordPage> createState() => _ReimpostaPasswordPageState();
}

class _ReimpostaPasswordPageState extends State<ReimpostaPasswordPage> {
  late final ResetController _controller =
      widget.controller ?? ResetController(widget.apiClient);
  final TextEditingController _nuova = TextEditingController();
  final TextEditingController _conferma = TextEditingController();
  @override
  void initState() {
    super.initState();
    _controller.addListener(_aggiorna);
  }

  void _aggiorna() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_aggiorna);
    if (widget.controller == null) _controller.dispose();
    _nuova.dispose();
    _conferma.dispose();
    super.dispose();
  }

  Widget _campoErrore(String campo, AppLocalizations l10n) {
    final String? codice = _controller.erroriCampi[campo];
    if (codice == null) return const SizedBox.shrink();
    return Padding(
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool caricamento = _controller.inCaricamentoConferma;
    final bool successo = _controller.statoConferma == StatoReset.successo;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(DesignToken.spazioL),
          children: [
            const SizedBox(height: DesignToken.spazioL),
            Text(
              l10n.reimpostaPasswordTitolo,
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
                    if (successo) ...[
                      // US-01 / F-15: a conferma riuscita l'utente vede
                      // l'esito e torna al login con un'azione esplicita.
                      Semantics(
                        liveRegion: true,
                        container: true,
                        child: Text(l10n.resetConfermaSuccesso),
                      ),
                      const SizedBox(height: DesignToken.spazioL),
                      FilledButton(
                        onPressed: () {
                          if (widget.onSuccesso != null) {
                            widget.onSuccesso!.call();
                          } else if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          }
                        },
                        child: Text(l10n.vaiAlLogin),
                      ),
                    ] else ...[
                      TextFormField(
                        controller: _nuova,
                        decoration: InputDecoration(
                          labelText: l10n.nuovaPassword,
                        ),
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.next,
                      ),
                      _campoErrore('nuovaPassword', l10n),
                      const SizedBox(height: DesignToken.spazioM),
                      TextFormField(
                        controller: _conferma,
                        decoration: InputDecoration(
                          labelText: l10n.confermaPassword,
                        ),
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.done,
                      ),
                      _campoErrore('confermaPassword', l10n),
                      if (_controller.codiceErroreConferma != null) ...[
                        const SizedBox(height: DesignToken.spazioS),
                        Semantics(
                          liveRegion: true,
                          container: true,
                          child: Text(
                            messaggioPerCodiceErrore(
                              l10n,
                              _controller.codiceErroreConferma!,
                            ),
                            style: const TextStyle(
                              color: DesignToken.erroreTesto,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: DesignToken.spazioL),
                      FilledButton(
                        onPressed: caricamento
                            ? null
                            : () => _controller.conferma(
                                token: widget.token,
                                nuovaPassword: _nuova.text,
                                confermaPassword: _conferma.text,
                              ),
                        child: caricamento
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              )
                            : Text(l10n.reimpostaPassword),
                      ),
                    ],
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
