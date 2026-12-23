import 'dart:convert';

import 'geo.dart';
import 'models.dart';
import 'seed.dart';
import 'sha256.dart';
import 'shops_util.dart';
import 'storage.dart';

class ApiException implements Exception {
  ApiException(this.code, [this.details = const {}]);
  final String code;
  final Map<String, Object?> details;
  @override
  String toString() => 'ApiException($code)';
}

class OfflineException extends ApiException {
  OfflineException() : super('offline');
}

class StockShortage {
  const StockShortage(this.productId, this.name, this.available);
  final String productId;
  final String name;
  final int available;
}

class StockException extends ApiException {
  StockException(this.shortages) : super('stock');
  final List<StockShortage> shortages;
}

class ReviewResult {
  const ReviewResult({required this.reported});
  final bool reported;
}

class ProductDetail {
  const ProductDetail(this.info, this.shop);
  final ProductInfo info;
  final ShopInfo shop;
}

const _dbKey = 'qualit-m-db';

/// "Server" simulato: persiste su [KeyValueStore] con latenza realistica e le stesse regole di D1.
/// Ogni metodo ha la forma delle future chiamate HTTPS al backend: basta sostituirne il corpo.
class MockApi {
  MockApi(
    this.store, {
    bool Function()? isOnline,
    Duration Function()? latency,
    DateTime Function()? now,
  })  : isOnline = isOnline ?? (() => true),
        latency = latency ?? (() => const Duration(milliseconds: 250)),
        now = now ?? DateTime.now {
    _load();
  }

  final KeyValueStore store;
  final bool Function() isOnline;
  final Duration Function() latency;
  final DateTime Function() now;

  late List<AppUser> _users;
  late List<String> _shopEmails;
  late List<Reservation> _reservations;
  late List<ReviewEntry> _reviews;
  late List<Map<String, dynamic>> _reports;
  int _counter = 0;

  // ---------------- persistenza ----------------

  String _id(String prefix) =>
      '$prefix${now().millisecondsSinceEpoch}${_counter++}';

  void _load() {
    final raw = store.read(_dbKey);
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        _users = (j['users'] as List)
            .map((e) => AppUser.fromJson(e as Map<String, dynamic>))
            .toList();
        _shopEmails =
            (j['shopEmails'] as List).map((e) => e as String).toList();
        _reservations = (j['reservations'] as List)
            .map((e) => Reservation.fromJson(e as Map<String, dynamic>))
            .toList();
        _reviews = (j['reviews'] as List)
            .map((e) => ReviewEntry.fromJson(e as Map<String, dynamic>))
            .toList();
        _reports = (j['reports'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        return;
      } catch (_) {
        // dati corrotti: si riparte dai dati demo
      }
    }
    _seed();
    _save();
  }

  void _save() {
    store.write(
      _dbKey,
      jsonEncode({
        'users': _users.map((u) => u.toJson()).toList(),
        'shopEmails': _shopEmails,
        'reservations': _reservations.map((r) => r.toJson()).toList(),
        'reviews': _reviews.map((r) => r.toJson()).toList(),
        'reports': _reports,
      }),
    );
  }

  DateTime _roundHalfHour(DateTime d) {
    final base = DateTime(d.year, d.month, d.day, d.hour);
    return d.minute < 30
        ? base.add(const Duration(minutes: 30))
        : base.add(const Duration(hours: 1));
  }

  String _code() {
    const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    final seed = now().microsecondsSinceEpoch + _counter++ * 7919;
    String l(int n) => letters[(seed ~/ (n + 1)) % letters.length];
    return '${l(3)}${seed % 10}${l(5)}${(seed ~/ 10) % 10}-${10 + (seed ~/ 100) % 90}';
  }

