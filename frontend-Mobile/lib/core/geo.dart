import 'dart:math' as math;

import 'models.dart';

/// Distanza in km (formula di haversine).
double distanceKm(LatLngPoint a, LatLngPoint b) {
  double rad(double deg) => deg * math.pi / 180;
  final dLat = rad(b.lat - a.lat);
  final dLng = rad(b.lng - a.lng);
  final h = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(a.lat)) *
          math.cos(rad(b.lat)) *
          math.pow(math.sin(dLng / 2), 2);
  return 6371 * 2 * math.asin(math.sqrt(h));
}

String formatKm(double? km) {
  if (km == null) return '';
  if (km < 1) return '${(km * 10).round() * 100} m';
  return '${km.toStringAsFixed(1)} km';
}

class RouteStop {
  RouteStop(this.shop, this.legKm, this.point, this.day);
  final Shop shop;
  final LatLngPoint point;

  /// Giorno in cui trovare il negozio in quel punto.
  final DateTime day;
  final double legKm;
}

/// Percorso a vicini più prossimi a partire dall'origine.
/// I negozi itineranti contano dove si trovano al prossimo giorno di apertura.
List<RouteStop> orderStops(LatLngPoint origin, List<Shop> stops,
    {DateTime? now}) {
  final at = now ?? DateTime.now();
  LatLngPoint pointOf(Shop s) => s.pointAt(s.visitDay(at));
  final remaining = List<Shop>.from(stops);
  final route = <RouteStop>[];
  var current = origin;
  while (remaining.isNotEmpty) {
    var best = 0;
    for (var i = 1; i < remaining.length; i++) {
      if (distanceKm(current, pointOf(remaining[i])) <
          distanceKm(current, pointOf(remaining[best]))) {
        best = i;
      }
    }
    final next = remaining.removeAt(best);
    final point = pointOf(next);
    route.add(RouteStop(
        next, distanceKm(current, point), point, next.visitDay(at)));
    current = point;
  }
  return route;
}
