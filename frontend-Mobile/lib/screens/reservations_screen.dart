import 'package:flutter/material.dart';

import '../core/models.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ReservationsScreen extends StatefulWidget {
  const ReservationsScreen({super.key});
  @override
  State<ReservationsScreen> createState() => _ReservationsScreenState();
}

class _ReservationsScreenState extends State<ReservationsScreen> {
  String _filter = 'all';
  int _reload = 0;

  String _when(ReservationView r) {
    final d = r.reservation.pickupAt;
    final day = sameDay(d, DateTime.now()) ? t('common.today') : fmtDay(d);
    return '$day · ${fmtTime(d)}';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final user = app.user;
    if (user == null) return const SizedBox.shrink();
    return SheetScaffold(
      title: t('booking.title'),
      children: [
        ChipScroller(children: [
          for (final f in const ['all', 'active', 'past'])
            QChip(t('booking.filter.$f'),
                selected: _filter == f,
                onTap: () => setState(() => _filter = f)),
        ]),
        const Gap(8),
        QButton('+ ${t('booking.new')}', onPressed: () async {
          await openNewReservation(context);
          if (mounted) setState(() => _reload++);
        }),
        const Gap(14),
        LoaderBuilder<List<ReservationView>>(
          reloadKey: _reload,
          load: () => app.api.listReservations(user.id),
          builder: (context, all, _) {
            final active = all.where((r) => r.status == 'active').toList()
              ..sort((a, b) =>
                  a.reservation.pickupAt.compareTo(b.reservation.pickupAt));
            final past = all.where((r) => r.status != 'active').toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_filter != 'past') ...[
                  SectionTitle(t('booking.ongoing')),
                  const Gap(8),
                  if (active.isEmpty)
                    Text(t('booking.noneOngoing'),
                        style: const TextStyle(color: C.muted)),
                  for (final r in active)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        accent: C.terra,
                        child: Row(children: [
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.shopName,
                                      style: const TextStyle(
                                          color: C.greenDark,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15.5)),
                                  Text(_when(r),
                                      style: const TextStyle(
                                          color: C.muted, fontSize: 12.5)),
                                  Text(r.shopAddress,
                                      style: const TextStyle(
                                          color: C.muted, fontSize: 12.5)),
                                ]),
                          ),
                          QButton(t('booking.details'),
                              small: true, block: false, onPressed: () async {
                            await openReservation(context, r.id);
                            if (mounted) setState(() => _reload++);
                          }),
                        ]),
                      ),
                    ),
                  const Gap(10),
                ],
                if (_filter != 'active') ...[
                  SectionTitle(t('booking.past')),
                  const Gap(8),
                  if (past.isEmpty)
                    Text(t('booking.nonePast'),
                        style: const TextStyle(color: C.muted)),
                  for (final r in past)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        accent: C.border,
                        onTap: () => openReservation(context, r.id),
                        child: Row(children: [
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.shopName,
                                      style: const TextStyle(
                                          color: C.greenDark,
                                          fontWeight: FontWeight.w700)),
                                  Text(_when(r),
                                      style: const TextStyle(
                                          color: C.muted, fontSize: 12.5)),
                                ]),
                          ),
                          Pill(
                            t('booking.status.${r.status}'),
                            bg: r.status == 'expired'
                                ? C.dangerPale
                                : (r.status == 'cancelled'
                                    ? const Color(0xFFE8E5DB)
                                    : C.greenPale),
                            fg: r.status == 'expired'
                                ? C.danger
                                : (r.status == 'cancelled'
                                    ? C.muted
                                    : C.greenDark),
                          ),
                          LinkButton(t('booking.again'),
                              onPressed: () => openNewReservation(context,
                                  shopId: r.shopId, againId: r.id)),
                        ]),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