  void _seed() {
    final hash = sha256Hex('Quali2026!');
    final demo = AppUser(
      id: 'u1',
      email: 'mario.rossi@email.it',
      name: 'Mario',
      surname: 'Rossi',
      phone: '+39 340 123 4567',
      address: 'Via Sommarive, 5, Trento TN',
      passwordHash: hash,
      rating: 4.6,
      verified: true,
    );
    final blocked = AppUser(
      id: 'u2',
      email: 'lucia.bianchi@email.it',
      name: 'Lucia',
      surname: 'Bianchi',
      phone: '+39 340 123 4567',
      address: 'Via Sommarive, 5, Trento TN',
      passwordHash: hash,
      rating: 2.4,
      verified: true,
    );
    _users = [demo, blocked];
    _shopEmails = [
      'rossi@macelleria.it'
    ]; // account negozio che può coincidere con quello di un cittadino (RF1)
    final n = now();
    final soon = _roundHalfHour(n.add(const Duration(hours: 2)));
    final tomorrow = _roundHalfHour(n.add(const Duration(days: 1, hours: 10)));
    final past3 = n.subtract(const Duration(days: 3));
    final past12 = n.subtract(const Duration(days: 12));
    _reservations = [
      Reservation(
          id: 'b1',
          userId: 'u1',
          shopId: 's1',
          code: 'A7K2-94',
          createdAt: n.subtract(const Duration(hours: 1)),
          pickupAt: soon,
          deadlineAt: deadlineFor(soon),
          items: [
            OrderItem(productId: 'p1', qty: 2),
            OrderItem(productId: 'p3', qty: 1)
          ]),
      Reservation(
          id: 'b2',
          userId: 'u1',
          shopId: 's2',
          code: 'F3M8-21',
          createdAt: n.subtract(const Duration(minutes: 30)),
          pickupAt: tomorrow,
          deadlineAt: deadlineFor(tomorrow),
          items: [OrderItem(productId: 'p5', qty: 3)]),
      Reservation(
          id: 'b3',
          userId: 'u1',
          shopId: 's3',
          code: 'P9D4-57',
          createdAt: n.subtract(const Duration(days: 4)),
          pickupAt: past3,
          deadlineAt: deadlineFor(past3),
          items: [
            OrderItem(productId: 'p9', qty: 1),
            OrderItem(productId: 'p10', qty: 2)
          ],
          status: 'completed'),
      Reservation(
          id: 'b4',
          userId: 'u1',
          shopId: 's5',
          code: 'Q2L6-38',
          createdAt: n.subtract(const Duration(days: 13)),
          pickupAt: past12,
          deadlineAt: deadlineFor(past12),
          items: [OrderItem(productId: 'p17', qty: 1)],
          status: 'expired'),
    ];
    _reviews = [];
    _reports = [];
  }

  /// Segna come scadute le prenotazioni oltre il termine e ripristina le disponibilità (UC-09).
  void _sweep() {
    var changed = false;
    for (final r in _reservations) {
      if (r.status == 'active' && r.deadlineAt.isBefore(now())) {
        r.status = 'expired';
        final user = _users.where((u) => u.id == r.userId).firstOrNull;
        if (user != null)
          user.rating = (((user.rating - 0.6) * 10).round() / 10)
              .clamp(1.0, 5.0)
              .toDouble();
        changed = true;
      }
    }
    if (changed) _save();
  }

  Future<T> _remote<T>(T Function() fn) async {
    if (!isOnline()) throw OfflineException();
    await Future<void>.delayed(latency());
    return fn();
  }

  // ---------------- catalogo ----------------

  static const _baseRating = <String, List<num>>{
    's1': [4.7, 128],
    's2': [4.6, 84],
    's3': [4.9, 210],
    's4': [4.4, 56],
    's5': [4.8, 97],
    's6': [4.5, 41],
    's7': [4.6, 73],
    's8': [4.3, 35],
    's9': [4.7, 22],
  };

  ({double average, int count, List<RatingBucket> distribution}) _ratingStats(
      String shopId) {
    final base = _baseRating[shopId] ?? const <num>[4.5, 10];
    final extra = _reviews.where((r) => r.shopId == shopId).toList();
    final count = base[1].toInt() + extra.length;
    final avg =
        (base[0] * base[1] + extra.fold<int>(0, (s, r) => s + r.rating)) /
            count;
    final high = ((avg - 3.2) / 1.8).clamp(0.3, 0.88).toDouble();
    final low = 1 - high;
    final dist = <RatingBucket>[
      RatingBucket(5, high),
      RatingBucket(4, low * 0.55),
      RatingBucket(3, low * 0.25),
      RatingBucket(2, low * 0.12),
      RatingBucket(1, low * 0.08),
    ];
    return (average: (avg * 10).round() / 10, count: count, distribution: dist);
  }

