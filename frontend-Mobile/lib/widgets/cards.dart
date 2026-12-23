import 'package:flutter/material.dart';

import '../core/geo.dart';
import '../core/models.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

String statusText(OpenState s) {
  if (s.open) return t('shop.openUntil', {'time': s.until});
  if (s.nextFrom != null && s.nextDay != null) {
    return t(
        'shop.opensAt', {'day': weekdayName(s.nextDay!), 'time': s.nextFrom});
  }
  return t('shop.closed');
}

String promoBadge(Promotion p) => switch (p.type) {
      'bogo' => '2×1',
      'percent' => '−${p.value}%',
      _ => t('promo.loyaltyShort'),
    };

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.info});
  final ProductInfo info;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = info.product;
    final discounted = info.finalPrice < p.price;
    final out = info.soldOut;
    return Semantics(
      container: true,
      child: Material(
        color: C.creamLight,
        borderRadius: BorderRadius.circular(16),
        elevation: 1.5,
        shadowColor: const Color(0x3339522F),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            InkWell(
              onTap: () => openProduct(context, p.id),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 104,
                    width: double.infinity,
                    color: C.tints[tintOf(p.id)],
                    child: Stack(
                      children: [
                        Positioned.fill(child: ProductImage(p.img, fontSize: 42)),
                        if (info.promo != null)
                          Positioned(
                              left: 8,
                              top: 8,
                              child: _Badge(promoBadge(info.promo!)))
                        else if (out)
                          Positioned(
                              left: 8,
                              top: 8,
                              child: _Badge(t('product.soldOut'), bg: C.muted)),
                        if (p.allergens.isNotEmpty)
                          Positioned(
                            right: 8,
                            top: 8,
                            child: Semantics(
                              label: t('product.allergens'),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle),
                                child: const Icon(Icons.warning_amber_rounded,
                                    size: 14, color: C.greenDark),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: C.greenDark,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                height: 1.2)),
                        const SizedBox(height: 2),
                        Text(info.shop.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(color: C.muted, fontSize: 12)),
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.only(right: 44),
                          child: Text.rich(
                            TextSpan(children: [
                              if (discounted)
                                TextSpan(
                                    text: '${money(p.price)} ',
                                    style: const TextStyle(
                                        color: C.muted,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w400,
                                        decoration:
                                            TextDecoration.lineThrough)),
                              TextSpan(text: money(info.finalPrice)),
                              TextSpan(
                                  text: ' / ${p.unit}',
                                  style: const TextStyle(
                                      color: C.muted,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w400)),
                            ]),
                            maxLines: 2,
                            style: const TextStyle(
                                color: C.terraText,
                                fontWeight: FontWeight.w800,
                                fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: Semantics(
                button: true,
                enabled: !out,
                label: t('lists.addProduct', {'name': p.name}),
                child: Material(
                  color: out ? const Color(0xFFB9B2A2) : C.terra,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: out
                        ? null
                        : () {
                            final list = app.addProduct(info);
                            app.toast(t('lists.added', {'name': list.name}));
                          },
                    child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: ExcludeSemantics(
                            child:
                                Icon(Icons.add_rounded, color: Colors.white))),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, {this.bg = C.terra});
  final String text;
  final Color bg;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Text(text,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700)),
      );
}

class ShopCard extends StatelessWidget {
  const ShopCard({super.key, required this.info});
  final ShopInfo info;

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    final s = info.shop;
    return Semantics(
      button: true,
      child: AppCard(
        onTap: () => openShop(context, s.id),
        child: Row(
          children: [
            const imgThumb('🏪', size: 56, tint: 0),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.name,
                      style: const TextStyle(
                          color: C.greenDark,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                  if (s.itinerant) ...[
                    const SizedBox(height: 2),
                    Text(
                        '${t('shop.itinerant')} · ${weekdayName(s.visitDay(DateTime.now()).weekday - 1, long: true)}, ${s.addressAt(s.visitDay(DateTime.now())).split(',').first}',
                        style: const TextStyle(
                            color: C.terraText,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600)),
                  ],
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      StarRating(info.rating, size: 14),
                      const SizedBox(width: 6),
                      Flexible(
                          child: Text(
                              '${info.rating.toStringAsFixed(1)} · ${t('shop.reviewsCount', {
                                    'n': info.reviewCount
                                  })}',
                              style: const TextStyle(
                                  color: C.muted, fontSize: 12.5),
                              overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(children: [
                      if (info.distance != null)
                        TextSpan(
                            text: '${formatKm(info.distance)} · ',
                            style: const TextStyle(color: C.muted)),
                      TextSpan(
                          text: info.status.open
                              ? t('shop.open')
                              : t('shop.closed'),
                          style: TextStyle(
                              color: info.status.open ? C.openGreen : C.danger,
                              fontWeight: FontWeight.w700)),
                      TextSpan(
                          text: ' · ${statusText(info.status)}',
                          style: const TextStyle(color: C.muted)),
                    ]),
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
