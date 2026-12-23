import 'package:flutter/material.dart';

import '../core/models.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key});
  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  int _reload = 0;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final user = app.user;
    return SheetScaffold(
      title: t('nav.reviews'),
      children: [
        if (user == null)
          EmptyState(
            img: '👍',
            title: t('review.loginTitle'),
            text: t('review.loginToReview'),
            action: QButton(t('nav.login'), block: false, onPressed: () async {
              if (await ensureLoggedIn(context) && mounted)
                setState(() => _reload++);
            }),
          )
        else ...[
          Text(t('review.pageLead'), style: const TextStyle(color: C.muted)),
          const Gap(12),
          LoaderBuilder<List<ReservationView>>(
            reloadKey: '$_reload|${user.id}',
            load: () => app.api.listCompleted(user.id),
            builder: (context, items, _) {
              if (items.isEmpty)
                return EmptyState(img: '⭐', title: t('review.none'));
              return Column(children: [
                for (final r in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      accent: C.header,
                      child: Row(children: [
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.shopName,
                                    style: const TextStyle(
                                        color: C.greenDark,
                                        fontWeight: FontWeight.w700)),
                                Text(fmtDay(r.reservation.pickupAt),
                                    style: const TextStyle(
                                        color: C.muted, fontSize: 12.5)),
                              ]),
                        ),
                        if (r.reservation.reviewed)
                          Pill(t('review.done'))
                        else
                          QButton(t('review.leaveShort'),
                              kind: BtnKind.terra,
                              small: true,
                              block: false, onPressed: () async {
                            openShop(context, r.shopId);
                          }),
                      ]),
                    ),
                  ),
              ]);
            },
          ),
        ],
      ],
    );
  }
}
