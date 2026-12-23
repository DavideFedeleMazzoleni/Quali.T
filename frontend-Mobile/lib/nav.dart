import 'package:flutter/material.dart';

import 'screens/account_screen.dart';
import 'screens/catalog_screen.dart';
import 'screens/list_detail_screen.dart';
import 'screens/list_edit_screen.dart';
import 'screens/lists_screen.dart';
import 'screens/login_screen.dart';
import 'screens/product_screen.dart';
import 'screens/promotions_screen.dart';
import 'screens/register_screen.dart';
import 'screens/reservation_detail_screen.dart';
import 'screens/reservation_new_screen.dart';
import 'screens/reservations_screen.dart';
import 'screens/reviews_screen.dart';
import 'screens/shop_detail_screen.dart';
import 'screens/shop_map_screen.dart';
import 'screens/shop_search_screen.dart';
import 'state/app_state.dart';

Future<T?> pushScreen<T>(BuildContext context, Widget screen) =>
    Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => screen));

Future<T?> replaceScreen<T>(BuildContext context, Widget screen) =>
    Navigator.of(context).pushReplacement<T, Object?>(
        MaterialPageRoute<T>(builder: (_) => screen));

void goHome(BuildContext context) =>
    Navigator.of(context).popUntil((route) => route.isFirst);

/// Porta alla schermata di accesso se serve; restituisce true quando l'utente è autenticato.
Future<bool> ensureLoggedIn(BuildContext context) async {
  if (AppScope.read(context).loggedIn) return true;
  final ok = await pushScreen<bool>(context, const LoginScreen());
  return ok == true;
}

void openProduct(BuildContext c, String id) =>
    pushScreen<void>(c, ProductScreen(productId: id));
void openShop(BuildContext c, String id) =>
    pushScreen<void>(c, ShopDetailScreen(shopId: id));
void openShops(BuildContext c, {String query = ''}) =>
    pushScreen<void>(c, ShopSearchScreen(initialQuery: query));
void openMap(BuildContext c,
        {String query = '',
        bool openNow = false,
        bool near = false,
        bool top = false}) =>
    pushScreen<void>(
        c, ShopMapScreen(query: query, openNow: openNow, near: near, top: top));
void openCatalog(BuildContext c,
        {String query = '', String category = '', bool filters = false}) =>
    pushScreen<void>(
        c,
        CatalogScreen(
            initialQuery: query,
            initialCategory: category,
            openFilters: filters));
void openPromotions(BuildContext c) =>
    pushScreen<void>(c, const PromotionsScreen());
void openLists(BuildContext c) => pushScreen<void>(c, const ListsScreen());
void openList(BuildContext c, String id) =>
    pushScreen<void>(c, ListDetailScreen(listId: id));
Future<String?> openListEdit(BuildContext c, {String? listId}) =>
    pushScreen<String>(c, ListEditScreen(listId: listId));
void openReviews(BuildContext c) => pushScreen<void>(c, const ReviewsScreen());
void openRegister(BuildContext c) =>
    pushScreen<bool>(c, const RegisterScreen());

Future<void> openAccount(BuildContext c) async {
  if (await ensureLoggedIn(c) && c.mounted)
    await pushScreen<void>(c, const AccountScreen());
}

Future<void> openReservations(BuildContext c) async {
  if (await ensureLoggedIn(c) && c.mounted)
    await pushScreen<void>(c, const ReservationsScreen());
}

Future<void> openReservation(BuildContext c, String id) =>
    pushScreen<void>(c, ReservationDetailScreen(reservationId: id));

Future<void> openNewReservation(BuildContext c,
    {String? shopId,
    String? productId,
    String? listId,
    String? againId}) async {
  if (await ensureLoggedIn(c) && c.mounted) {
    await pushScreen<void>(
        c,
        ReservationNewScreen(
            shopId: shopId,
            productId: productId,
            listId: listId,
            againId: againId));
  }
}
