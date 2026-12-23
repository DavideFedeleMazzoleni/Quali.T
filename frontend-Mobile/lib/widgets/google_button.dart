import 'package:flutter/material.dart';

import '../i18n/i18n.dart';
import '../services/google_auth.dart';
import '../state/app_state.dart';
import '../theme.dart';

class GoogleButton extends StatefulWidget {
  const GoogleButton(
      {super.key, required this.signup, required this.onIdentity});
  final bool signup;
  final ValueChanged<GoogleIdentity> onIdentity;
  @override
  State<GoogleButton> createState() => _GoogleButtonState();
}

class _GoogleButtonState extends State<GoogleButton> {
  bool _busy = false;
  String? _problem;

  Future<void> _tap() async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      final identity = await GoogleAuth.signIn();
      if (identity != null && mounted) widget.onIdentity(identity);
    } catch (_) {
      if (mounted) setState(() => _problem = t('google.failed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton(
          onPressed: _busy ? null : _tap,
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: C.text,
            minimumSize: const Size(double.infinity, 50),
            shape: const StadiumBorder(),
            side: const BorderSide(color: C.border),
            textStyle:
                const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: Text('G',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.blue.shade600)),
              ),
              const SizedBox(width: 12),
              Text(widget.signup ? t('google.signup') : t('google.signin')),
            ],
          ),
        ),
        if (_problem != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
                color: C.dangerPale, borderRadius: BorderRadius.circular(12)),
            child: Text(_problem!,
                style: const TextStyle(
                    color: C.danger, fontWeight: FontWeight.w600)),
          ),
        ],
      ],
    );
  }
}
