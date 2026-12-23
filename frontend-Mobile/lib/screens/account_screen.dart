import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/seed.dart';
import '../i18n/i18n.dart';
import '../services/google_auth.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late final TextEditingController _name;
  late final TextEditingController _surname;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _emailView;
  late bool _offers;
  late bool _email;
  late bool _sms;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final user = AppScope.read(context).user!;
    _name = TextEditingController(text: user.name);
    _surname = TextEditingController(text: user.surname);
    _phone = TextEditingController(text: user.phone);
    _address = TextEditingController(text: user.address);
    _emailView = TextEditingController(text: user.email);
    _offers = user.notifOffers;
    _email = user.notifEmail;
    _sms = user.notifSms;
  }

  @override
  void dispose() {
    for (final c in [_name, _surname, _phone, _address, _emailView]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(AppState app) async {
    setState(() => _busy = true);
    try {
      final updated = await app.api.updateProfile(
        app.user!.id,
        name: _name.text,
        surname: _surname.text,
        phone: _phone.text,
        address: _address.text,
        notifOffers: _offers,
        notifEmail: _email,
        notifSms: _sms,
      );
      app.signIn(updated);
      app.toast(t('account.saved'));
    } on ApiException catch (e) {
      app.toast(e.code == 'offline' ? t('offline.unavailable') : t('err.error'),
          error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final user = app.user;
    if (user == null) return const SizedBox.shrink();
    final blocked = user.rating < kRatingBlockThreshold;
    final locked = app.offline;

    return SheetScaffold(
      title: t('account.title'),
      children: [
        AppCard(
          color: const Color(0xFFF8EFCB),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 60,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                      color: Color(0xFF4A2F23), shape: BoxShape.circle),
                  child: Text(user.initials,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 19)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${user.name} ${user.surname}',
                        style: display(20, weight: FontWeight.w600)),
                    Text(user.email,
                        style: const TextStyle(color: C.muted, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Gap(14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('account.reliability'),
                  style: const TextStyle(
                      color: C.greenDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 16)),
              Text.rich(TextSpan(children: [
                TextSpan(
                    text: user.rating.toStringAsFixed(1),
                    style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: C.greenDark)),
                const TextSpan(
                    text: ' / 5',
                    style: TextStyle(color: C.muted, fontSize: 13)),
              ])),
              Text(
                  t('account.reliabilityHint',
                      {'n': kRatingBlockThreshold.toInt()}),
                  style: const TextStyle(color: C.muted, fontSize: 12.5)),
              if (blocked) ...[
                const Gap(8),
                Notice(t('account.blocked'), kind: NoticeKind.danger)
              ],
            ],
          ),
        ),
        if (locked) ...[const Gap(12), Notice(t('account.offlineReadOnly'))],
        const Gap(18),
        SectionTitle(t('account.personal')),
        const Gap(10),
        QField(
            label: t('auth.name'),
            controller: _name,
            enabled: !locked,
            autofillHints: const [AutofillHints.givenName]),
        const Gap(14),
        QField(
            label: t('auth.surname'),
            controller: _surname,
            enabled: !locked,
            autofillHints: const [AutofillHints.familyName]),
        const Gap(14),
        QField(label: t('auth.email'), controller: _emailView, readOnly: true),
        const Gap(14),
        QField(
            label: t('account.phone'),
            controller: _phone,
            enabled: !locked,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber]),
        const Gap(14),
        QField(
            label: t('account.address'),
            controller: _address,
            enabled: !locked,
            autofillHints: const [AutofillHints.fullStreetAddress]),
        const Gap(20),
        SectionTitle(t('account.preferences')),
        const Gap(6),
        AppCard(
          child: Column(
            children: [
              QSwitchRow(
                  label: t('account.notify.offers'),
                  value: _offers,
                  onChanged:
                      locked ? null : (v) => setState(() => _offers = v)),
              QSwitchRow(
                  label: t('account.notify.email'),
                  value: _email,
                  onChanged: locked ? null : (v) => setState(() => _email = v)),
              QSwitchRow(
                  label: t('account.notify.sms'),
                  value: _sms,
                  onChanged: locked ? null : (v) => setState(() => _sms = v)),
            ],
          ),
        ),
        const Gap(20),
        SectionTitle(t('lang.title')),
        const Gap(8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final l in I18n.supported)
            QChip(l.label,
                selected: app.locale == l.code,
                onTap: () => app.setLocale(l.code)),
        ]),
        const Gap(16),
        Text(t('account.privacy'),
            style: const TextStyle(color: C.muted, fontSize: 12.5)),
        const Gap(14),
        QButton(_busy ? t('common.loading') : t('account.save'),
            onPressed: (_busy || locked) ? null : () => _save(app)),
        const Gap(4),
        Center(
          child: LinkButton(t('auth.logout'), onPressed: () {
            GoogleAuth.signOut();
            app.signOut();
            app.toast(t('auth.loggedOut'));
            Navigator.of(context).popUntil((route) => route.isFirst);
          }),
        ),
      ],
    );
  }
}
