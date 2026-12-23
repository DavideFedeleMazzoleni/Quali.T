import 'dart:async';

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/location_sheet.dart';

class ShopSearchScreen extends StatefulWidget {
  const ShopSearchScreen({super.key, this.initialQuery = ''});
  final String initialQuery;
  @override
  State<ShopSearchScreen> createState() => _ShopSearchScreenState();
}

class _ShopSearchScreenState extends State<ShopSearchScreen> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialQuery);
  Timer? _debounce;
  late String _query = widget.initialQuery;
  bool _open = false;
  bool _near = false;
  bool _top = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _query = value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final none = !_open && !_near && !_top;
    return SheetScaffold(
      title: t('shops.title'),
      bottom: QButton(t('shops.showMap'),
          icon: Icons.map_outlined,
          onPressed: () => openMap(context,
              query: _query, openNow: _open, near: _near, top: _top)),
      children: [
        Row(
          children: [
            Expanded(
                child: SearchBox(
                    controller: _controller,
                    hint: t('shops.searchPlaceholder'),
                    onChanged: _onChanged)),
            const SizedBox(width: 10),
            HeaderIconButton(
                icon: Icons.my_location_rounded,
                label: t('location.change'),
                terra: true,
                onPressed: () => showLocationSheet(context)),
          ],
        ),
        const Gap(8),
        Row(children: [
          const Icon(Icons.place_outlined, size: 15, color: C.muted),
          const SizedBox(width: 4),
          Expanded(
              child: Text(app.locationLabel,
                  style: const TextStyle(color: C.muted, fontSize: 12.5))),
        ]),
        const Gap(10),
        ChipScroller(children: [
          QChip(t('common.all'),
              selected: none,
              onTap: () => setState(() => _open = _near = _top = false)),
          QChip(t('shops.openNow'),
              selected: _open, onTap: () => setState(() => _open = !_open)),
          QChip(t('shops.near'),
              selected: _near, onTap: () => setState(() => _near = !_near)),
          QChip('4.5★+',
              selected: _top, onTap: () => setState(() => _top = !_top)),
        ]),
        const Gap(8),
        LoaderBuilder<List<ShopInfo>>(
          reloadKey:
              '$_query|$_open|$_near|$_top|${app.reference.lat}|${app.reference.lng}',
          load: () => app.api.searchShops(
              q: _query,
              openNow: _open,
              maxKm: _near ? 1.5 : null,
              minRating: _top ? 4.5 : 0,
              ref: app.refPoint),
          builder: (context, shops, _) {
            if (shops.isEmpty)
              return EmptyState(
                  img: '🏪',
                  title: t('shops.none'),
                  text: t('common.changeFilters'));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                    liveRegion: true,
                    child: Text(t('shops.count', {'n': shops.length}),
                        style:
                            const TextStyle(color: C.muted, fontSize: 12.5))),
                const Gap(8),
                for (final info in shops)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ShopCard(info: info)),
              ],
            );
          },
        ),
      ],
    );
  }
}
