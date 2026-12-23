import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/geo.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ProductScreen extends StatelessWidget {
  const ProductScreen({super.key, required this.productId});
  final String productId;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return SheetScaffold(
      title: t('product.title'),
      children: [
        LoaderBuilder<ProductDetail>(
          reloadKey: '${app.reference.lat}|${app.reference.lng}',
          skeleton: const Skeleton(height: 220),
          load: () => app.api.getProduct(productId, ref: app.refPoint),
          builder: (context, detail, _) {
            final info = detail.info;
            final p = info.product;
            final discounted = info.finalPrice < p.price;
            final promo = info.promo;
            final promoText = promo == null
                ? ''
                : switch (promo.type) {
                    'bogo' => t('promo.bogo'),
                    'percent' => t('promo.percent', {'n': promo.value}),
                    _ => t('promo.loyalty', {'n': promo.value}),
                  };
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 200,
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: C.tints[tintOf(p.id)],
                      borderRadius: BorderRadius.circular(20)),
                  child: ProductImage(p.img, fontSize: 80),
                ),
                const Gap(14),
                Semantics(
                    header: true,
                    child: Text(p.name,
                        style: display(27, weight: FontWeight.w600))),
                const Gap(4),
                InkWell(
                  onTap: () => openShop(context, info.shop.id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text.rich(TextSpan(children: [
                      TextSpan(
                          text: info.shop.name,
                          style: const TextStyle(
                              color: C.terraText,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline)),
                      if (info.shop.distance != null)
                        TextSpan(
                            text: ' · ${formatKm(info.shop.distance)}',
                            style: const TextStyle(color: C.muted)),
                    ])),
                  ),
                ),
                Text.rich(TextSpan(children: [
                  if (discounted)
                    TextSpan(
                        text: '${money(p.price)}  ',
                        style: const TextStyle(
                            color: C.muted,
                            fontSize: 16,
                            decoration: TextDecoration.lineThrough)),
                  TextSpan(
                      text: money(info.finalPrice),
                      style: const TextStyle(
                          color: C.terraText,
                          fontSize: 25,
                          fontWeight: FontWeight.w800)),
                  TextSpan(
                      text: ' / ${p.unit}',
                      style: const TextStyle(color: C.muted, fontSize: 13)),
                ])),
                if (promo != null) ...[
                  const Gap(8),
                  Align(
                      alignment: Alignment.centerLeft,
                      child: Pill(promoText, bg: C.terraPale, fg: C.terraText))
                ],
                const Gap(14),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (info.available > 0)
                        Text(
                            info.available <= 3
                                ? t('product.lastPieces', {'n': info.available})
                                : t('product.inStock', {'n': info.available}),
                            style: const TextStyle(fontWeight: FontWeight.w700))
                      else
                        Text(t('product.soldOut'),
                            style: const TextStyle(
                                color: C.danger, fontWeight: FontWeight.w700)),
                      const Gap(10),
                      Text(t('product.allergens'),
                          style: const TextStyle(
                              color: C.greenDark, fontWeight: FontWeight.w700)),
                      if (p.allergens.isNotEmpty)
                        Row(children: [
                          const Icon(Icons.warning_amber_rounded,
                              size: 16, color: C.greenDark),
                          const SizedBox(width: 4),
                          Expanded(
                              child: Text(p.allergens
                                  .map((a) => t('allergen.$a'))
                                  .join(', '))),
                        ])
                      else
                        Text(t('product.noAllergens'),
                            style: const TextStyle(color: C.muted)),
                      const Gap(8),
                      Text(t('cat.${p.category}'),
                          style:
                              const TextStyle(color: C.muted, fontSize: 12.5)),
                    ],
                  ),
                ),
                const Gap(16),
                QButton(t('product.book'),
                    kind: BtnKind.terra,
                    onPressed: info.soldOut
                        ? null
                        : () => openNewReservation(context,
                            shopId: info.shop.id, productId: p.id)),
                const Gap(10),
                QButton(
                  t('product.addToList'),
                  kind: BtnKind.ghost,
                  icon: Icons.add_rounded,
                  onPressed: info.soldOut
                      ? null
                      : () {
                          final list = app.addProduct(info);
                          app.toast(t('lists.added', {'name': list.name}));
                        },
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
