// US-02 / T-20: pulsante "Registrati con Google" (target >= 48dp dal tema).
import 'package:flutter/material.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/theme/tokens.dart';

class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key, required this.onPressed, this.inCaricamento = false});

  final VoidCallback? onPressed;
  final bool inCaricamento;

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
                Text(l10n.googleRegistrati),
              ],
            ),
    );
  }
}
