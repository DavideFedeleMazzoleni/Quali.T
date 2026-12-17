// US-01 / T-10: cambio password autenticato (spec §8.1, collocata nel
// profilo in T-11). A successo il token salvato e' sostituito immediatamente
// con la nuova sessione restituita (S13): nessun re-login.
import 'package:flutter/material.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/accesso/cambio_password_controller.dart';
import 'package:qualit_mobile/src/features/messaggi_errore.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/models/accesso.dart';
import 'package:qualit_mobile/src/theme/tokens.dart';

class CambioPasswordPage extends StatefulWidget {
  const CambioPasswordPage({
    super.key,
    required this.apiClient,
    required this.token,
    this.controller,
    this.onNuovaSessione,
  });

  final ApiClient apiClient;

  /// Token di sessione corrente (JWT cittadino).
  final String token;
  final CambioPasswordController? controller;

  /// Chiamata a successo con la nuova SessioneResponse, per sostituire il
  /// token salvato dal chiamante.
  final ValueChanged<Sessione>? onNuovaSessione;

  @override
  State<CambioPasswordPage> createState() => _CambioPasswordPageState();
}

class _CambioPasswordPageState extends State<CambioPasswordPage> {
  late final CambioPasswordController _controller =
      widget.controller ??
      CambioPasswordController(widget.apiClient, token: widget.token);
  final TextEditingController _attuale = TextEditingController();
  final TextEditingController _nuova = TextEditingController();
  final TextEditingController _conferma = TextEditingController();
  bool _notificato = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_aggiorna);
  }

  void _aggiorna() {
    if (!mounted) return;
    setState(() {});
    if (_controller.stato == StatoCambio.successo &&
        !_notificato &&
        _controller.sessione != null) {
      _notificato = true;
      widget.onNuovaSessione?.call(_controller.sessione!);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_aggiorna);
    if (widget.controller == null) _controller.dispose();
    _attuale.dispose();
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
    final bool caricamento = _controller.inCaricamento;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(DesignToken.spazioL),
          children: [
            const SizedBox(height: DesignToken.spazioL),
            Text(
              l10n.cambiaPassword,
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
                      controller: _attuale,
                      decoration: InputDecoration(
                        labelText: l10n.passwordAttuale,
                      ),
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.next,
                    ),
                    _campoErrore('passwordAttuale', l10n),
                    const SizedBox(height: DesignToken.spazioM),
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
                          : () => _controller.cambia(
                              passwordAttuale: _attuale.text,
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
                          : Text(l10n.cambiaPassword),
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
