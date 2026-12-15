// US-02 / T-19: esito della verifica email (deep link o token manuale).
// Stati: in corso, successo, link non valido (con azione reinvio), errore.
import 'package:flutter/material.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/messaggi_errore.dart';
import 'package:qualit_mobile/src/features/verifica/reinvio_sheet.dart';
import 'package:qualit_mobile/src/features/verifica/verifica_controller.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/theme/tokens.dart';

class VerificaPage extends StatefulWidget {
  const VerificaPage({super.key, required this.apiClient, this.token});

  final ApiClient apiClient;

  /// Token estratto dal deep link; null = link malformato (nessuna chiamata).
  final String? token;

  @override
  State<VerificaPage> createState() => _VerificaPageState();
}

class _VerificaPageState extends State<VerificaPage> {
  late final VerificaController _controller =
      VerificaController(widget.apiClient);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_aggiorna);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final String? token = widget.token;
      if (token == null) {
        _controller.senzaToken();
      } else {
        _controller.verifica(token);
      }
    });
  }

  void _aggiorna() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_aggiorna);
    _controller.dispose();
    super.dispose();
  }

  Widget _corpo(AppLocalizations l10n) {
    return switch (_controller.stato) {
      StatoVerifica.inCorso => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: DesignToken.verdeScuro),
            const SizedBox(height: DesignToken.spazioM),
            Text(l10n.verificaInCorso),
          ],
        ),
      StatoVerifica.successo => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_outline,
              size: 56,
              color: DesignToken.verde,
            ),
            const SizedBox(height: DesignToken.spazioM),
            Text(
              l10n.verificaSuccessoTitolo,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DesignToken.spazioS),
            Text(l10n.verificaSuccessoCorpo, textAlign: TextAlign.center),
          ],
        ),
      StatoVerifica.linkNonValido => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.error_outline,
              size: 56,
              color: DesignToken.arancio,
            ),
            const SizedBox(height: DesignToken.spazioM),
            Text(
              l10n.linkNonValidoTitolo,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DesignToken.spazioS),
            Text(l10n.linkNonValidoCorpo, textAlign: TextAlign.center),
            const SizedBox(height: DesignToken.spazioL),
            FilledButton(
              onPressed: () => mostraReinvio(
                context,
                apiClient: widget.apiClient,
              ),
              child: Text(l10n.richiediNuovoLink),
            ),
          ],
        ),
      StatoVerifica.errore => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              container: true,
              child: Text(
                messaggioPerCodiceErrore(
                  l10n,
                  _controller.codiceErrore ?? 'ERRORE_INTERNO',
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: DesignToken.spazioL),
            FilledButton(
              onPressed: widget.token == null
                  ? null
                  : () => _controller.verifica(widget.token!),
              child: Text(l10n.riprova),
            ),
          ],
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(DesignToken.spazioL),
            child: Semantics(
              liveRegion: true,
              container: true,
              child: _corpo(l10n),
            ),
          ),
        ),
      ),
    );
  }
}
