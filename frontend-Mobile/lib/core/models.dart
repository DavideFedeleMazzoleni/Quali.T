/// Modelli di dominio condivisi (Dart puro: nessuna dipendenza da Flutter, quindi testabili ovunque).
library;

class Place {
  const Place(
      {required this.id,
      required this.label,
      required this.lat,
      required this.lng});
  final String id;
  final String label;
  final double lat;
  final double lng;
}

class LatLngPoint {
  const LatLngPoint(this.lat, this.lng);
  final double lat;
  final double lng;
}

/// Tappa di un negozio itinerante (mercato, banco, furgone).
class Stop {
  const Stop(this.label, this.lat, this.lng);
  final String label;
  final double lat;
  final double lng;
}

class Shop {
  const Shop({
    required this.id,
    required this.name,
    required this.street,
    required this.number,
    required this.lat,
    required this.lng,
    required this.phone,
    required this.cover,
    required this.about,
    required this.hours,
    this.stops = const {},
  });
  final String id;
  final String name;
  final String street;
  final String number;
  final double lat;
  final double lng;
  final String phone;
  final String cover;
  final String about;

  /// Lunedì → domenica; ogni giorno è una lista di fasce [da, a] ("HH:MM") oppure vuota se chiuso.
  final List<List<List<String>>> hours;

  /// Solo per i negozi itineranti: giorno della settimana (lunedì = 0) → tappa.
  final Map<int, Stop> stops;

  bool get itinerant => stops.isNotEmpty;
  String get baseAddress => '$street, $number, Trento TN';

  String addressAt(DateTime day) =>
      stops[day.weekday - 1]?.label ?? baseAddress;

  LatLngPoint pointAt(DateTime day) {
    final stop = stops[day.weekday - 1];
    return LatLngPoint(stop?.lat ?? lat, stop?.lng ?? lng);
  }

  /// Il prossimo giorno (oggi compreso) in cui il negozio è ancora raggiungibile.
  DateTime visitDay(DateTime now) {
    final time = '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';
    for (var i = 0; i < 7; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      final slots = hours[day.weekday - 1];
      if (slots.isNotEmpty && (i > 0 || slots.last[1].compareTo(time) > 0)) {
        return day;
      }
    }
    return now;
  }
}

class Product {
  const Product({
    required this.id,
    required this.shopId,
    required this.name,
    required this.category,
    required this.price,
    required this.unit,
    required this.qty,
    required this.allergens,
    required this.tags,
    required this.img,
  });
  final String id;
  final String shopId;
  final String name;
  final String category;
  final double price;
  final String unit;
  final int qty;
  final List<String> allergens;
  final List<String> tags;
  /// Percorso dell'asset (assets/images/products/…).
  final String img;
}

class Promotion {
  const Promotion({
    required this.id,
    required this.shopId,
    required this.productId,
    required this.type,
    required this.value,
    required this.start,
    required this.end,
  });
  final String id;
  final String shopId;
  final String? productId;

  /// percent | bogo | loyalty
  final String type;
  final int value;

  /// Giorni rispetto a oggi.
  final int start;
  final int end;
}

class SeedReview {
  const SeedReview({
    required this.id,
    required this.shopId,
    required this.rating,
    required this.text,
    required this.daysAgo,
    required this.author,
  });
  final String id;
  final String shopId;
  final int rating;
  final String text;
  final int daysAgo;
  final String author;
}

class OpenState {
  const OpenState(
      {required this.open, this.until, this.nextDay, this.nextFrom});
  final bool open;
  final String? until;
  final int? nextDay;
  final String? nextFrom;
}

class ShopSummary {
  const ShopSummary({required this.id, required this.name, this.distance});
  final String id;
  final String name;
  final double? distance;
}

class ShopInfo {
  const ShopInfo({
    required this.shop,
    required this.distance,
    required this.status,
    required this.rating,
    required this.reviewCount,
  });
  final Shop shop;
  final double? distance;
  final OpenState status;
  final double rating;
  final int reviewCount;
}

class RatingBucket {
  const RatingBucket(this.star, this.share);
  final int star;
  final double share;
}

