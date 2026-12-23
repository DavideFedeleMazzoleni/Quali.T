import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/seed.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'shop_detail_screen.dart';

/// Dettaglio prenotazione (MU-Fig.13): codice ritiro da mostrare al bancone.
class ReservationDetailScreen extends StatefulWidget {
  const ReservationDetailScreen({super.key, required this.reservationId});
  final String reservationId;
  @override
  State<ReservationDetailScreen> createState() =>
      _ReservationDetailScreenState();
}

class _ReservationDetailScreenState extends State<ReservationDetailScreen> {
  int _reload = 0;
  bool _busy = false;

  // Il pulsante "Simula ritiro" è solo per la demo: in produzione il ritiro lo conferma il negoziante.
  static const bool _demo =
      bool.fromEnvironment('DEMO_MODE', defaultValue: true);

  Future<void> _cancel(AppState app, ReservationView r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('booking.cancelTitle')),
        content: Text(t('booking.cancelText')),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(t('common.back'))),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: C.terra),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(t('booking.cancel'))),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await app.api.cancelReservation(r.id);
      app.toast(t('booking.cancelled'));
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      app.toast(e.code == 'offline' ? t('offline.unavailable') : t('err.error'),
          error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _simulate(AppState app, ReservationView r) async {
    setState(() => _busy = true);
    try {
      await app.api.simulatePickup(r.id);
      app.refreshUser();
      app.toast(t('booking.pickupDone'));
      if (mounted) setState(() => _reload++);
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
    return SheetScaffold(
      title: t('booking.detailTitle'),
      children: [
        LoaderBuilder<ReservationView>(
          reloadKey: _reload,
          skeleton: const Skeleton(height: 240),
          load: () => app.api.getReservation(widget.reservationId),
          builder: (context, r, _) {
            final res = r.reservation;
            final active = r.status == 'active';
            final day = sameDay(res.pickupAt, DateTime.now())
                ? t('common.today')
                : fmtDayLong(res.pickupAt);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                    header: true,
                    child: Text(r.shopName,
                        style: display(26, weight: FontWeight.w600))),
                Text(r.shopAddress, style: const TextStyle(color: C.muted)),
                const Gap(8),
                Container(
                    height: 3,
                    decoration: BoxDecoration(
                        color: C.terra,
                        borderRadius: BorderRadius.circular(2))),
                const Gap(14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: active ? C.header : const Color(0xFFE8E5DB),
                      borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t('booking.status.${r.status}'),
                          style:
                              TextStyle(color: active ? Colors.white : C.text)),
                      const Gap(4),
                      Text('$day · ${fmtTime(res.pickupAt)}',
                          style: TextStyle(
                              color: active ? Colors.white : C.text,
                              fontSize: 22,
                              fontWeight: FontWeight.w800)),
                      if (active) ...[
                        const Gap(12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                              color: C.greenPale,
                              borderRadius: BorderRadius.circular(12)),
                          child: Semantics(
                            label: '${t('booking.pickupCode')}: ${res.code}',
                            child: ExcludeSemantics(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(t('booking.pickupCode'),
                                      style: const TextStyle(
                                          color: C.greenDark, fontSize: 12.5)),
                                  Text(res.code,
                                      style: display(30)
                                          .copyWith(letterSpacing: 2)),
                                  Text(t('booking.showAtCounter'),
                                      style: const TextStyle(
                                          color: C.greenDark, fontSize: 12.5)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const Gap(10),
                        Text(
                            t('booking.pickupBefore', {
                              'time': fmtTime(res.deadlineAt),
                              'n': kPickupGraceMinutes
                            }),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12.5)),
                      ],
                      if (r.status == 'expired') ...[
                        const Gap(6),
                        Text(t('booking.expiredHint'),
                            style: const TextStyle(fontSize: 12.5))
                      ],
                    ],
                  ),
                ),
                const Gap(14),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t('booking.summary'),
                          style: display(18, weight: FontWeight.w600)),
                      const Gap(8),
                      for (final l in r.lines)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(children: [
                            Expanded(
                                child: Row(children: [
                                  imgThumb(l.img,
                                      size: 40, tint: tintOf(l.productId)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                      child: Text('${l.name} × ${l.qty}')),
                                ])),
                            Text(money(l.unitPrice * l.qty)),
                          ]),
                        ),
                      const Divider(height: 22),
                      Row(children: [
                        Text(t('booking.total'),
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        const Spacer(),
                        Text(money(r.total),
                            style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: C.greenDark)),
                      ]),
                    ],
                  ),
                ),
                const Gap(16),
                if (active) ...[
                  if (_demo) ...[
                    QButton(t('booking.simulatePickup'),
                        onPressed: _busy ? null : () => _simulate(app, r)),
                    const Gap(4),
                    Center(
                        child: Text(t('booking.simulateHint'),
                            style: const TextStyle(
                                color: C.muted, fontSize: 12.5))),
                  ],
                  Center(
                      child: LinkButton(t('booking.cancel'),
                          color: C.danger,
                          onPressed: _busy ? null : () => _cancel(app, r))),
                  Center(
                      child: Text(t('booking.cancelNote'),
                          textAlign: TextAlign.center,
                          style:
                              const TextStyle(color: C.muted, fontSize: 12.5))),
                ],
                if (r.status == 'completed' && !res.reviewed)
                  QButton(t('review.leave'),
                      kind: BtnKind.terra,
                      onPressed: () => replaceScreen<void>(
                          context, ShopDetailScreen(shopId: r.shopId))),
                if (!active) ...[
                  const Gap(10),
                  QButton(t('booking.again'),
                      kind: BtnKind.ghost,
                      onPressed: () => openNewReservation(context,
                          shopId: r.shopId, againId: r.id)),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
