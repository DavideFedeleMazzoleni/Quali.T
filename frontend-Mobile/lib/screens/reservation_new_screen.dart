import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/geo.dart';
import '../core/models.dart';
import '../core/seed.dart';
import '../core/shops_util.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'reservation_detail_screen.dart';

/// Nuova prenotazione (MU-Fig.14): prodotti, giorno e orario di ritiro; ≤ 4 tocchi dalla ricerca (RNF4).
class ReservationNewScreen extends StatefulWidget {
  const ReservationNewScreen(
      {super.key, this.shopId, this.productId, this.listId, this.againId});
  final String? shopId;
  final String? productId;
  final String? listId;
  final String? againId;
  @override
  State<ReservationNewScreen> createState() => _ReservationNewScreenState();
}

class _ReservationNewScreenState extends State<ReservationNewScreen> {
  String? _shopId;
  ShopDetail? _detail;
  bool _loading = false;
  String? _loadError;
  final List<OrderItem> _items = [];

  /// Prodotti tolti dalla spunta: restano visibili ma non si prenotano.
  final Set<String> _skipped = {};

  List<OrderItem> get _selected =>
      _items.where((i) => !_skipped.contains(i.productId)).toList();
  int _dayOffset = 0;
  DateTime? _pickupAt;
  String? _error;
  List<StockShortage> _shortages = const [];
  bool _busy = false;
  bool _prefilled = false;