  List<ReviewItem> _reviewsFor(String shopId) {
    final n = now();
    final seeded = kSeedReviews.where((r) => r.shopId == shopId).map((r) =>
        ReviewItem(
            id: r.id,
            rating: r.rating,
            text: r.text,
            author: r.author,
            createdAt: n.subtract(Duration(days: r.daysAgo))));
    final own = _reviews.where((r) => r.shopId == shopId).map((r) => ReviewItem(
        id: r.id,
        rating: r.rating,
        text: r.text,
        author: 'M.',
        createdAt: r.createdAt));
    return [...own, ...seeded]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  int _reservedQty(String productId) {
    var total = 0;
    for (final r in _reservations.where((r) => r.status == 'active')) {
      for (final i in r.items.where((i) => i.productId == productId)) {
        total += i.qty;
      }
    }
    return total;
  }

  Promotion? _activePromo(String shopId, String? productId) {
    final n = now();
    for (final p in kPromotions) {
      if (p.shopId != shopId) continue;
      if (p.productId != productId) continue;
      final start = dayStart(p.start, n);
      final end = dayStart(p.end + 1, n);
      if (!start.isAfter(n) && n.isBefore(end)) return p;
    }
    return null;
  }

  ShopInfo _shopInfo(Shop shop, LatLngPoint? ref) {
    final stats = _ratingStats(shop.id);
    return ShopInfo(
      shop: shop,
      distance: ref == null
          ? null
          : distanceKm(ref, shop.pointAt(shop.visitDay(now()))),
      status: openState(shop, now()),
      rating: stats.average,
      reviewCount: stats.count,
    );
  }

  ProductInfo _productInfo(Product product, LatLngPoint? ref) {
    final shop = kShops.firstWhere((s) => s.id == product.shopId);
    final promo = _activePromo(product.shopId, product.id);
    return ProductInfo(
      product: product,
      available: (product.qty - _reservedQty(product.id)).clamp(0, 1 << 30),
      promo: promo,
      finalPrice: finalPrice(product, promo),
      shop: ShopSummary(
          id: shop.id,
          name: shop.name,
          distance: ref == null
              ? null
              : distanceKm(ref, shop.pointAt(shop.visitDay(now())))),
    );
  }

  Future<List<ShopInfo>> searchShops(
      {String q = '',
      bool openNow = false,
      double? maxKm,
      double minRating = 0,
      LatLngPoint? ref}) {
    return _remote(() {
      _sweep();
      final query = normalizeText(q.trim());
      final result = kShops.map((s) => _shopInfo(s, ref)).where((info) {
        if (openNow && !info.status.open) return false;
        if (maxKm != null && info.distance != null && info.distance! > maxKm)
          return false;
        if (info.rating < minRating) return false;
        if (query.isEmpty) return true;
        final products = kProducts.where((p) => p.shopId == info.shop.id);
        final haystack = normalizeText([
          info.shop.name,
          info.shop.baseAddress,
          for (final s in info.shop.stops.values) s.label,
          for (final p in products) ...[p.name, ...p.tags]
        ].join(' '));
        return haystack.contains(query);
      }).toList();
      // RNF9: nessuna sponsorizzazione; conta solo la distanza.
      result.sort((a, b) {
        final byDistance = (a.distance ?? 0).compareTo(b.distance ?? 0);
        return byDistance != 0
            ? byDistance
            : a.shop.name.compareTo(b.shop.name);
      });
      return result;
    });
  }

  /// [sort]: relevance | price | distance
  Future<List<ProductInfo>> searchProducts({
    String q = '',
    String category = '',
    List<String> excludeAllergens = const [],
    double? maxPrice,
    double? maxKm,
    String shopId = '',
    bool onlyPromo = false,
    String sort = 'relevance',
    LatLngPoint? ref,
  }) {
    return _remote(() {
      _sweep();
      final query = normalizeText(q.trim());
      final scored = <(ProductInfo, int)>[];
      for (final p
          in kProducts.where((p) => shopId.isEmpty || p.shopId == shopId)) {
        final info = _productInfo(p, ref);
        if (category.isNotEmpty && p.category != category) continue;
        if (excludeAllergens.any(p.allergens.contains)) continue;
        if (maxPrice != null && info.finalPrice > maxPrice) continue;
        if (maxKm != null &&
            info.shop.distance != null &&
            info.shop.distance! > maxKm) continue;
        if (onlyPromo && info.promo == null) continue;
        var score = 0;
        if (query.isNotEmpty) {
          final name = normalizeText(p.name);
          if (name.startsWith(query)) {
            score = 4;
          } else if (name.contains(query)) {
            score = 3;
          } else if (normalizeText(p.tags.join(' ')).contains(query)) {
            score = 2;
          } else if (normalizeText(info.shop.name).contains(query)) {
            score = 1;
          } else {
            continue;
          }
        }
        scored.add((info, score));
      }
      scored.sort((a, b) {
        if (sort == 'price') return a.$1.finalPrice.compareTo(b.$1.finalPrice);
        if (sort == 'distance')
          return (a.$1.shop.distance ?? 0).compareTo(b.$1.shop.distance ?? 0);
        final byScore = b.$2.compareTo(a.$2);
        if (byScore != 0) return byScore;
        final byDistance =
            (a.$1.shop.distance ?? 0).compareTo(b.$1.shop.distance ?? 0);
        return byDistance != 0
            ? byDistance
            : a.$1.product.name.compareTo(b.$1.product.name);
      });
      return scored.map((e) => e.$1).toList();
    });
  }

  Future<ShopDetail> getShop(String id, {LatLngPoint? ref}) {
    return _remote(() {
      _sweep();
      final shop = kShops.where((s) => s.id == id).firstOrNull;
      if (shop == null) throw ApiException('not-found');
      final stats = _ratingStats(id);
      return ShopDetail(
        info: _shopInfo(shop, ref),
        average: stats.average,
        count: stats.count,
        distribution: stats.distribution,
        reviews: _reviewsFor(id),
        products: kProducts
            .where((p) => p.shopId == id)
            .map((p) => _productInfo(p, ref))
            .toList(),
      );
    });
  }

  Future<ProductDetail> getProduct(String id, {LatLngPoint? ref}) {
    return _remote(() {
      _sweep();
      final product = kProducts.where((p) => p.id == id).firstOrNull;
      if (product == null) throw ApiException('not-found');
      final shop = kShops.firstWhere((s) => s.id == product.shopId);
      return ProductDetail(_productInfo(product, ref), _shopInfo(shop, ref));
    });
  }

  Future<List<PromoInfo>> getPromotions({LatLngPoint? ref}) {
    return _remote(() {
      final n = now();
      final list = <PromoInfo>[];
      for (final p in kPromotions) {
        if (dayStart(p.start, n).isAfter(n) ||
            !n.isBefore(dayStart(p.end + 1, n))) continue;
        final shop = kShops.firstWhere((s) => s.id == p.shopId);
        final product = p.productId == null
            ? null
            : kProducts.firstWhere((x) => x.id == p.productId);
        final endsAt =
            dayStart(p.end + 1, n).subtract(const Duration(milliseconds: 1));
        final daysLeft =
            (dayStart(p.end + 1, n).difference(n).inHours / 24).ceil();
        list.add(PromoInfo(
          promo: p,
          shop: ShopSummary(
              id: shop.id,
              name: shop.name,
              distance: ref == null
                  ? null
                  : distanceKm(ref, shop.pointAt(shop.visitDay(n)))),
          productId: product?.id,
          productName: product?.name,
          endsAt: endsAt,
          expiring: daysLeft <= 2,
        ));
      }
      list.sort((a, b) => a.endsAt.compareTo(b.endsAt));
      return list;
    });
  }

  // ---------------- account ----------------

  static final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  Future<AppUser> register(
      {required String name,
      required String surname,
      required String email,
      required String password,
      String address = ''}) {
    return _remote(() {
      final clean = email.trim().toLowerCase();
      if (name.trim().isEmpty ||
          surname.trim().isEmpty ||
          clean.isEmpty ||
          password.isEmpty) throw ApiException('missing-fields');
      if (!_emailRe.hasMatch(clean)) throw ApiException('invalid-email');
      if (password.length < 8) throw ApiException('weak-password');
      // RF1: l'unicità vale solo tra account cittadino; un'e-mail già usata da un negozio è ammessa.
      if (_users.any((u) => u.email == clean))
        throw ApiException('email-taken');
      final user = AppUser(
        id: _id('u'),
        email: clean,
        name: name.trim(),
        surname: surname.trim(),
        address: address.trim(),
        passwordHash: sha256Hex(password),
        sharedWithShop: _shopEmails.contains(clean),
      );
      _users.add(user);
      _save();
      return user.copy();
    });
  }

  /// Simula il click sul link ricevuto via e-mail (UC-04, passo 4).
  Future<AppUser> verifyEmail(String userId) {
    return _remote(() {
      final user = _users.where((u) => u.id == userId).firstOrNull;
      if (user == null) throw ApiException('not-found');
      user.verified = true;
      _save();
      return user.copy();
    });
  }

  Future<AppUser> login({required String email, required String password}) {
    return _remote(() {
      final user = _users
          .where((u) => u.email == email.trim().toLowerCase())
          .firstOrNull;
      if (user == null || user.passwordHash != sha256Hex(password))
        throw ApiException('bad-credentials');
      if (!user.verified)
        throw ApiException('not-verified', {'userId': user.id});
      return user.copy();
    });
  }

  /// Accesso/registrazione con Google. Il token va verificato lato server.
  Future<AppUser> googleLogin({required String email, String? name}) {
    return _remote(() {
      final clean = email.toLowerCase();
      var user = _users.where((u) => u.email == clean).firstOrNull;
      if (user == null) {
        final parts =
            (name == null || name.isEmpty ? clean.split('@').first : name)
                .split(' ');
        user = AppUser(
          id: _id('u'),
          email: clean,
          name: parts.first,
          surname: parts.skip(1).join(' '),
          verified: true,
          google: true,
        );
        _users.add(user);
      } else {
        user.google = true;
        user.verified = true;
      }
      _save();
      return user.copy();
    });
  }

  /// Lettura locale (disponibile anche offline).
  AppUser? getUser(String id) {
    _sweep();
    return _users.where((u) => u.id == id).firstOrNull?.copy();
  }

  Future<AppUser> updateProfile(String id,
      {String? name,
      String? surname,
      String? phone,
      String? address,
      bool? notifOffers,
      bool? notifEmail,
      bool? notifSms}) {
    return _remote(() {
      final user = _users.where((u) => u.id == id).firstOrNull;
      if (user == null) throw ApiException('not-found');
      user.name = name ?? user.name;
      user.surname = surname ?? user.surname;
      user.phone = phone ?? user.phone;
      user.address = address ?? user.address;
      user.notifOffers = notifOffers ?? user.notifOffers;
      user.notifEmail = notifEmail ?? user.notifEmail;
      user.notifSms = notifSms ?? user.notifSms;
      _save();
      return user.copy();
    });
  }

  // ---------------- prenotazioni ----------------

  ReservationView _expand(Reservation r) {
    final shop = kShops.firstWhere((s) => s.id == r.shopId);
    final lines = <ReservationLine>[];
    for (final item in r.items) {
      final product = kProducts.firstWhere((p) => p.id == item.productId);
      final promo = _activePromo(product.shopId, product.id);
      lines.add(ReservationLine(
          productId: product.id,
          qty: item.qty,
          name: product.name,
          unit: product.unit,
          img: product.img,
          unitPrice: finalPrice(product, promo)));
    }
    final total =
        (lines.fold<double>(0, (s, l) => s + l.unitPrice * l.qty) * 100)
                .round() /
            100;
    return ReservationView(
        reservation: r,
        shopName: shop.name,
        shopAddress: shop.addressAt(r.pickupAt),
        shopPhone: shop.phone,
        lines: lines,
        total: total);
  }

  Future<List<ReservationView>> listReservations(String userId) {
    return _remote(() {
      _sweep();
      final list =
          _reservations.where((r) => r.userId == userId).map(_expand).toList();
      list.sort(
          (a, b) => b.reservation.pickupAt.compareTo(a.reservation.pickupAt));
      return list;
    });
  }

  Future<ReservationView> getReservation(String id) {
    return _remote(() {
      _sweep();
      final r = _reservations.where((r) => r.id == id).firstOrNull;
      if (r == null) throw ApiException('not-found');
      return _expand(r);
    });
  }

  Future<ReservationView> createReservation(String userId,
      {required String shopId,
      required List<OrderItem> items,
      required DateTime pickupAt}) {
    return _remote(() {
      _sweep();
      final user = _users.where((u) => u.id == userId).firstOrNull;
      if (user == null) throw ApiException('unauthorized');
      if (!user.verified) throw ApiException('not-verified');
      // AC-US05-03: utente sotto la soglia di valutazione → prenotazione bloccata
      if (user.rating < kRatingBlockThreshold) {
        throw ApiException('blocked',
            {'rating': user.rating, 'threshold': kRatingBlockThreshold});
      }
      final shop = kShops.where((s) => s.id == shopId).firstOrNull;
      if (shop == null || items.isEmpty) throw ApiException('invalid');
      if (pickupAt.isBefore(now().add(const Duration(minutes: 15))))
        throw ApiException('past-time');
      if (!isWithinHours(shop, pickupAt)) throw ApiException('closed');

      // AC-US05-01: disponibilità effettiva per ogni prodotto
      final short = <StockShortage>[];
      for (final item in items) {
        final product = kProducts
            .where((p) => p.id == item.productId && p.shopId == shopId)
            .firstOrNull;
        if (product == null) throw ApiException('invalid');
        final available =
            (product.qty - _reservedQty(product.id)).clamp(0, 1 << 30);
        if (item.qty > available)
          short.add(StockShortage(product.id, product.name, available));
      }
      if (short.isNotEmpty) throw StockException(short);

      final reservation = Reservation(
        id: _id('b'),
        userId: userId,
        shopId: shopId,
        code: _code(),
        createdAt: now(),
        pickupAt: pickupAt,
        deadlineAt: deadlineFor(pickupAt),
        items: items
            .map((i) => OrderItem(productId: i.productId, qty: i.qty))
            .toList(),
      );
      _reservations.add(reservation);
      _save();
      return _expand(reservation);
    });
  }

  Future<ReservationView> cancelReservation(String id) {
    return _remote(() {
      final r = _reservations.where((r) => r.id == id).firstOrNull;
      if (r == null || r.status != 'active') throw ApiException('invalid');
      r.status = 'cancelled';
      _save();
      return _expand(r);
    });
  }

  /// Solo demo: in produzione è il negoziante a confermare il ritiro (UC-09).
  Future<ReservationView> simulatePickup(String id) {
    return _remote(() {
      final r = _reservations.where((r) => r.id == id).firstOrNull;
      if (r == null || r.status != 'active') throw ApiException('invalid');
      r.status = 'completed';
      final user = _users.where((u) => u.id == r.userId).firstOrNull;
      if (user != null)
        user.rating = (((user.rating + 0.1) * 10).round() / 10)
            .clamp(0.0, 5.0)
            .toDouble();
      _save();
      return _expand(r);
    });
  }

  // ---------------- recensioni ----------------

  Future<ReviewResult> submitReview(String userId,
      {required String shopId,
      required String reservationId,
      required int rating,
      String text = '',
      List<String> issues = const []}) {
    return _remote(() {
      final r = _reservations
          .where((r) =>
              r.id == reservationId && r.userId == userId && r.shopId == shopId)
          .firstOrNull;
      if (r == null || r.status != 'completed')
        throw ApiException('not-allowed');
      if (r.reviewed) throw ApiException('already-reviewed');
      if (rating < 1 || rating > 5) throw ApiException('missing-fields');
      r.reviewed = true;
      _reviews.add(ReviewEntry(
          id: _id('r'),
          shopId: shopId,
          rating: rating,
          text: text.trim(),
          issues: List<String>.from(issues),
          createdAt: now()));
      // UC-06: frode/comportamento scorretto → segnalazione anonimizzata alla moderazione
      final reported =
          issues.contains('fraud') || issues.contains('misconduct');
      if (reported)
        _reports.add({
          'shopId': shopId,
          'issues': issues,
          'createdAt': now().toIso8601String()
        });
      _save();
      return ReviewResult(reported: reported);
    });
  }

  Future<List<ReservationView>> listCompleted(String userId) {
    return _remote(() => _reservations
        .where((r) => r.userId == userId && r.status == 'completed')
        .map(_expand)
        .toList());
  }

  int get reportsCount => _reports.length;
}
