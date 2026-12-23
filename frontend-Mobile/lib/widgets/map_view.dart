import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/models.dart';
import '../i18n/i18n.dart';
import '../theme.dart';

/// Mappa OpenStreetMap con i negozi. Senza rete restano lo sfondo neutro e i segnaposto.
class ShopMap extends StatefulWidget {
  const ShopMap(
      {super.key,
      required this.shops,
      required this.center,
      required this.selectedId,
      required this.onSelect});
  final List<ShopInfo> shops;
  final LatLngPoint center;
  final String selectedId;
  final ValueChanged<String> onSelect;
  @override
  State<ShopMap> createState() => _ShopMapState();
}

class _ShopMapState extends State<ShopMap> {
  final MapController _controller = MapController();

  LatLng _at(ShopInfo info) {
    final p = info.shop.pointAt(info.shop.visitDay(DateTime.now()));
    return LatLng(p.lat, p.lng);
  }

  @override
  void didUpdateWidget(ShopMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedId != oldWidget.selectedId &&
        widget.selectedId.isNotEmpty) {
      final shop =
          widget.shops.where((s) => s.shop.id == widget.selectedId).firstOrNull;
      if (shop != null) {
        _controller.move(_at(shop), 15.5);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = LatLng(widget.center.lat, widget.center.lng);
    final points = [
      me,
      ...widget.shops.map(_at)
    ];
    final hasSpread = points.length > 1 &&
        points.any(
            (p) => p.latitude != me.latitude || p.longitude != me.longitude);

    return Semantics(
      label: t('map.label'),
      child: FlutterMap(
        mapController: _controller,
        options: MapOptions(
          initialCenter: me,
          initialZoom: 14,
          minZoom: 5,
          maxZoom: 18,
          initialCameraFit: hasSpread
              ? CameraFit.bounds(
                  bounds: LatLngBounds.fromPoints(points),
                  padding: const EdgeInsets.all(48),
                  maxZoom: 15)
              : null,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'it.quali_t.app',
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: me,
                width: 22,
                height: 22,
                child: Container(
                  decoration: BoxDecoration(
                      color: const Color(0xFF1F5FBF),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3)),
                ),
              ),
              for (final info in widget.shops)
                Marker(
                  point: _at(info),
                  width: 48,
                  height: 48,
                  alignment: Alignment.topCenter,
                  child: Semantics(
                    button: true,
                    label: info.shop.name,
                    child: GestureDetector(
                      onTap: () => widget.onSelect(info.shop.id),
                      child: Icon(
                        Icons.location_on_rounded,
                        size: info.shop.id == widget.selectedId ? 46 : 38,
                        color: info.shop.id == widget.selectedId
                            ? C.greenDark
                            : C.terra,
                        shadows: const [
                          Shadow(color: Colors.black38, blurRadius: 4)
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          RichAttributionWidget(
            attributions: [TextSourceAttribution('OpenStreetMap contributors')],
          ),
        ],
      ),
    );
  }
}
