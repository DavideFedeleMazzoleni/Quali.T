import 'package:flutter/material.dart';

import '../i18n/i18n.dart';
import '../nav.dart';
import '../services/google_auth.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

/// Menu laterale (MU-Fig.1b / 1c). Si apre con il pulsante hamburger della home.
class QDrawer extends StatelessWidget {
  const QDrawer({super.key, required this.rootContext});

  /// Contesto della schermata che ospita il menu: resta valido dopo la chiusura del drawer.
  final BuildContext rootContext;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);

    Widget item(IconData icon, String label, VoidCallback action) => ListTile(
          leading: Icon(icon, color: C.terraText),
          title: Text(label,
              style: const TextStyle(
                  color: C.greenDark, fontWeight: FontWeight.w600)),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          onTap: () {
            Navigator.of(context).pop();
            action();
          },
        );

    return Drawer(
      backgroundColor: C.creamLight,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(left: Radius.circular(26))),
      width: 310,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
          children: [
            Row(
              children: [
                Image.asset('assets/images/logo-dark.png',
                    height: 36, semanticLabel: 'Quali.t'),
                const Spacer(),
                IconButton(
                  tooltip: t('common.close'),
                  style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFECE6D8),
                      minimumSize: const Size(44, 44)),
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Gap(8),
            item(Icons.home_outlined, t('nav.home'), () => goHome(rootContext)),
            item(Icons.shopping_cart_outlined, t('nav.lists'),
                () => openLists(rootContext)),
            item(Icons.storefront_outlined, t('nav.shops'),
                () => openShops(rootContext)),
            item(Icons.local_offer_outlined, t('nav.offers'),
                () => openPromotions(rootContext)),
            if (app.loggedIn)
              item(Icons.calendar_month_outlined, t('nav.reservations'),
                  () => openReservations(rootContext)),
            item(Icons.star_outline_rounded, t('nav.reviews'),
                () => openReviews(rootContext)),
            if (app.loggedIn)
              item(Icons.person_outline_rounded, t('nav.account'),
                  () => openAccount(rootContext))
            else
              item(Icons.person_outline_rounded, t('nav.login'),
                  () => ensureLoggedIn(rootContext)),
            const Divider(height: 28),
            Row(
              children: [
                const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Icon(Icons.language_rounded, color: C.terraText)),
                for (final l in I18n.supported) ...[
                  QChip(l.short,
                      selected: app.locale == l.code,
                      onTap: () => app.setLocale(l.code)),
                  const SizedBox(width: 6),
                ],
              ],
            ),
            if (app.loggedIn) ...[
              const Gap(8),
              item(Icons.logout_rounded, t('auth.logout'), () {
                GoogleAuth.signOut();
                app.signOut();
                app.toast(t('auth.loggedOut'));
                goHome(rootContext);
              }),
            ],
          ],
        ),
      ),
    );
  }
}
