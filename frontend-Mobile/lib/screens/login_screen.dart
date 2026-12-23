import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../services/google_auth.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/auth_parts.dart';
import '../widgets/common.dart';
import '../widgets/google_button.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  String? _unverifiedId;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _done(AppState app, AppUser user) {
    app.signIn(user);
    app.toast(t('auth.welcome', {'name': user.name}));
    Navigator.of(context).pop(true);
  }

  Future<void> _submit(AppState app) async {
    setState(() {
      _error = null;
      _unverifiedId = null;
    });
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'missing');
      return;
    }
    setState(() => _busy = true);
    try {
      final user =
          await app.api.login(email: _email.text, password: _password.text);
      if (mounted) _done(app, user);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.code;
          if (e.code == 'not-verified')
            _unverifiedId = e.details['userId'] as String?;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyNow(AppState app) async {
    try {
      final user = await app.api.verifyEmail(_unverifiedId!);
      if (mounted) _done(app, user);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.code);
    }
  }

  Future<void> _google(AppState app, GoogleIdentity identity) async {
    try {
      final user =
          await app.api.googleLogin(email: identity.email, name: identity.name);
      if (mounted) _done(app, user);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return AuthScaffold(
      title: t('auth.loginTitle'),
      children: [
        QField(
            label: t('auth.email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.username],
            textInputAction: TextInputAction.next),
        const Gap(14),
        QField(
            label: t('auth.password'),
            controller: _password,
            obscure: true,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(app)),
        if (_error != null) ...[
          const Gap(12),
          Notice(t('err.$_error'), kind: NoticeKind.danger)
        ],
        if (_unverifiedId != null) ...[
          const Gap(10),
          QButton(t('auth.verifyDemo'),
              kind: BtnKind.ghost, onPressed: () => _verifyNow(app))
        ],
        const Gap(14),
        QButton(_busy ? t('common.loading') : t('auth.loginCta'),
            kind: BtnKind.terra, onPressed: _busy ? null : () => _submit(app)),
        const OrDivider(),
        GoogleButton(signup: false, onIdentity: (i) => _google(app, i)),
        const Gap(14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(t('auth.noAccount'), style: const TextStyle(color: C.muted)),
            LinkButton(t('auth.register'), onPressed: () async {
              final ok =
                  await pushScreen<bool>(context, const RegisterScreen());
              if (ok == true && context.mounted)
                Navigator.of(context).pop(true);
            }),
          ],
        ),
        Center(
          child: LinkButton(t('auth.useDemo'), onPressed: () {
            _email.text = 'mario.rossi@email.it';
            _password.text = 'Quali2026!';
          }),
        ),
      ],
    );
  }
}
