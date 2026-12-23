import 'dart:async';

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/seed.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';

class CatalogFilters {
  const CatalogFilters(
      {this.category = '',
      this.exclude = const {},
      this.maxPrice = 30,
      this.maxKm = 5,
      this.onlyPromo = false});
  final String category;
  final Set<String> exclude;
  final double maxPrice; // 30 = nessun limite
  final double maxKm; // 5 = nessun limite
  final bool onlyPromo;

  int get activeCount => [
        category.isNotEmpty,
        exclude.isNotEmpty,
        maxPrice < 30,
        maxKm < 5,
        onlyPromo
      ].where((b) => b).length;

  String get key =>
      '$category|${exclude.join(',')}|$maxPrice|$maxKm|$onlyPromo';
}

class CatalogScreen extends StatefulWidget {
  const CatalogScreen(
      {super.key,
      this.initialQuery = '',
      this.initialCategory = '',
      this.openFilters = false});
  final String initialQuery;
  final String initialCategory;
  final bool openFilters;
  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialQuery);
  Timer? _debounce;
  late String _query = widget.initialQuery;
  late CatalogFilters _filters =
      CatalogFilters(category: widget.initialCategory);
  String _sort = 'relevance';

  @override
  void initState() {
    super.initState();
    if (widget.openFilters) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _editFilters();
      });
    }
  }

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

  Future<void> _editFilters() async {
    final result = await showModalBottomSheet<CatalogFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.creamLight,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => _FilterSheet(initial: _filters),
    );
    if (result != null && mounted) setState(() => _filters = result);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return SheetScaffold(
      title: t('catalog.title'),
      customHeader: Row(
        children: [
          HeaderIconButton(
              icon: Icons.arrow_back_rounded,
              label: t('common.back'),
              onPressed: () => Navigator.of(context).maybePop()),
          const SizedBox(width: 10),
          Expanded(
              child: SearchBox(
                  controller: _controller,
                  hint: t('catalog.searchPlaceholder'),
                  onChanged: _onChanged)),
          const SizedBox(width: 10),
          HeaderIconButton(
              icon: Icons.shopping_cart_outlined,
              label: '${t('nav.lists')} (${app.lists.length})',
              terra: true,
              onPressed: () => openLists(context)),
        ],
      ),
      children: [
        LoaderBuilder<List<ProductInfo>>(
          reloadKey:
              '$_query|${_filters.key}|$_sort|${app.reference.lat}|${app.reference.lng}',
          skeleton: const TwoColumnGrid(children: [
            Skeleton(height: 200),
            Skeleton(height: 200),
            Skeleton(height: 200),
            Skeleton(height: 200)
          ]),
          load: () => app.api.searchProducts(
            q: _query,
            category: _filters.category,
            excludeAllergens: _filters.exclude.toList(),
            maxPrice: _filters.maxPrice < 30 ? _filters.maxPrice : null,
            maxKm: _filters.maxKm < 5 ? _filters.maxKm : null,
            onlyPromo: _filters.onlyPromo,
            sort: _sort,
            ref: app.refPoint,
          ),
          builder: (context, products, _) {
            final featured =
                products.where((p) => p.promo != null).take(3).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (featured.isNotEmpty && _query.isEmpty) ...[
                  SectionTitle(t('catalog.featuredOffers')),
                  const Gap(8),
                  SizedBox(
                    height: 218,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: featured.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => SizedBox(
                          width: 160, child: ProductCard(info: featured[i])),
                    ),
                  ),
                  const Gap(14),
                ],
                Row(
                  children: [
                    Expanded(
                      child: ChipScroller(children: [
                        for (final s in const [
                          'relevance',
                          'price',
                          'distance'
                        ])
                          QChip(t('catalog.sort.$s'),
                              selected: _sort == s,
                              onTap: () => setState(() => _sort = s)),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    QChip(
                      '${t('catalog.filters')}${_filters.activeCount > 0 ? ' (${_filters.activeCount})' : ''}',
                      icon: Icons.filter_alt_outlined,
                      selected: _filters.activeCount > 0,
                      terra: true,
                      onTap: _editFilters,
                    ),
                  ],
                ),
                const Gap(8),
                if (products.isEmpty)
                  EmptyState(
                    img: '🔎',
                    title: t('common.noResults'),
                    text: t('common.changeFilters'),
                    action: _filters.activeCount > 0
                        ? QButton(t('catalog.resetFilters'),
                            kind: BtnKind.ghost,
                            block: false,
                            onPressed: () => setState(
                                () => _filters = const CatalogFilters()))
                        : null,
                  )
                else ...[
                  Semantics(
                      liveRegion: true,
                      child: Text(t('catalog.count', {'n': products.length}),
                          style:
                              const TextStyle(color: C.muted, fontSize: 12.5))),
                  const Gap(8),
                  TwoColumnGrid(children: [
                    for (final p in products) ProductCard(info: p)
                  ]),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});
  final CatalogFilters initial;
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String _category = widget.initial.category;
  late Set<String> _exclude = {...widget.initial.exclude};
  late double _maxPrice = widget.initial.maxPrice;
  late double _maxKm = widget.initial.maxKm;
  late bool _onlyPromo = widget.initial.onlyPromo;

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          18, 20, 18, 22 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Expanded(
                  child: Text(t('catalog.filters'),
                      style: display(21, weight: FontWeight.w600))),
              IconButton(
                  tooltip: t('common.close'),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop()),
            ]),
            const Gap(8),
            Text(t('catalog.categories'),
                style: const TextStyle(
                    color: C.greenDark, fontWeight: FontWeight.w700)),
            const Gap(8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              QChip(t('common.all'),
                  selected: _category.isEmpty,
                  onTap: () => setState(() => _category = '')),
              for (final c in kCategories)
                QChip(t('cat.$c'),
                    selected: _category == c,
                    onTap: () => setState(() => _category = c)),
            ]),
            const Gap(16),
            Text(t('catalog.excludeAllergens'),
                style: const TextStyle(
                    color: C.greenDark, fontWeight: FontWeight.w700)),
            const Gap(8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final a in kAllergens)
                QChip(t('allergen.$a'),
                    terra: true,
                    selected: _exclude.contains(a),
                    onTap: () => setState(() => _exclude.contains(a)
                        ? _exclude.remove(a)
                        : _exclude.add(a))),
            ]),
            const Gap(16),
            Text(
                '${t('catalog.maxPrice')}: ${_maxPrice >= 30 ? t('common.any') : '€ ${_maxPrice.round()}'}',
                style: const TextStyle(
                    color: C.greenDark, fontWeight: FontWeight.w700)),
            Slider(
              value: _maxPrice,
              min: 2,
              max: 30,
              divisions: 28,
              activeColor: C.header,
              label:
                  _maxPrice >= 30 ? t('common.any') : '€ ${_maxPrice.round()}',
              semanticFormatterCallback: (v) =>
                  v >= 30 ? t('common.any') : '€ ${v.round()}',
              onChanged: (v) => setState(() => _maxPrice = v),
            ),
            Text(
                '${t('catalog.maxDistance')}: ${_maxKm >= 5 ? t('common.any') : '${_maxKm.toStringAsFixed(1)} km'}',
                style: const TextStyle(
                    color: C.greenDark, fontWeight: FontWeight.w700)),
            Slider(
              value: _maxKm,
              min: 0.5,
              max: 5,
              divisions: 9,
              activeColor: C.header,
              label: _maxKm >= 5
                  ? t('common.any')
                  : '${_maxKm.toStringAsFixed(1)} km',
              semanticFormatterCallback: (v) =>
                  v >= 5 ? t('common.any') : '${v.toStringAsFixed(1)} km',
              onChanged: (v) => setState(() => _maxKm = v),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: C.header,
              title: Text(t('catalog.onlyPromo')),
              value: _onlyPromo,
              onChanged: (v) => setState(() => _onlyPromo = v ?? false),
            ),
            const Gap(8),
            Row(children: [
              Expanded(
                  child: QButton(t('catalog.resetFilters'),
                      kind: BtnKind.ghost,
                      onPressed: () =>
                          Navigator.of(context).pop(const CatalogFilters()))),
              const SizedBox(width: 10),
              Expanded(
                child: QButton(t('catalog.apply'),
                    onPressed: () => Navigator.of(context).pop(CatalogFilters(
                        category: _category,
                        exclude: _exclude,
                        maxPrice: _maxPrice,
                        maxKm: _maxKm,
                        onlyPromo: _onlyPromo))),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
