import 'package:flutter/material.dart';

import '../core/geo.dart';
import '../core/models.dart';
import '../core/seed.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../services/launch.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ListDetailScreen extends StatelessWidget {
  const ListDetailScreen({super.key, required this.listId});
  final String listId;

  Uri _mapsUri(List<RouteStop> stops) {
    final last = stops.last.point;
    final via = stops
        .take(stops.length - 1)
        .map((s) => '${s.point.lat},${s.point.lng}')
        .join('|');
    return Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${last.lat},${last.lng}',
      if (via.isNotEmpty) 'waypoints': via,
      'travelmode': 'walking',
    });
  }

  void _showRoute(BuildContext context, AppState app, ShoppingList list) {
    final ids = list.items.map((i) => i.shopId).toSet();
    final shops = kShops.where((s) => ids.contains(s.id)).toList();
    final stops = orderStops(app.refPoint, shops);
    final totalKm = stops.fold<double>(0, (s, e) => s + e.legKm);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.creamLight,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(children: [
                Expanded(
                    child: Text(t('lists.routeTitle'),
                        style: display(21, weight: FontWeight.w600))),
                IconButton(
                    tooltip: t('common.close'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(ctx).pop()),
              ]),
              Text(t('lists.routeFrom', {'place': app.locationLabel}),
                  style: const TextStyle(color: C.muted, fontSize: 12.5)),
              const Gap(10),
              for (var n = 0; n < stops.length; n++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Row(children: [
                      ExcludeSemantics(
                        child: Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                              color: C.terra, shape: BoxShape.circle),
                          child: Text('${n + 1}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(stops[n].shop.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              Text(
                                  stops[n].shop.itinerant
                                      ? '${weekdayName(stops[n].day.weekday - 1, long: true)}: ${stops[n].shop.addressAt(stops[n].day)}'
                                      : '${stops[n].shop.street}, ${stops[n].shop.number}',
                                  style: const TextStyle(
                                      color: C.muted, fontSize: 12.5)),
                            ]),
                      ),
                      Text('+${formatKm(stops[n].legKm)}',
                          style:
                              const TextStyle(color: C.muted, fontSize: 12.5)),
                    ]),
                  ),
                ),
              const Gap(4),
              Text(t('lists.routeTotal', {'km': totalKm.toStringAsFixed(1)}),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const Gap(12),
              QButton(t('lists.openMaps'),
                  onPressed: stops.isEmpty
                      ? null
                      : () => openExternal(_mapsUri(stops))),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final list = app.lists.where((l) => l.id == listId).firstOrNull;
    if (list == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.of(context).maybePop();
      });
      return const Scaffold(backgroundColor: C.cream);
    }
    final offline = app.offline;
    final shopIds = list.items.map((i) => i.shopId).toSet().toList();
    String shopName(String id) => kShops.firstWhere((s) => s.id == id).name;

    return SheetScaffold(
      title: list.name,
      actions: [
        HeaderIconButton(
            icon: Icons.edit_outlined,
            label: t('lists.editTitle'),
            onPressed:
                offline ? null : () => openListEdit(context, listId: list.id)),
      ],
      bottom: list.items.isEmpty
          ? null
          : Row(children: [
              Expanded(
                  child: QButton(t('lists.calcRoute'),
                      icon: Icons.alt_route_rounded,
                      onPressed: () => _showRoute(context, app, list))),
              const SizedBox(width: 10),
              HeaderIconButton(
                  icon: Icons.add_rounded,
                  label: t('lists.addProducts'),
                  terra: true,
                  onPressed: offline
                      ? null
                      : () => openListEdit(context, listId: list.id)),
            ]),
      children: [
        if (offline) ...[Notice(t('lists.offlineReadOnly')), const Gap(12)],
        SectionTitle(t('lists.toBuy')),
        const Gap(10),
        if (list.items.isEmpty)
          EmptyState(
              img: '🛒',
              title: t('lists.emptyList'),
              action: QButton(t('lists.addProducts'),
                  block: false,
                  onPressed: () => openListEdit(context, listId: list.id))),
        for (final i in list.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              accent: C.terra,
              padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
              child: Row(children: [
                imgThumb(i.img, tint: tintOf(i.productId)),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => openProduct(context, i.productId),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(i.name,
                              style: const TextStyle(
                                  color: C.greenDark,
                                  fontWeight: FontWeight.w700)),
                          Text('${i.shopName} · ${money(i.price * i.qty)}',
                              style: const TextStyle(
                                  color: C.muted, fontSize: 12.5)),
                        ]),
                  ),
                ),
                QtyStepper(
                  value: i.qty,
                  minusLabel: t('lists.less', {'name': i.name}),
                  plusLabel: t('lists.more', {'name': i.name}),
                  onMinus: (offline || i.qty <= 1)
                      ? null
                      : () => app.setQty(list.id, i.productId, i.qty - 1),
                  onPlus: offline
                      ? null
                      : () => app.setQty(list.id, i.productId, i.qty + 1),
                ),
                IconButton(
                  tooltip: t('lists.removeItem', {'name': i.name}),
                  icon:
                      const Icon(Icons.close_rounded, size: 20, color: C.muted),
                  onPressed: offline
                      ? null
                      : () => app.removeItem(list.id, i.productId),
                ),
              ]),
            ),
          ),
        if (list.items.isNotEmpty) ...[
          const Gap(4),
          Semantics(
            liveRegion: true,
            child: AppCard(
              child: Row(children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t('lists.estimated'),
                      style: const TextStyle(color: C.muted)),
                  Text(money(list.total),
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: C.greenDark)),
                ]),
                const Spacer(),
                Text(t('lists.itemsCount', {'n': list.count}),
                    style: const TextStyle(color: C.muted)),
              ]),
            ),
          ),
          const Gap(18),
          SectionTitle(t('lists.bookByShop')),
          const Gap(8),
          for (final id in shopIds)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: QButton(t('lists.bookAt', {'shop': shopName(id)}),
                  kind: BtnKind.ghost,
                  onPressed: () =>
                      openNewReservation(context, shopId: id, listId: list.id)),
            ),
        ],
      ],
    );
  }
}
