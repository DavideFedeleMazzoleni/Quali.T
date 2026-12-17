// US-02 / T-20 + US-01 / T-10: pulsante Google (target >= 48dp dal tema).
// L'etichetta distingue registrazione ("Registrati con Google") da login
// ("Accedi con Google", US-01 §8.1): il pulsante non decide la destinazione,
// lo fa il chiamante passando onPressed diverso.
import 'package:flutter/material.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/theme/tokens.dart';

class GoogleButton extends StatelessWidget {
  const GoogleButton({
    super.key,
    required this.onPressed,
    this.inCaricamento = false,
    this.etichetta,
  });

  final VoidCallback? onPressed;
  final bool inCaricamento;

  /// Testo del pulsante; null = "Registrati con Google" (US-02).
  final String? etichetta;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return OutlinedButton(
      onPressed: inCaricamento ? null : onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        side: const BorderSide(color: DesignToken.verde),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DesignToken.raggioL),
        ),
      ),
      child: inCaricamento
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(color: DesignToken.verdeScuro),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircleAvatar(
                  radius: 12,
                  backgroundColor: Colors.white,
                  child: Text(
                    'G',
                    style: TextStyle(
                      color: DesignToken.verdeScuro,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: DesignToken.spazioS),
                Text(etichetta ?? l10n.googleRegistrati),
              ],
            ),
    );
  }
}
