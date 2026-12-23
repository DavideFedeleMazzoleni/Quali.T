import 'models.dart';
import 'seed.dart';

int _toMin(String hhmm) =>
    int.parse(hhmm.substring(0, 2)) * 60 + int.parse(hhmm.substring(3, 5));
int _dayIndex(DateTime d) => d.weekday - 1; // lunedì = 0

/// Stato di apertura al momento [now].
OpenState openState(Shop shop, DateTime now) {
  final minutes = now.hour * 60 + now.minute;
  final today = shop.hours[_dayIndex(now)];
  for (final slot in today) {
    if (minutes >= _toMin(slot[0]) && minutes < _toMin(slot[1])) {
      return OpenState(open: true, until: slot[1]);
    }
  }
  for (final slot in today) {
    if (_toMin(slot[0]) > minutes) {
      return OpenState(open: false, nextDay: _dayIndex(now), nextFrom: slot[0]);
    }
  }
  for (var step = 1; step <= 7; step++) {
    final index = (_dayIndex(now) + step) % 7;
    if (shop.hours[index].isNotEmpty) {
      return OpenState(
          open: false, nextDay: index, nextFrom: shop.hours[index][0][0]);
    }
  }
  return const OpenState(open: false);
}

/// Fasce di ritiro da 30 minuti per [date], solo nel futuro (≥ 30 min da [now]) e dentro l'apertura.
List<DateTime> pickupSlots(Shop shop, DateTime date, DateTime now) {
  final slots = <DateTime>[];
  for (final range in shop.hours[_dayIndex(date)]) {
    for (var m = _toMin(range[0]); m + 30 <= _toMin(range[1]); m += 30) {
      final slot = DateTime(date.year, date.month, date.day, m ~/ 60, m % 60);
      if (!slot.isBefore(now.add(const Duration(minutes: 30)))) slots.add(slot);
    }
  }
  return slots;
}

bool isWithinHours(Shop shop, DateTime when) {
  final minutes = when.hour * 60 + when.minute;
  return shop.hours[_dayIndex(when)]
      .any((r) => minutes >= _toMin(r[0]) && minutes < _toMin(r[1]));
}

DateTime deadlineFor(DateTime pickup) =>
    pickup.add(const Duration(minutes: kPickupGraceMinutes));

/// Mezzanotte di oggi + [offset] giorni.
DateTime dayStart(int offset, DateTime now) =>
    DateTime(now.year, now.month, now.day + offset);

double finalPrice(Product product, Promotion? promo) {
  if (promo != null &&
      promo.type == 'percent' &&
      (promo.productId == null || promo.productId == product.id)) {
    return (product.price * (1 - promo.value / 100) * 100).round() / 100;
  }
  return product.price;
}

String normalizeText(String text) {
  const from = 'àáâäãåèéêëìíîïòóôöõùúûüçñ';
  const to = 'aaaaaaeeeeiiiiooooouuuucn';
  final lower = text.toLowerCase().replaceAll('ß', 'ss');
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    final i = from.indexOf(ch);
    buffer.write(i >= 0 ? to[i] : ch);
  }
  return buffer.toString();
}
