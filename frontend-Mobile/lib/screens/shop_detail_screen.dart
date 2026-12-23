import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/geo.dart';
import '../core/models.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../services/launch.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';

class ShopDetailScreen extends StatefulWidget {
  const ShopDetailScreen({super.key, required this.shopId});
  final String shopId;
  @override
  State<ShopDetailScreen> createState() => _ShopDetailScreenState();
}

class _ShopDetailScreenState extends State<ShopDetailScreen> {
  bool _hoursOpen = false;
  int _reload = 0;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return SheetScaffold(
      title: t('nav.shops'),
      padding: EdgeInsets.zero,
      children: [
        LoaderBuilder<ShopDetail>(
          reloadKey: '$_reload|${app.reference.lat}|${app.reference.lng}',
          skeleton: const Padding(
              padding: EdgeInsets.all(16),
              child: SkeletonList(count: 3, height: 120)),
          load: () => app.api.getShop(widget.shopId, ref: app.refPoint),
          builder: (context, detail, _) => _content(context, app, detail),
        ),
      ],
    );
  }

  Widget _content(BuildContext context, AppState app, ShopDetail d) {
    final shop = d.info.shop;
    final featured = [...d.products]
      ..sort((a, b) => (b.promo != null ? 1 : 0) - (a.promo != null ? 1 : 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          image: true,
          label: shop.name,
          child: Image.asset('assets/images/${shop.cover}.jpg',
              height: 170, width: double.infinity, fit: BoxFit.cover),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                  header: true,
                  child: Text(shop.name,
                      style: display(27, weight: FontWeight.w600))),
              const Gap(4),
              Text.rich(TextSpan(children: [
                TextSpan(
                    text:
                        d.info.status.open ? t('shop.open') : t('shop.closed'),
                    style: TextStyle(
                        color: d.info.status.open ? C.openGreen : C.danger,
                        fontWeight: FontWeight.w700)),
                TextSpan(
                    text: ' · ${statusText(d.info.status)}',
                    style: const TextStyle(color: C.muted)),
              ])),
              const Gap(4),
              Row(children: [
                const Icon(Icons.place_outlined, size: 16, color: C.muted),
                const SizedBox(width: 4),
                Expanded(
                    child: Text(
                        '${shop.addressAt(shop.visitDay(DateTime.now()))}${d.info.distance != null ? ' · ${formatKm(d.info.distance)}' : ''}',
                        style: const TextStyle(color: C.muted))),
              ]),
              const Gap(6),
              Text(shop.about),
              const Gap(10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                QChip('☎ ${shop.phone}',
                    selected: false,
                    onTap: () => openExternal(phoneUri(shop.phone))),
                QChip(t('shop.directions'),
                    icon: Icons.alt_route_rounded,
                    selected: false,
                    onTap: () =>
                        openExternal(directionsUri(
                        shop.pointAt(shop.visitDay(DateTime.now())).lat,
                        shop.pointAt(shop.visitDay(DateTime.now())).lng))),
                QChip(t(shop.itinerant ? 'shop.whereWeek' : 'shop.hours'),
                    selected: _hoursOpen,
                    onTap: () => setState(() => _hoursOpen = !_hoursOpen)),
              ]),
              if (_hoursOpen) ...[
                const Gap(10),
                AppCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < 7; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            SizedBox(
                                width: 110,
                                child: Text(weekdayName(i, long: true),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700))),
                            Expanded(
                                child: Text(shop.hours[i].isEmpty
                                    ? t('hours.closed')
                                    : [
                                        shop.hours[i]
                                            .map((s) => '${s[0]}–${s[1]}')
                                            .join(', '),
                                        if (shop.stops[i] != null)
                                          shop.stops[i]!.label.split(',').first,
                                      ].join('\n'))),
                          ]),
                        ),
                    ],
                  ),
                ),
              ],
              const Gap(12),
              QButton(t('shop.book'),
                  kind: BtnKind.terra,
                  onPressed: () =>
                      openNewReservation(context, shopId: shop.id)),
              const Gap(22),
              SectionTitle(t('shop.reviews')),
              const Gap(8),
              AppCard(
                child: Row(
                  children: [
                    Column(children: [
                      Text(d.average.toStringAsFixed(1),
                          style: const TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w800,
                              color: C.greenDark,
                              height: 1)),
                      StarRating(d.average),
                      Text(t('shop.reviewsCount', {'n': d.count}),
                          style: const TextStyle(color: C.muted, fontSize: 12)),
                    ]),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        children: [
                          for (final b in d.distribution)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(children: [
                                SizedBox(
                                    width: 12,
                                    child: Text('${b.star}',
                                        style: const TextStyle(fontSize: 12))),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                        value:
                                            b.share.clamp(0.0, 1.0).toDouble(),
                                        minHeight: 8,
                                        backgroundColor:
                                            const Color(0xFFE3DDCD),
                                        color: C.header),
                                  ),
                                ),
                              ]),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(10),
              _ReviewForm(shop: shop, onSent: () => setState(() => _reload++)),
              const Gap(10),
              for (final r in d.reviews.take(4))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          StarRating(r.rating.toDouble()),
                          const Spacer(),
                          Text(fmtDayMonthShort(r.createdAt),
                              style:
                                  const TextStyle(color: C.muted, fontSize: 12))
                        ]),
                        if (r.text.isNotEmpty)
                          Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(r.text)),
                        Text(r.author,
                            style:
                                const TextStyle(color: C.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              const Gap(12),
              SectionTitle(t('shop.featured')),
              const Gap(8),
              TwoColumnGrid(children: [
                for (final p in featured.take(4)) ProductCard(info: p)
              ]),
            ],
          ),
        ),
      ],
    );
  }
}

