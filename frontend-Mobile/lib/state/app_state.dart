import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/seed.dart';
import '../core/storage.dart';
import '../i18n/i18n.dart';

/// Archivio chiave/valore su SharedPreferences (lettura sincrona dalla cache in memoria).
class PrefsStore implements KeyValueStore {
  PrefsStore(this._prefs);
  final SharedPreferences _prefs;
  @override
  String? read(String key) => _prefs.getString(key);
  @override
  Future<void> write(String key, String value) async {
    await _prefs.setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }
}

const _kLanguage = 'qualit-m-language';
const _kSession = 'qualit-m-session';
const _kUserCache =
    'qualit-m-user'; // copia locale dei dati account per l'uso offline (RF13)
const _kPlace = 'qualit-m-place';
const _kLists = 'qualit-m-lists';

/// Stato globale: sessione, lingua, posizione di riferimento, liste, connettività.
class AppState extends ChangeNotifier {
  AppState._(this.store, this.api);

  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  final KeyValueStore store;
  final MockApi api;

  AppUser? user;
  bool offline = false;
  Place reference = kDefaultPlace;
  bool usingGps = false;
  final List<ShoppingList> lists = [];
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  static Future<AppState> create() async {
    final prefs = await SharedPreferences.getInstance();
    final store = PrefsStore(prefs);
    late final AppState state;
    final api = MockApi(store, isOnline: () => !state.offline);
    state = AppState._(store, api);
    await state._init();
    return state;
  }

  Future<void> _init() async {
    final lang = store.read(_kLanguage);
    if (lang != null && I18n.supported.any((l) => l.code == lang))
      I18n.locale = lang;

    final placeId = store.read(_kPlace);
    reference =
        kPlaces.firstWhere((p) => p.id == placeId, orElse: () => kDefaultPlace);

    final sessionRaw = store.read(_kSession);
    if (sessionRaw != null) {
      try {
        final id = (jsonDecode(sessionRaw) as Map<String, dynamic>)['userId']
            as String;
        user = api.getUser(id);
        if (user == null) {
          final cached = store.read(_kUserCache);
          if (cached != null)
            user = AppUser.fromJson(jsonDecode(cached) as Map<String, dynamic>);
        }
      } catch (_) {
        user = null;
      }
    }

    final listsRaw = store.read(_kLists);
    if (listsRaw != null) {
      try {
        lists.addAll((jsonDecode(listsRaw) as List)
            .map((e) => ShoppingList.fromJson(e as Map<String, dynamic>)));
      } catch (_) {
        lists.clear();
      }
    }

    final connectivity = Connectivity();
    try {
      offline = _isOffline(await connectivity.checkConnectivity());
    } catch (_) {
      offline = false;
    }
    _connectivitySub = connectivity.onConnectivityChanged.listen((results) {
      final next = _isOffline(results);
      if (next != offline) {
        offline = next;
        notifyListeners();
      }
    });
  }

  static bool _isOffline(List<ConnectivityResult> results) =>
      results.isEmpty || results.every((r) => r == ConnectivityResult.none);

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }

  // ---------------- lingua ----------------

  String get locale => I18n.locale;

  void setLocale(String code) {
    if (!I18n.supported.any((l) => l.code == code)) return;
    I18n.locale = code;
    store.write(_kLanguage, code);
    notifyListeners();
  }

  // ---------------- sessione ----------------

  bool get loggedIn => user != null;

  void signIn(AppUser next) {
    user = next;
    store.write(_kSession, jsonEncode({'userId': next.id}));
    final cache = next.copy()..passwordHash = '';
    store.write(_kUserCache, jsonEncode(cache.toJson()));
    notifyListeners();
  }

  void signOut() {
    user = null;
    store.remove(_kSession);
    store.remove(_kUserCache);
    notifyListeners();
  }

  void refreshUser() {
    final current = user;
    if (current == null) return;
    final fresh = api.getUser(current.id);
    if (fresh != null) signIn(fresh);
  }

  // ---------------- posizione ----------------

  LatLngPoint get refPoint => LatLngPoint(reference.lat, reference.lng);
  String get locationLabel =>
      usingGps ? t('location.myPosition') : reference.label;

  void setPlace(Place place) {
    reference = place;
    usingGps = false;
    store.write(_kPlace, place.id);
    notifyListeners();
  }

  /// Posizione GPS una tantum (RNF12 / US-13): resta solo in memoria, non viene salvata né inviata.
  Future<bool> useGps() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied)
        permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) return false;
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 8)),
      );
      reference = Place(
          id: 'gps',
          label: '',
          lat: position.latitude,
          lng: position.longitude);
      usingGps = true;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---------------- liste della spesa ----------------

  void _persistLists() {
    store.write(_kLists, jsonEncode(lists.map((l) => l.toJson()).toList()));
    notifyListeners();
  }

  ShoppingList createList(String name) {
    final list = ShoppingList(
        id: 'l${DateTime.now().millisecondsSinceEpoch}', name: name.trim());
    lists.add(list);
    _persistLists();
    return list;
  }

  void saveList(String id, String name, List<ListItem> items) {
    final index = lists.indexWhere((l) => l.id == id);
    if (index < 0) return;
    lists[index]
      ..name = name.trim()
      ..items = items;
    _persistLists();
  }

  ShoppingList addProduct(ProductInfo product, [String? listId]) {
    var list = lists.where((l) => l.id == listId).firstOrNull ??
        (lists.isNotEmpty ? lists.first : null);
    list ??= createList('${t('lists.defaultName')} 1');
    final existing =
        list.items.where((i) => i.productId == product.id).firstOrNull;
    if (existing != null) {
      existing.qty += 1;
    } else {
      list.items.add(ListItem(
        productId: product.id,
        shopId: product.product.shopId,
        shopName: product.shop.name,
        name: product.product.name,
        img: product.product.img,
        unit: product.product.unit,
        price: product.finalPrice,
      ));
    }
    _persistLists();
    return list;
  }

  void setQty(String listId, String productId, int qty) {
    final item = lists
        .where((l) => l.id == listId)
        .firstOrNull
        ?.items
        .where((i) => i.productId == productId)
        .firstOrNull;
    if (item == null) return;
    item.qty = qty < 1 ? 1 : qty;
    _persistLists();
  }

  void removeItem(String listId, String productId) {
    lists
        .where((l) => l.id == listId)
        .firstOrNull
        ?.items
        .removeWhere((i) => i.productId == productId);
    _persistLists();
  }

  void removeList(String id) {
    lists.removeWhere((l) => l.id == id);
    _persistLists();
  }

  // ---------------- feedback ----------------

  void toast(String message, {bool error = false}) {
    final messenger = messengerKey.currentState;
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor:
          error ? const Color(0xFFA32F1D) : const Color(0xFF39522F),
      duration: const Duration(milliseconds: 3200),
    ));
  }
}

/// Rende [AppState] disponibile all'albero. Ogni widget che usa t() deve chiamare AppScope.of(context)
/// in build(): così si ricostruisce quando cambia lingua o stato.
class AppScope extends InheritedNotifier<AppState> {
  AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope mancante nell\'albero dei widget');
    return scope!.notifier!;
  }

  /// Senza creare dipendenza (uso nei callback).
  static AppState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope mancante nell\'albero dei widget');
    return scope!.notifier!;
  }
}
