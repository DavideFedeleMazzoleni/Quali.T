import 'package:flutter/material.dart';

import '../i18n/i18n.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

/// Schermata base per accesso e registrazione (MU-Fig.2 / 3): sfondo crema, logo, lingua.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      backgroundColor: C.cream,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Row(
              children: [
                HeaderIconButton(
                  icon: Icons.arrow_back_rounded,
                  label: t('common.back'),
                  onPressed: () => Navigator.of(context).maybePop(false),
                ),
                const Spacer(),
                for (final l in I18n.supported) ...[
                  QChip(l.short,
                      selected: app.locale == l.code,
                      onTap: () => app.setLocale(l.code)),
                  const SizedBox(width: 4),
                ],
              ],
            ),
            const Gap(10),
            Center(
                child: Image.asset('assets/images/logo-dark.png',
                    width: 150, semanticLabel: 'Quali.t')),
            const Gap(10),
            Semantics(
                header: true,
                child: Text(title,
                    textAlign: TextAlign.center,
                    style: display(26, weight: FontWeight.w600))),
            const Gap(18),
            ...children,
          ],
        ),
      ),
    );
  }
}

class OrDivider extends StatelessWidget {
  const OrDivider({super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(t('auth.or'),
                    style: const TextStyle(
                        color: C.muted,
                        fontWeight: FontWeight.w600,
                        fontSize: 13))),
            const Expanded(child: Divider()),
          ],
        ),
      );
}