  @override
  void initState() {
    super.initState();
    _shopId = widget.shopId;
    if (_shopId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load(prefill: true));
    }
  }

  Shop? get _shop => kShops.where((s) => s.id == _shopId).firstOrNull;

  ProductInfo? _product(String id) =>
      _detail?.products.where((p) => p.id == id).firstOrNull;

  Future<void> _load({bool prefill = false}) async {
    final app = AppScope.read(context);
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final detail = await app.api.getShop(_shopId!, ref: app.refPoint);
      if (!mounted) return;
      setState(() => _detail = detail);
      if (prefill && !_prefilled) {
        _prefilled = true;
        if (widget.productId != null)
          _items.add(OrderItem(productId: widget.productId!, qty: 1));
        if (widget.listId != null) {
          final list =
              app.lists.where((l) => l.id == widget.listId).firstOrNull;
          for (final i in (list?.items ?? const <ListItem>[])
              .where((i) => i.shopId == _shopId)) {
            _items.add(OrderItem(productId: i.productId, qty: i.qty));
          }
        }
        if (widget.againId != null) {
          try {
            final old = await app.api.getReservation(widget.againId!);
            for (final l in old.lines) {
              _items.add(OrderItem(productId: l.productId, qty: l.qty));
            }
          } on ApiException {
            // prenotazione precedente non disponibile: si parte da zero
          }
        }
      }
      if (!mounted) return;
      // Evita quantità oltre la disponibilità
      for (final item in _items) {
        final available = _product(item.productId)?.available ?? 0;
        if (item.qty > available) item.qty = available < 1 ? 1 : available;
      }
      _pickDefaultSlot();
    } on ApiException catch (e) {
      if (mounted) setState(() => _loadError = e.code);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<DateTime> _slotsFor(int offset) {
    final shop = _shop;
    if (shop == null) return const [];
    final now = DateTime.now();
    return pickupSlots(shop, dayStart(offset, now), now);
  }

  void _pickDefaultSlot() {
    for (var i = 0; i < 7; i++) {
      final slots = _slotsFor(i);
      if (slots.isNotEmpty) {
        setState(() {
          _dayOffset = i;
          _pickupAt = slots.first;
        });
        return;
      }
    }
  }

  double get _total => _selected.fold<double>(
      0, (s, i) => s + (_product(i.productId)?.finalPrice ?? 0) * i.qty);

  Future<void> _addProduct() async {
    final addable = (_detail?.products ?? const <ProductInfo>[])
        .where(
            (p) => p.available > 0 && !_items.any((i) => i.productId == p.id))
        .toList();
    final picked = await showModalBottomSheet<ProductInfo>(
      context: context,
      backgroundColor: C.creamLight,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
          children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Text(t('booking.addProduct'),
                    style: display(20, weight: FontWeight.w600))),
            if (addable.isEmpty)
              Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(t('common.noResults'),
                      style: const TextStyle(color: C.muted))),
            for (final p in addable)
              ListTile(
                leading: imgThumb(p.product.img, size: 44, tint: tintOf(p.id)),
                title: Text(p.product.name,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                    '${money(p.finalPrice)} · ${t('product.inStock', {
                      'n': p.available
                    })}'),
                onTap: () => Navigator.of(ctx).pop(p),
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted)
      setState(() => _items.add(OrderItem(productId: picked.id, qty: 1)));
  }

  Future<void> _confirm(AppState app) async {
    setState(() {
      _busy = true;
      _error = null;
      _shortages = const [];
    });
    try {
      final r = await app.api.createReservation(app.user!.id,
          shopId: _shopId!, items: _selected, pickupAt: _pickupAt!);
      app.refreshUser();
      app.toast(t('booking.created'));
      if (mounted)
        replaceScreen<void>(
            context, ReservationDetailScreen(reservationId: r.id));
    } on StockException catch (e) {
      // AC-US05-01: quantità aggiornate alle disponibilità reali
      for (final s in e.shortages) {
        final item =
            _items.where((i) => i.productId == s.productId).firstOrNull;
        if (item != null) item.qty = s.available < 1 ? 1 : s.available;
      }
      if (mounted) setState(() => _shortages = e.shortages);
      await _load();
      if (mounted) setState(() => _error = 'stock');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.code);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final shop = _shop;

    if (shop == null) {
      final now = DateTime.now();
      double km(Shop s) =>
          distanceKm(app.refPoint, s.pointAt(s.visitDay(now)));
      final shops = [...kShops]..sort((a, b) => km(a).compareTo(km(b)));
      return SheetScaffold(
        title: t('booking.newTitle'),
        children: [
          SectionTitle(t('booking.chooseShop')),
          const Gap(10),
          for (final s in shops)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: () {
                  setState(() => _shopId = s.id);
                  _load(prefill: true);
                },
                child: Row(children: [
                  const imgThumb('🏪'),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          Text(
                              '${s.itinerant ? t('shop.itinerant') : '${s.street}, ${s.number}'} · ${formatKm(km(s))}',
                              style: const TextStyle(
                                  color: C.muted, fontSize: 12.5)),
                        ]),
                  ),
                ]),
              ),
            ),
        ],
      );
    }

    final blocked = _error == 'blocked';
    final days = List.generate(7, (i) => dayStart(i, DateTime.now()));
    final slots = _slotsFor(_dayOffset);
    final canConfirm =
        _selected.isNotEmpty && _pickupAt != null && !_busy && app.loggedIn;

    return SheetScaffold(
      title: shop.name,
      children: [
        if (_loadError != null)
          Notice(
              _loadError == 'offline'
                  ? t('offline.unavailable')
                  : t('err.error'),
              kind: _loadError == 'offline'
                  ? NoticeKind.info
                  : NoticeKind.danger),
        if (_loading && _detail == null) const Skeleton(height: 200),
        if (blocked)
          Notice(
              '${t('booking.blockedTitle')}\n${t('booking.blockedText', {
                    'n': kRatingBlockThreshold.toInt()
                  })}',
              kind: NoticeKind.danger)
        else if (_error != null && _error != 'stock')
          Notice(t('err.$_error'), kind: NoticeKind.danger),
        if (_shortages.isNotEmpty)
          Notice(
              '${t('booking.stockIssue')}\n${_shortages.map((s) => t('booking.stockLine', {
                        'name': s.name,
                        'n': s.available
                      })).join('\n')}',
              kind: NoticeKind.danger),
        if (_detail != null) ...[
          const Gap(10),
          SectionTitle(t('booking.products')),
          if (_items.length > 1)
            Row(children: [
              Expanded(
                  child: Semantics(
                      liveRegion: true,
                      child: Text(
                          t('booking.selected', {
                            'n': _selected.length,
                            'm': _items.length
                          }),
                          style: const TextStyle(
                              color: C.muted, fontSize: 12.5)))),
              TextButton(
                  onPressed: () => setState(() {
                        if (_skipped.isEmpty) {
                          _skipped.addAll(_items.map((i) => i.productId));
                        } else {
                          _skipped.clear();
                        }
                      }),
                  child: Text(t(_skipped.isEmpty
                      ? 'booking.selectNone'
                      : 'booking.selectAll'))),
            ]),
          const Gap(8),
          for (final item in _items)
            Builder(builder: (context) {
              final p = _product(item.productId);
              final available = p?.available ?? 0;
              final on = !_skipped.contains(item.productId);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  accent: on ? C.terra : C.border,
                  padding: const EdgeInsets.fromLTRB(2, 8, 6, 8),
                  child: Row(children: [
                    Checkbox(
                      value: on,
                      semanticLabel: p?.product.name ?? item.productId,
                      onChanged: (v) => setState(() => v == true
                          ? _skipped.remove(item.productId)
                          : _skipped.add(item.productId)),
                    ),
                    imgThumb(p?.product.img ?? '🛒',
                        tint: tintOf(item.productId)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p?.product.name ?? item.productId,
                                style: const TextStyle(
                                    color: C.greenDark,
                                    fontWeight: FontWeight.w700)),
                            Text(
                                '${money((p?.finalPrice ?? 0) * item.qty)} · ${t('product.inStock', {
                                      'n': available
                                    })}',
                                style: const TextStyle(
                                    color: C.muted, fontSize: 12)),
                          ]),
                    ),
                    QtyStepper(
                      value: item.qty,
                      minusLabel:
                          t('lists.less', {'name': p?.product.name ?? ''}),
                      plusLabel:
                          t('lists.more', {'name': p?.product.name ?? ''}),
                      onMinus: !on || item.qty <= 1
                          ? null
                          : () => setState(() => item.qty--),
                      onPlus: !on || item.qty >= available
                          ? null
                          : () => setState(() => item.qty++),
                    ),
                  ]),
                ),
              );
            }),
          QButton(t('booking.addProduct'),
              kind: BtnKind.ghost,
              icon: Icons.add_rounded,
              onPressed: _addProduct),
          const Gap(20),
          SectionTitle(t('booking.when')),
          const Gap(8),
          ChipScroller(children: [
            for (var i = 0; i < days.length; i++)
              QChip(i == 0 ? t('common.today') : fmtDayNum(days[i]),
                  selected: _dayOffset == i, onTap: () {
                setState(() {
                  _dayOffset = i;
                  final s = _slotsFor(i);
                  _pickupAt = s.isEmpty ? null : s.first;
                });
              }),
          ]),
          const Gap(8),
          if (shop.itinerant && slots.isNotEmpty) ...[
            Notice(t('booking.pickupPlace',
                {'place': shop.addressAt(days[_dayOffset])})),
            const Gap(8),
          ],
          if (slots.isEmpty)
            Text(t('booking.noSlots'), style: const TextStyle(color: C.muted))
          else
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in slots)
                QChip(fmtTime(s),
                    terra: true,
                    selected: _pickupAt == s,
                    onTap: () => setState(() => _pickupAt = s)),
            ]),
          const Gap(8),
          Text(t('booking.graceNote', {'n': kPickupGraceMinutes}),
              style: const TextStyle(color: C.muted, fontSize: 12.5)),
          const Gap(14),
          Semantics(
            liveRegion: true,
            child: AppCard(
              child: Row(children: [
                Text(t('booking.total'),
                    style: const TextStyle(color: C.muted)),
                const Spacer(),
                Text(money(_total),
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: C.greenDark)),
              ]),
            ),
          ),
          if (_selected.isEmpty) ...[
            const Gap(8),
            Text(
                t(_items.isEmpty
                    ? 'booking.addAtLeast'
                    : 'booking.selectAtLeast'),
                style: const TextStyle(color: C.muted, fontSize: 12.5))
          ],
          const Gap(14),
          QButton(_busy ? t('common.loading') : t('booking.confirm'),
              kind: BtnKind.terra,
              onPressed: canConfirm ? () => _confirm(app) : null),
        ],
      ],
    );
  }
}
