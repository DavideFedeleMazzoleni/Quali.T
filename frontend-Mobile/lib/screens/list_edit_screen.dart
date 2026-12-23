import 'dart:async';

import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'list_detail_screen.dart';

class ListEditScreen extends StatefulWidget {
  const ListEditScreen({super.key, this.listId});
  final String? listId;
  @override
  State<ListEditScreen> createState() => _ListEditScreenState();
}

class _ListEditScreenState extends State<ListEditScreen> {
  late final TextEditingController _name;
  final _search = TextEditingController();
  late final List<ListItem> _items;
  List<ProductInfo> _results = [];
  Timer? _debounce;
  bool _searching = false;
  String? _error;
  ShoppingList? _existing;

  @override
  void initState() {
    super.initState();
    final app = AppScope.read(context);
    _existing = app.lists.where((l) => l.id == widget.listId).firstOrNull;
    _name = TextEditingController(
        text: _existing?.name ??
            '${t('lists.defaultName')} ${app.lists.length + 1}');
    _items = (_existing?.items ?? const <ListItem>[])
        .map((i) => ListItem.fromJson(i.toJson()))
        .toList();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _name.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(AppState app, String value) {
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() => _results = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 250), () async {
      setState(() {
        _searching = true;
        _error = null;
      });
      try {
        final found = await app.api.searchProducts(q: value, ref: app.refPoint);
        if (mounted) setState(() => _results = found.take(6).toList());
      } on ApiException catch (e) {
        if (mounted) setState(() => _error = e.code);
      } finally {
        if (mounted) setState(() => _searching = false);
      }
    });
  }

  bool _has(String id) => _items.any((i) => i.productId == id);

  void _add(ProductInfo p) {
    if (_has(p.id)) return;
    setState(() => _items.add(ListItem(
        productId: p.id,
        shopId: p.product.shopId,
        shopName: p.shop.name,
        name: p.product.name,
        img: p.product.img,
        unit: p.product.unit,
        price: p.finalPrice)));
  }

  void _save(AppState app) {
    if (_name.text.trim().isEmpty) return;
    final existing = _existing;
    if (existing != null) {
      app.saveList(existing.id, _name.text, _items);
      app.toast(t('lists.saved'));
      Navigator.of(context).pop(existing.id);
    } else {
      final created = app.createList(_name.text);
      app.saveList(created.id, _name.text, _items);
      app.toast(t('lists.saved'));
      replaceScreen<void>(context, ListDetailScreen(listId: created.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final total = _items.fold<double>(0, (s, i) => s + i.price * i.qty);
    return SheetScaffold(
      title: _existing != null ? t('lists.editTitle') : t('lists.newTitle'),
      children: [
        QField(label: t('lists.name'), controller: _name),
        const Gap(18),
        SectionTitle(t('lists.products')),
        const Gap(8),
        SearchBox(
            controller: _search,
            hint: t('lists.searchProduct'),
            onChanged: (v) => _onSearch(app, v)),
        if (_error != null) ...[
          const Gap(8),
          Notice(
              _error == 'offline' ? t('offline.unavailable') : t('err.error'))
        ],
        if (_searching)
          Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(t('common.loading'),
                  style: const TextStyle(color: C.muted, fontSize: 12.5))),
        for (final p in _results)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(children: [
                imgThumb(p.product.img, size: 44, tint: tintOf(p.id)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.product.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${p.shop.name} · ${money(p.finalPrice)}',
                            style:
                                const TextStyle(color: C.muted, fontSize: 12)),
                      ]),
                ),
                QButton(_has(p.id) ? t('lists.inList') : t('common.add'),
                    small: true,
                    block: false,
                    onPressed: _has(p.id) ? null : () => _add(p)),
              ]),
            ),
          ),
        const Gap(14),
        for (final i in _items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              accent: C.terra,
              padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
              child: Row(children: [
                imgThumb(i.img, tint: tintOf(i.productId)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(i.name,
                            style: const TextStyle(
                                color: C.greenDark,
                                fontWeight: FontWeight.w700)),
                        Text('${i.shopName} · ${money(i.price)}',
                            style: const TextStyle(
                                color: C.muted, fontSize: 12.5)),
                      ]),
                ),
                IconButton(
                  tooltip: t('lists.removeItem', {'name': i.name}),
                  icon:
                      const Icon(Icons.close_rounded, size: 20, color: C.muted),
                  onPressed: () => setState(() => _items.remove(i)),
                ),
              ]),
            ),
          ),
        if (_items.isEmpty)
          Text(t('lists.emptyEdit'),
              style: const TextStyle(color: C.muted, fontSize: 13)),
        const Gap(8),
        Row(children: [
          Text(t('lists.estimated'), style: const TextStyle(color: C.muted)),
          const Spacer(),
          Text(money(total),
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: C.greenDark)),
        ]),
        const Gap(14),
        QButton(t('lists.save'), onPressed: () => _save(app)),
      ],
    );
  }
}