/// Recensione possibile solo dopo un ritiro completato presso questo negozio (UC-06).
class _ReviewForm extends StatefulWidget {
  const _ReviewForm({required this.shop, required this.onSent});
  final Shop shop;
  final VoidCallback onSent;
  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  static const _issues = [
    'late',
    'discount',
    'price',
    'unavailable',
    'misconduct',
    'fraud'
  ];
  final _text = TextEditingController();
  final Set<String> _selected = {};
  int _rating = 0;
  bool _busy = false;
  Future<ReservationView?>? _eligible;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _eligible ??= _loadEligible();
  }

  Future<ReservationView?> _loadEligible() async {
    final app = AppScope.read(context);
    final user = app.user;
    if (user == null) return null;
    try {
      final done = await app.api.listCompleted(user.id);
      return done
          .where((r) => r.shopId == widget.shop.id && !r.reservation.reviewed)
          .firstOrNull;
    } on ApiException {
      return null;
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send(AppState app, ReservationView reservation) async {
    if (_rating == 0) {
      app.toast(t('review.chooseRating'), error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await app.api.submitReview(app.user!.id,
          shopId: widget.shop.id,
          reservationId: reservation.id,
          rating: _rating,
          text: _text.text,
          issues: _selected.toList());
      app.toast(result.reported ? t('review.sentReported') : t('review.sent'));
      widget.onSent();
      if (mounted) {
        setState(() {
          _eligible = Future.value(null);
          _rating = 0;
          _text.clear();
          _selected.clear();
        });
      }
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
    return FutureBuilder<ReservationView?>(
      future: _eligible,
      builder: (context, snapshot) {
        final reservation = snapshot.data;
        if (reservation == null) {
          if (snapshot.connectionState != ConnectionState.done)
            return const SizedBox.shrink();
          return Text(
              app.loggedIn
                  ? t('review.afterPickup')
                  : t('review.loginToReview'),
              style: const TextStyle(color: C.muted, fontSize: 12.5));
        }
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('review.leave'),
                  style: const TextStyle(
                      color: C.greenDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 16)),
              const Gap(6),
              Row(
                children: [
                  for (var n = 1; n <= 5; n++)
                    Semantics(
                      button: true,
                      selected: _rating == n,
                      label: '${t('review.rating')} $n',
                      child: IconButton(
                        onPressed: () => setState(() => _rating = n),
                        icon: Icon(
                            n <= _rating
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            size: 34,
                            color: C.star),
                      ),
                    ),
                ],
              ),
              QField(
                  label: t('review.comment'),
                  controller: _text,
                  hint: t('review.commentPlaceholder'),
                  maxLines: 3),
              const Gap(10),
              Text(t('review.issues'),
                  style: const TextStyle(
                      color: C.greenDark, fontWeight: FontWeight.w600)),
              for (final issue in _issues)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: C.header,
                  title: Text(t('review.issue.$issue')),
                  value: _selected.contains(issue),
                  onChanged: (v) => setState(() => v == true
                      ? _selected.add(issue)
                      : _selected.remove(issue)),
                ),
              Text(t('review.anonymous'),
                  style: const TextStyle(color: C.muted, fontSize: 12.5)),
              const Gap(10),
              QButton(t('review.send'),
                  onPressed: _busy ? null : () => _send(app, reservation)),
            ],
          ),
        );
      },
    );
  }
}