class ReviewItem {
  const ReviewItem({
    required this.id,
    required this.rating,
    required this.text,
    required this.author,
    required this.createdAt,
  });
  final String id;
  final int rating;
  final String text;
  final String author;
  final DateTime createdAt;
}

class ProductInfo {
  const ProductInfo({
    required this.product,
    required this.available,
    required this.promo,
    required this.finalPrice,
    required this.shop,
  });
  final Product product;
  final int available;
  final Promotion? promo;
  final double finalPrice;
  final ShopSummary shop;
  String get id => product.id;
  bool get soldOut => available <= 0;
}

class ShopDetail {
  const ShopDetail({
    required this.info,
    required this.average,
    required this.count,
    required this.distribution,
    required this.reviews,
    required this.products,
  });
  final ShopInfo info;
  final double average;
  final int count;
  final List<RatingBucket> distribution;
  final List<ReviewItem> reviews;
  final List<ProductInfo> products;
}

class PromoInfo {
  const PromoInfo({
    required this.promo,
    required this.shop,
    required this.productId,
    required this.productName,
    required this.endsAt,
    required this.expiring,
  });
  final Promotion promo;
  final ShopSummary shop;
  final String? productId;
  final String? productName;
  final DateTime endsAt;
  final bool expiring;
}

class AppUser {
  AppUser({
    required this.id,
    required this.email,
    required this.name,
    required this.surname,
    this.phone = '',
    this.address = '',
    this.passwordHash = '',
    this.rating = 5,
    this.verified = false,
    this.google = false,
    this.notifOffers = true,
    this.notifEmail = true,
    this.notifSms = false,
    this.sharedWithShop = false,
  });
  final String id;
  String email;
  String name;
  String surname;
  String phone;
  String address;
  String passwordHash;
  double rating;
  bool verified;
  bool google;
  bool notifOffers;
  bool notifEmail;
  bool notifSms;
  bool sharedWithShop;

  String get initials =>
      '${name.isEmpty ? '' : name[0]}${surname.isEmpty ? '' : surname[0]}'
          .toUpperCase();

  AppUser copy() => AppUser.fromJson(toJson());

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'name': name,
        'surname': surname,
        'phone': phone,
        'address': address,
        'passwordHash': passwordHash,
        'rating': rating,
        'verified': verified,
        'google': google,
        'notifOffers': notifOffers,
        'notifEmail': notifEmail,
        'notifSms': notifSms,
        'sharedWithShop': sharedWithShop,
      };

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'] as String,
        email: j['email'] as String,
        name: j['name'] as String,
        surname: j['surname'] as String,
        phone: (j['phone'] ?? '') as String,
        address: (j['address'] ?? '') as String,
        passwordHash: (j['passwordHash'] ?? '') as String,
        rating: (j['rating'] as num).toDouble(),
        verified: (j['verified'] ?? false) as bool,
        google: (j['google'] ?? false) as bool,
        notifOffers: (j['notifOffers'] ?? true) as bool,
        notifEmail: (j['notifEmail'] ?? true) as bool,
        notifSms: (j['notifSms'] ?? false) as bool,
        sharedWithShop: (j['sharedWithShop'] ?? false) as bool,
      );
}

class OrderItem {
  OrderItem({required this.productId, required this.qty});
  final String productId;
  int qty;
  Map<String, dynamic> toJson() => {'productId': productId, 'qty': qty};
  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
      productId: j['productId'] as String, qty: (j['qty'] as num).toInt());
}

/// active | completed | expired | cancelled
class Reservation {
  Reservation({
    required this.id,
    required this.userId,
    required this.shopId,
    required this.code,
    required this.createdAt,
    required this.pickupAt,
    required this.deadlineAt,
    required this.items,
    this.status = 'active',
    this.reviewed = false,
  });
  final String id;
  final String userId;
  final String shopId;
  final String code;
  final DateTime createdAt;
  final DateTime pickupAt;
  final DateTime deadlineAt;
  final List<OrderItem> items;
  String status;
  bool reviewed;

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'shopId': shopId,
        'code': code,
        'createdAt': createdAt.toIso8601String(),
        'pickupAt': pickupAt.toIso8601String(),
        'deadlineAt': deadlineAt.toIso8601String(),
        'items': items.map((i) => i.toJson()).toList(),
        'status': status,
        'reviewed': reviewed,
      };

  factory Reservation.fromJson(Map<String, dynamic> j) => Reservation(
        id: j['id'] as String,
        userId: j['userId'] as String,
        shopId: j['shopId'] as String,
        code: j['code'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        pickupAt: DateTime.parse(j['pickupAt'] as String),
        deadlineAt: DateTime.parse(j['deadlineAt'] as String),
        items: (j['items'] as List)
            .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        status: (j['status'] ?? 'active') as String,
        reviewed: (j['reviewed'] ?? false) as bool,
      );
}

