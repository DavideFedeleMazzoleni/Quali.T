import 'package:flutter/material.dart';

import '../core/geo.dart';
import '../core/models.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/location_sheet.dart';
import '../widgets/map_view.dart';

class ShopMapScreen extends StatefulWidget {
  const ShopMapScreen(
      {super.key,
      this.query = '',
      this.openNow = false,
      this.near = false,
      this.top = false});
  final String query;
  final bool openNow;
  final bool near;
  final bool top;
  @override
  State<ShopMapScreen> createState() => _ShopMapScreenState();
}

class _ShopMapScreenState extends State<ShopMapScreen> {
  String _selectedId = '';
  int _reload = 0;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return SheetScaffold(
      title: t('map.title'),
      actions: [
        HeaderIconButton(
            icon: Icons.my_location_rounded,
            label: t('location.change'),
            onPressed: () => showLocationSheet(context)),
        HeaderIconButton(
            icon: Icons.refresh_rounded,
            label: t('common.refresh'),
            onPressed: () => setState(() => _reload++)),
      ],
      body: LoaderBuilder<List<ShopInfo>>(
        reloadKey: '$_reload|${app.reference.lat}|${app.reference.lng}',
        skeleton:
            const Center(child: CircularProgressIndicator(color: C.header)),
        load: () => app.api.searchShops(
            q: widget.query,
            openNow: widget.openNow,
            maxKm: widget.near ? 1.5 : null,
            minRating: widget.top ? 4.5 : 0,
            ref: app.refPoint),
        builder: (context, shops, _) {
          final selected =
              shops.where((s) => s.shop.id == _selectedId).firstOrNull;
          return Stack(
            children: [
              Positioned.fill(
                child: ShopMap(
                  shops: shops,
                  center: app.refPoint,
                  selectedId: _selectedId,
                  onSelect: (id) => setState(() => _selectedId = id),
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 14,
                child: selected == null
                    ? Notice(t('map.hint', {'n': shops.length}))
                    : AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Expanded(
                                  child: Text(selected.shop.name,
                                      style: const TextStyle(
                                          color: C.greenDark,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700))),
                              IconButton(
                                  tooltip: t('common.close'),
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () =>
                                      setState(() => _selectedId = '')),
                            ]),
                            Text.rich(
                              TextSpan(children: [
                                TextSpan(
                                    text: selected.status.open
                                        ? t('shop.open')
                                        : t('shop.closed'),
                                    style: TextStyle(
                                        color: selected.status.open
                                            ? C.openGreen
                                            : C.danger,
                                        fontWeight: FontWeight.w700)),
                                TextSpan(
                                    text: ' · ${statusText(selected.status)}',
                                    style: const TextStyle(color: C.muted)),
                              ]),
                              style: const TextStyle(fontSize: 13),
                            ),
                            Text(
                                '${selected.shop.addressAt(selected.shop.visitDay(DateTime.now()))} · ${formatKm(selected.distance)}',
                                style: const TextStyle(
                                    color: C.muted, fontSize: 12.5)),
                            const Gap(10),
                            QButton(t('shop.details'),
                                small: true,
                                onPressed: () =>
                                    openShop(context, selected.shop.id)),
                          ],
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
