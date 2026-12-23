import 'package:flutter/material.dart';

import '../core/geo.dart';
import '../core/models.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class PromotionsScreen extends StatefulWidget {
  const PromotionsScreen({super.key});
  @override
  State<PromotionsScreen> createState() => _PromotionsScreenState();
}

class _PromotionsScreenState extends State<PromotionsScreen> {
  String _filter = 'all';

  String _title(PromoInfo p) {
    final what = p.productName ?? p.shop.name;
    return switch (p.promo.type) {
      'percent' => t('promo.titlePercent', {'n': p.promo.value, 'what': what}),
      'bogo' => t('promo.titleBogo', {'what': what}),
      _ => t('promo.titleLoyalty', {'n': p.promo.value}),
    };
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return SheetScaffold(
      title: t('promo.title'),
      children: [
        ChipScroller(children: [
          for (final f in const ['all', 'near', 'ending'])
            QChip(t('promo.filter.$f'),
                selected: _filter == f,
                onTap: () => setState(() => _filter = f)),
        ]),
        const Gap(8),
        LoaderBuilder<List<PromoInfo>>(
          reloadKey: '${app.reference.lat}|${app.reference.lng}',
          load: () => app.api.getPromotions(ref: app.refPoint),
          builder: (context, all, _) {
            final shown = all
                .where((p) => switch (_filter) {
                      'near' =>
                        p.shop.distance != null && p.shop.distance! <= 1.5,
                      'ending' => p.expiring,
                      _ => true,
                    })
                .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Notice(t('promo.validToday', {'n': all.length}),
                    kind: NoticeKind.ok),
                const Gap(12),
                if (shown.isEmpty)
                  EmptyState(img: '🏷️', title: t('promo.none')),
                for (final p in shown)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      accent: C.terra,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                                child: Text(p.shop.name,
                                    style: const TextStyle(
                                        color: C.greenDark,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700))),
                            Pill(
                                p.expiring
                                    ? t('promo.ending')
                                    : t('promo.active'),
                                bg: p.expiring ? C.terraPale : C.greenPale,
                                fg: p.expiring ? C.terraText : C.greenDark),
                          ]),
                          const Gap(4),
                          Text(_title(p),
                              style: const TextStyle(
                                  color: C.terraText,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800)),
                          const Gap(2),
                          Text(
                              '${t('promo.until', {
                                    'date': fmtDayMonth(p.endsAt)
                                  })}${p.shop.distance != null ? ' · ${formatKm(p.shop.distance)}' : ''}',
                              style: const TextStyle(
                                  color: C.muted, fontSize: 12.5)),
                          const Gap(10),
                          QButton(t('promo.discover'),
                              small: true,
                              onPressed: () => p.productId != null
                                  ? openProduct(context, p.productId!)
                                  : openShop(context, p.shop.id)),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
