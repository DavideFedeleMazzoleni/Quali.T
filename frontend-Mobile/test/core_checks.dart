// Verifiche sulle regole di D1 nel nucleo Dart puro. Eseguibili con:  dart run tool/run_core_checks.dart
import 'dart:io';

import '../lib/core/api.dart';
import '../lib/core/geo.dart';
import '../lib/core/models.dart';
import '../lib/core/seed.dart';
import '../lib/core/sha256.dart';
import '../lib/core/shops_util.dart';
import '../lib/core/storage.dart';
import '../lib/i18n/i18n.dart';
import '../lib/i18n/messages_stats.dart';

/// Restituisce l'elenco delle verifiche fallite (vuoto = tutto ok) e il numero totale eseguito.
Future<({List<String> failures, int total})> runCoreChecks() async {
  final failures = <String>[];
  var total = 0;
  void check(bool ok, String label) {
    total++;
    if (!ok) failures.add(label);
  }

  Future<String?> codeOf(Future<Object?> Function() fn) async {
    try {
      await fn();
      return null;
    } on ApiException catch (e) {
      return e.code;
    }
  }

  // --- hash ---
  check(
      sha256Hex('abc') ==
          'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      'sha256("abc")');
  check(
      sha256Hex('') ==
          'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      'sha256("")');

  // Lunedì 21 dicembre 2026, ore 10:00
  var clock = DateTime(2026, 12, 21, 10, 0);
  var online = true;
  final store = MemoryStore();
  MockApi make() => MockApi(store,
      isOnline: () => online, latency: () => Duration.zero, now: () => clock);
  final api = make();
  final ref = LatLngPoint(kDefaultPlace.lat, kDefaultPlace.lng);

  // --- negozi ---
  final shops = await api.searchShops(ref: ref);
  check(shops.length == 9, 'nove negozi');
  check(shops.first.shop.id == 's2' || shops.first.shop.id == 's9',
      'il più vicino è a Povo');
  var sorted = true;
  for (var i = 1; i < shops.length; i++) {
    if (shops[i].distance! < shops[i - 1].distance!) sorted = false;
  }
  check(sorted, 'negozi ordinati per distanza');
  final open = await api.searchShops(openNow: true, ref: ref);
  check(open.every((s) => s.status.open), 'filtro "aperti ora"');
  check(!open.any((s) => s.shop.id == 's8'), 'mercatino chiuso il lunedì');
  final near = await api.searchShops(maxKm: 1.5, ref: ref);
  check(near.isNotEmpty && near.every((s) => s.distance! <= 1.5),
      'filtro "vicini"');
  final byProduct = await api.searchShops(q: 'tortelloni');
  check(byProduct.length == 1 && byProduct.first.shop.id == 's7',
      'ricerca negozio per prodotto');

  // --- prodotti ---
  final cheese = await api.searchProducts(q: 'formagg');
  check(
      cheese.isNotEmpty &&
          cheese.every((p) =>
              p.product.name.toLowerCase().contains('formagg') ||
              p.product.tags.contains('formaggio')),
      'ricerca prodotti');
  check((await api.searchProducts(q: 'caffe')).any((p) => p.id == 'p13'),
      'ricerca senza accenti (caffè)');
  final noMilk = await api.searchProducts(excludeAllergens: ['milk']);
  check(
      noMilk.isNotEmpty &&
          noMilk.every((p) => !p.product.allergens.contains('milk')),
      'esclusione allergeni');
  final cheap = await api.searchProducts(maxPrice: 3);
  check(cheap.isNotEmpty && cheap.every((p) => p.finalPrice <= 3),
      'prezzo massimo');
  final promos = await api.searchProducts(onlyPromo: true);
  check(promos.isNotEmpty && promos.every((p) => p.promo != null),
      'solo offerte');
  final p1 = (await api.getProduct('p1')).info;
  check(p1.promo != null && p1.finalPrice == 10.0,
      'sconto 20% su macinato (12,50 → 10,00)');
  final byPrice = await api.searchProducts(sort: 'price');
  check(byPrice.first.finalPrice <= byPrice.last.finalPrice,
      'ordinamento per prezzo');
  final promoList = await api.getPromotions(ref: ref);
  check(promoList.length == 6 && promoList.any((p) => p.expiring),
      'promozioni valide e in scadenza');

  // --- orari / ritiri ---
  final s1 = kShops.firstWhere((s) => s.id == 's1');
  check(openState(s1, clock).open && openState(s1, clock).until == '12:30',
      'macelleria aperta fino alle 12:30');
  final closedAt14 = openState(s1, DateTime(2026, 12, 21, 14, 0));
  check(
      !closedAt14.open && closedAt14.nextFrom == '15:30', 'riapre alle 15:30');
  final sundayState = openState(s1, DateTime(2026, 12, 20, 11, 0));
  check(!sundayState.open && sundayState.nextDay == 0,
      'domenica chiuso, riapre lunedì');
  final slots = pickupSlots(s1, DateTime(2026, 12, 21), clock);
  check(
      slots.first == DateTime(2026, 12, 21, 10, 30) &&
          slots.last == DateTime(2026, 12, 21, 19, 0),
      'fasce di ritiro da 30 minuti nel futuro');
  check(pickupSlots(s1, DateTime(2026, 12, 20), clock).isEmpty,
      'nessuna fascia di domenica');
  final route = orderStops(ref, [kShops[0], kShops[1], kShops[2]]);
  check(route.first.shop.id == 's2' && route.length == 3,
      'percorso: parte dal più vicino');

  // --- account ---
  check(
      await codeOf(() => api.login(
              email: 'mario.rossi@email.it', password: 'sbagliata')) ==
          'bad-credentials',
      'password errata');
  final demo =
      await api.login(email: 'MARIO.ROSSI@email.it', password: 'Quali2026!');
  check(demo.id == 'u1' && demo.rating == 4.6, 'login demo');
  check(
      await codeOf(() => api.register(
              name: 'A', surname: 'B', email: 'x', password: '12345678')) ==
          'invalid-email',
      'e-mail non valida');
  check(
      await codeOf(() => api.register(
              name: 'A', surname: 'B', email: 'a@b.it', password: '123')) ==
          'weak-password',
      'password debole');
  check(
      await codeOf(() => api.register(
              name: 'A',
              surname: 'B',
              email: 'mario.rossi@email.it',
              password: '12345678')) ==
          'email-taken',
      'e-mail già usata da un cittadino');
  final shared = await api.register(
      name: 'Rosa',
      surname: 'Neri',
      email: 'rossi@macelleria.it',
      password: 'password1');
  check(shared.sharedWithShop && !shared.verified,
      'e-mail condivisa con un negozio ammessa');
  check(
      await codeOf(() =>
              api.login(email: 'rossi@macelleria.it', password: 'password1')) ==
          'not-verified',
      'accesso bloccato finché non conferma l\'e-mail');
  await api.verifyEmail(shared.id);
  check(
      (await api.login(email: 'rossi@macelleria.it', password: 'password1'))
          .verified,
      'accesso dopo conferma');
  final google =
      await api.googleLogin(email: 'nuova@gmail.com', name: 'Zoë Verdi');
  check(google.google && google.verified && google.surname == 'Verdi',
      'registrazione con Google');
  final updated =
      await api.updateProfile('u1', phone: '+39 000', notifSms: true);
  check(
      updated.phone == '+39 000' && updated.notifSms, 'aggiornamento profilo');

  // --- prenotazioni ---
  final slot = DateTime(2026, 12, 21, 11, 0);
  check(
      await codeOf(() => api.createReservation('u1',
              shopId: 's6',
              items: [OrderItem(productId: 'p22', qty: 1)],
              pickupAt: DateTime(2026, 12, 20, 10, 0))) ==
          'past-time',
      'orario nel passato rifiutato');
  check(
      await codeOf(() => api.createReservation('u1',
              shopId: 's6',
              items: [OrderItem(productId: 'p22', qty: 1)],
              pickupAt: DateTime(2026, 12, 21, 14, 0))) ==
          'closed',
      'ritiro fuori orario di apertura rifiutato');
  check(
      await codeOf(() => api.createReservation('u2',
              shopId: 's6',
              items: [OrderItem(productId: 'p22', qty: 1)],
              pickupAt: slot)) ==
          'blocked',
      'utente sotto soglia: prenotazione bloccata (AC-US05-03)');
  final before = (await api.getProduct('p22')).info.available;
  check(before == 4, 'disponibilità iniziale p22 = 4');
  final booked = await api.createReservation('u1',
      shopId: 's6',
      items: [OrderItem(productId: 'p22', qty: 4)],
      pickupAt: slot);
  check(
      booked.status == 'active' &&
          booked.reservation.code.length == 7 &&
          booked.total == 39.2,
      'prenotazione creata con codice e totale');
  check(booked.reservation.deadlineAt == DateTime(2026, 12, 21, 11, 30),
      'termine di ritiro = +30 minuti');
  check((await api.getProduct('p22')).info.available == 0,
      'disponibilità scalata');
  final stockErr = await (() async {
    try {
      await api.createReservation('u1',
          shopId: 's6',
          items: [OrderItem(productId: 'p22', qty: 1)],
          pickupAt: slot);
    } on StockException catch (e) {
      return e;
    }
    return null;
  })();
  check(stockErr != null && stockErr.shortages.first.available == 0,
      'eccedenza rifiutata (AC-US05-01)');
  await api.cancelReservation(booked.id);
  check((await api.getProduct('p22')).info.available == 4,
      'annullamento ripristina la disponibilità');

  // scadenza (UC-09)
  final toExpire = await api.createReservation('u1',
      shopId: 's1',
      items: [OrderItem(productId: 'p4', qty: 2)],
      pickupAt: DateTime(2026, 12, 21, 10, 30));
  final ratingBefore = api.getUser('u1')!.rating;
  clock = DateTime(2026, 12, 21, 11, 1);
  final listed = await api.listReservations('u1');
  check(listed.firstWhere((r) => r.id == toExpire.id).status == 'expired',
      'prenotazione scaduta dopo il termine');
  check(((ratingBefore - api.getUser('u1')!.rating) * 10).round() == 6,
      'la scadenza abbassa la valutazione di 0,6');
  check((await api.getProduct('p4')).info.available == 5,
      'la scadenza ripristina la disponibilità');
  clock = DateTime(2026, 12, 21, 10, 0);

  // ritiro, recensione, segnalazione
  final active = (await api.listReservations('u1'))
      .firstWhere((r) => r.id == 'b2' || r.status == 'active');
  final done = await api.simulatePickup(active.id);
  check(done.status == 'completed', 'ritiro completato');
  check(
      await codeOf(() => api.submitReview('u1',
              shopId: done.shopId, reservationId: 'inesistente', rating: 5)) ==
          'not-allowed',
      'recensione solo dopo un ritiro');
  final countBefore = (await api.getShop(done.shopId)).count;
  final review = await api.submitReview('u1',
      shopId: done.shopId,
      reservationId: done.id,
      rating: 5,
      text: 'Ottimo',
      issues: ['fraud']);
  check(review.reported && api.reportsCount == 1,
      'segnalazione anonima alla moderazione');
  check((await api.getShop(done.shopId)).count == countBefore + 1,
      'la recensione aggiorna il conteggio');
  check(
      await codeOf(() => api.submitReview('u1',
              shopId: done.shopId, reservationId: done.id, rating: 4)) ==
          'already-reviewed',
      'una sola recensione per ritiro');

  // --- offline e persistenza ---
  online = false;
  check(await codeOf(() => api.searchShops()) == 'offline',
      'ricerca offline: errore dedicato');
  check(api.getUser('u1') != null, 'dati account leggibili offline');
  online = true;
  final reloaded = make();
  check(
      (await reloaded.listReservations('u1'))
          .any((r) => r.id == done.id && r.status == 'completed'),
      'persistenza tra riavvii');

  // --- i18n e formattazione ---
  I18n.locale = 'it';
  check(t('home.hero') == 'Scopri tanti negozi locali', 'i18n italiano');
  check(t('shop.openUntil', {'time': '19:30'}) == 'Chiude alle 19:30',
      'i18n parametri');
  I18n.locale = 'en';
  check(t('nav.lists') == 'Shopping list' && money(1234.5) == '€1,234.50',
      'i18n inglese e valuta');
  I18n.locale = 'de';
  check(t('nav.shops') == 'Geschäfte' && money(1234.5) == '1.234,50 €',
      'i18n tedesco e valuta');
  check(fmtDayLong(DateTime(2026, 12, 21)) == 'Montag 21 Dezember',
      'date in tedesco');
  I18n.locale = 'it';
  check(
      fmtDayLong(DateTime(2026, 12, 21)) == 'lunedì 21 dicembre' &&
          money(7.9) == '7,90 €',
      'date e valuta in italiano');
  check(t('chiave.inesistente') == 'chiave.inesistente',
      'chiave mancante → fallback alla chiave');
  final keysIt = kMessagesCount('it');
  check(keysIt == kMessagesCount('en') && keysIt == kMessagesCount('de'),
      'stesse chiavi in IT/EN/DE');

  // --- negozi itineranti ---
  final banco = kShops.firstWhere((s) => s.id == 's8');
  final monday = DateTime(2026, 12, 21, 10);
  check(banco.itinerant && banco.visitDay(monday).weekday == 3,
      'il banco itinerante riapre mercoledì');
  check(banco.addressAt(DateTime(2026, 12, 25)).startsWith('Piazza Vittoria'),
      'il venerdì il banco è in Piazza Vittoria');
  check(
      banco.visitDay(DateTime(2026, 12, 23, 14)).weekday == 5,
      'a mercato chiuso conta la tappa successiva');
  check(!kShops.first.itinerant && kShops.first.addressAt(monday).contains('Inama'),
      'il negozio fisso mantiene il suo indirizzo');
  check(kProducts.every((p) => File(p.img).existsSync()),
      'ogni prodotto ha la sua foto');

  return (failures: failures, total: total);
}
