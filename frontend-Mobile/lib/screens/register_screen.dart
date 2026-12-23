import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../i18n/i18n.dart';
import '../services/google_auth.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/auth_parts.dart';
import '../widgets/common.dart';
import '../widgets/google_button.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _surname = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final Map<String, String> _errors = {};
  String? _error;
  bool _busy = false;
  AppUser? _created;

  static final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void dispose() {
    for (final c in [_name, _surname, _email, _address, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validate() {
    _errors.clear();
    if (_name.text.trim().isEmpty) _errors['name'] = 'err.required';
    if (_surname.text.trim().isEmpty) _errors['surname'] = 'err.required';
    if (_email.text.trim().isEmpty) {
      _errors['email'] = 'err.required';
    } else if (!_emailRe.hasMatch(_email.text.trim())) {
      _errors['email'] = 'err.invalid-email';
    }
    if (_password.text.isEmpty) {
      _errors['password'] = 'err.required';
    } else if (_password.text.length < 8) {
      _errors['password'] = 'err.weak-password';
    }
    if (_confirm.text != _password.text) _errors['confirm'] = 'err.mismatch';
    return _errors.isEmpty;
  }

  String? _err(String key) => _errors[key] == null ? null : t(_errors[key]!);

  void _finish(AppState app, AppUser user) {
    app.signIn(user);
    app.toast(t('auth.welcome', {'name': user.name}));
    Navigator.of(context).pop(true);
  }

  Future<void> _submit(AppState app) async {
    setState(() => _error = null);
    if (!_validate()) {
      setState(() {});
      return;
    }
    setState(() => _busy = true);
    try {
      final user = await app.api.register(
          name: _name.text,
          surname: _surname.text,
          email: _email.text,
          password: _password.text,
          address: _address.text);
      if (mounted) setState(() => _created = user);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.code);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyNow(AppState app) async {
    try {
      final user = await app.api.verifyEmail(_created!.id);
      if (mounted) _finish(app, user);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.code);
    }
  }

  Future<void> _google(AppState app, GoogleIdentity identity) async {
    try {
      final user =
          await app.api.googleLogin(email: identity.email, name: identity.name);
      if (mounted) _finish(app, user);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final created = _created;

    if (created != null) {
      return AuthScaffold(
        title: t('auth.checkMail'),
        children: [
          Notice(t('auth.mailSent', {'email': created.email}),
              kind: NoticeKind.ok),
          if (created.sharedWithShop) ...[
            const Gap(10),
            Notice(t('auth.sharedWithShop'))
          ],
          if (_error != null) ...[
            const Gap(10),
            Notice(t('err.$_error'), kind: NoticeKind.danger)
          ],
          const Gap(14),
          QButton(t('auth.verifyDemo'),
              kind: BtnKind.terra, onPressed: () => _verifyNow(app)),
          const Gap(8),
          Text(t('auth.verifyDemoHint'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: C.muted, fontSize: 12.5)),
        ],
      );
    }

    return AuthScaffold(
      title: t('auth.registerTitle'),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                child: QField(
                    label: t('auth.name'),
                    controller: _name,
                    error: _err('name'),
                    autofillHints: const [AutofillHints.givenName],
                    textInputAction: TextInputAction.next)),
            const SizedBox(width: 10),
            Expanded(
                child: QField(
                    label: t('auth.surname'),
                    controller: _surname,
                    error: _err('surname'),
                    autofillHints: const [AutofillHints.familyName],
                    textInputAction: TextInputAction.next)),
          ],
        ),
        const Gap(14),
        QField(
            label: t('auth.email'),
            controller: _email,
            error: _err('email'),
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next),
        const Gap(14),
        QField(
            label: t('auth.addressOptional'),
            controller: _address,
            autofillHints: const [AutofillHints.streetAddressLine1],
            textInputAction: TextInputAction.next),
        const Gap(14),
        QField(
            label: t('auth.password'),
            controller: _password,
            error: _err('password'),
            obscure: true,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.next),
        const Gap(14),
        QField(
            label: t('auth.confirmPassword'),
            controller: _confirm,
            error: _err('confirm'),
            obscure: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(app)),
        if (_error != null) ...[
          const Gap(12),
          Notice(t('err.$_error'), kind: NoticeKind.danger)
        ],
        const Gap(16),
        QButton(_busy ? t('common.loading') : t('auth.registerCta'),
            kind: BtnKind.terra, onPressed: _busy ? null : () => _submit(app)),
        const OrDivider(),
        GoogleButton(signup: true, onIdentity: (i) => _google(app, i)),
        const Gap(14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(t('auth.haveAccount'), style: const TextStyle(color: C.muted)),
            LinkButton(t('nav.login'),
                onPressed: () => Navigator.of(context).maybePop(false)),
          ],
        ),
      ],
    );
  }
}