class ReservationLine {
  const ReservationLine({
    required this.productId,
    required this.qty,
    required this.name,
    required this.unit,
    required this.img,
    required this.unitPrice,
  });
  final String productId;
  final int qty;
  final String name;
  final String unit;
  /// Percorso dell'asset (assets/images/products/…).
  final String img;
  final double unitPrice;
}

class ReservationView {
  const ReservationView({
    required this.reservation,
    required this.shopName,
    required this.shopAddress,
    required this.shopPhone,
    required this.lines,
    required this.total,
  });
  final Reservation reservation;
  final String shopName;
  final String shopAddress;
  final String shopPhone;
  final List<ReservationLine> lines;
  final double total;
  String get id => reservation.id;
  String get shopId => reservation.shopId;
  String get status => reservation.status;
}

class ReviewEntry {
  ReviewEntry({
    required this.id,
    required this.shopId,
    required this.rating,
    required this.text,
    required this.issues,
    required this.createdAt,
  });
  final String id;
  final String shopId;
  final int rating;
  final String text;
  final List<String> issues;
  final DateTime createdAt;
  Map<String, dynamic> toJson() => {
        'id': id,
        'shopId': shopId,
        'rating': rating,
        'text': text,
        'issues': issues,
        'createdAt': createdAt.toIso8601String(),
      };
  factory ReviewEntry.fromJson(Map<String, dynamic> j) => ReviewEntry(
        id: j['id'] as String,
        shopId: j['shopId'] as String,
        rating: (j['rating'] as num).toInt(),
        text: (j['text'] ?? '') as String,
        issues: ((j['issues'] ?? const []) as List)
            .map((e) => e as String)
            .toList(),
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

/// Voce di lista della spesa con snapshot del prodotto per l'uso offline (RF13).
class ListItem {
  ListItem({
    required this.productId,
    required this.shopId,
    required this.shopName,
    required this.name,
    required this.img,
    required this.unit,
    required this.price,
    this.qty = 1,
  });
  final String productId;
  final String shopId;
  final String shopName;
  final String name;
  /// Percorso dell'asset (assets/images/products/…).
  final String img;
  final String unit;
  final double price;
  int qty;
  Map<String, dynamic> toJson() => {
        'productId': productId,
        'shopId': shopId,
        'shopName': shopName,
        'name': name,
        'img': img,
        'unit': unit,
        'price': price,
        'qty': qty,
      };
  factory ListItem.fromJson(Map<String, dynamic> j) => ListItem(
        productId: j['productId'] as String,
        shopId: j['shopId'] as String,
        shopName: (j['shopName'] ?? '') as String,
        name: j['name'] as String,
        // Le liste salvate prima delle foto contengono ancora un'emoji.
        img: (j['img'] ?? j['emoji'] ?? '🛒') as String,
        unit: (j['unit'] ?? '') as String,
        price: (j['price'] as num).toDouble(),
        qty: (j['qty'] as num).toInt(),
      );
}

class ShoppingList {
  ShoppingList({required this.id, required this.name, List<ListItem>? items})
      : items = items ?? <ListItem>[];
  final String id;
  String name;
  List<ListItem> items;
  int get count => items.fold(0, (sum, i) => sum + i.qty);
  double get total => items.fold(0.0, (sum, i) => sum + i.price * i.qty);
  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'items': items.map((i) => i.toJson()).toList()};
  factory ShoppingList.fromJson(Map<String, dynamic> j) => ShoppingList(
        id: j['id'] as String,
        name: j['name'] as String,
        items: ((j['items'] ?? const []) as List)
            .map((e) => ListItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
