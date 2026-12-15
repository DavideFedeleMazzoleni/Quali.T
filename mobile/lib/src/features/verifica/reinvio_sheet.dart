// US-02 / T-19: sheet di reinvio del link di verifica.
// Dopo l'invio mostra SEMPRE lo stesso messaggio generico (202 lato server):
// la UI non rivela se l'email e' nota. Su 429 parte un countdown di 60 s.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/messaggi_errore.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/theme/tokens.dart';

class ReinvioSheet extends StatefulWidget {
  const ReinvioSheet({super.key, required this.apiClient, this.emailIniziale});

  final ApiClient apiClient;
  final String? emailIniziale;

  @override
  State<ReinvioSheet> createState() => _ReinvioSheetState();
}

class _ReinvioSheetState extends State<ReinvioSheet> {
  late final TextEditingController _email =
      TextEditingController(text: widget.emailIniziale ?? '');
  bool _inInvio = false;
  bool _inviato = false;
  String? _codiceErroreCampo;
  String? _codiceErroreGenerale;
  int _secondiAttesa = 0;
  Timer? _timerCountdown;

  static final RegExp _regexEmail = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void dispose() {
    _timerCountdown?.cancel();
    _email.dispose();
    super.dispose();
  }

  void _avviaCountdown() {
    _timerCountdown?.cancel();
    setState(() => _secondiAttesa = 60);
    _timerCountdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _secondiAttesa--;
        if (_secondiAttesa <= 0) timer.cancel();
      });
    });
  }

  Future<void> _invia() async {
    if (_inInvio || _secondiAttesa > 0) return;
    final String email = _email.text.trim();
    setState(() {
      _codiceErroreCampo = null;
      _codiceErroreGenerale = null;
    });
    if (!_regexEmail.hasMatch(email)) {
      setState(() => _codiceErroreCampo = 'EMAIL_NON_VALIDA');
      return;
    }
    setState(() => _inInvio = true);
    try {
      await widget.apiClient.reinvioVerifica(email);
      setState(() => _inviato = true);
    } on ApiException catch (e) {
      if (e.codice == 'TROPPE_RICHIESTE') {
        _codiceErroreGenerale = e.codice;
        _avviaCountdown();
      } else if (e.codice == 'EMAIL_NON_VALIDA') {
        _codiceErroreCampo = e.codice;
      } else {
        setState(() => _codiceErroreGenerale = e.codice);
      }
    } catch (_) {
      setState(() => _codiceErroreGenerale = 'ERRORE_INTERNO');
    } finally {
      if (mounted) setState(() => _inInvio = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (_inviato) {
      return Padding(
        padding: const EdgeInsets.all(DesignToken.spazioL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              container: true,
              child: Text(
                l10n.messaggioGenericoReinvio,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(DesignToken.spazioL),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.reinvioTitolo, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: DesignToken.spazioS),
          Text(l10n.reinvioCorpo),
          const SizedBox(height: DesignToken.spazioM),
          TextFormField(
            controller: _email,
            decoration: InputDecoration(labelText: l10n.email),
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            enableSuggestions: false,
          ),
          if (_codiceErroreCampo != null) ...[
            const SizedBox(height: DesignToken.spazioXs),
            Semantics(
              liveRegion: true,
              container: true,
              child: Text(
                messaggioPerCodiceErrore(l10n, _codiceErroreCampo!),
                style: const TextStyle(color: DesignToken.erroreTesto),
              ),
            ),
          ],
          if (_codiceErroreGenerale != null) ...[
            const SizedBox(height: DesignToken.spazioS),
            Semantics(
              liveRegion: true,
              container: true,
              child: Text(
                messaggioPerCodiceErrore(l10n, _codiceErroreGenerale!),
                style: const TextStyle(color: DesignToken.erroreTesto),
              ),
            ),
          ],
          if (_secondiAttesa > 0) ...[
            const SizedBox(height: DesignToken.spazioS),
            Semantics(
              liveRegion: true,
              container: true,
              child: Text(
                l10n.attesaSecondi(_secondiAttesa),
                style: const TextStyle(color: DesignToken.erroreTesto),
              ),
            ),
          ],
          const SizedBox(height: DesignToken.spazioM),
          FilledButton(
            onPressed: (_inInvio || _secondiAttesa > 0) ? null : _invia,
            child: _inInvio
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.white),
                  )
                : Text(l10n.inviaReinvio),
          ),
        ],
      ),
    );
  }
}

/// Apre la sheet di reinvio come bottom sheet modale.
Future<void> mostraReinvio(
  BuildContext context, {
  required ApiClient apiClient,
  String? emailIniziale,
}) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (_) => ReinvioSheet(
      apiClient: apiClient,
      emailIniziale: emailIniziale,
    ),
  );
}
