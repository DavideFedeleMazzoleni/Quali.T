import 'package:flutter/material.dart';

import '../core/seed.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/location_sheet.dart';
import '../widgets/menu_drawer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _query = TextEditingController();
  String _category = '';

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return SheetScaffold(
      scaffoldKey: _scaffoldKey,
      endDrawer: QDrawer(rootContext: context),
      title: '',
      showBack: false,
      customHeader: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: '${t('location.change')}: ${app.locationLabel}',
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => showLocationSheet(context),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  child: ExcludeSemantics(
                    child: Row(
                      children: [
                        const Icon(Icons.place_outlined,
                            color: Colors.white, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(app.locationLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15))),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          HeaderIconButton(
              icon: Icons.menu_rounded,
              label: t('nav.openMenu'),
              terra: true,
              onPressed: () => _scaffoldKey.currentState?.openEndDrawer()),
        ],
      ),
      headerBottom: _Hero(onTap: () => openShops(context)),
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                textField: true,
                label: t('catalog.search'),
                child: SearchBox(
                    controller: _query,
                    hint: t('catalog.searchPlaceholder'),
                    onSubmitted: (v) => openCatalog(context, query: v.trim())),
              ),
            ),
            const SizedBox(width: 10),
            HeaderIconButton(
                icon: Icons.filter_alt_outlined,
                label: t('catalog.filters'),
                background: Colors.white,
                onPressed: () => openCatalog(context, filters: true)),
          ],
        ),
        const Gap(18),
        SectionTitle(t('home.deals')),
        const Gap(8),
        ChipScroller(children: [
          QChip(t('common.all'),
              selected: _category.isEmpty,
              terra: true,
              onTap: () => setState(() => _category = '')),
          for (final c in kCategories)
            QChip(t('cat.$c'),
                selected: _category == c,
                onTap: () => setState(() => _category = c)),
        ]),
        const Gap(8),
        LoaderBuilder(
          reloadKey: '$_category|${app.reference.lat}|${app.reference.lng}',
          skeleton: const _GridSkeleton(),
          load: () async {
            final all = await app.api
                .searchProducts(category: _category, ref: app.refPoint);
            return [
              ...all.where((p) => p.promo != null),
              ...all.where((p) => p.promo == null)
            ].take(8).toList();
          },
          builder: (context, products, _) {
            if (products.isEmpty)
              return EmptyState(img: '🔎', title: t('common.noResults'));
            return Column(
              children: [
                TwoColumnGrid(
                    children: [for (final p in products) ProductCard(info: p)]),
                const Gap(14),
                QButton(t('home.seeCatalog'),
                    kind: BtnKind.ghost,
                    onPressed: () => openCatalog(context, category: _category)),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton();
  @override
  Widget build(BuildContext context) => TwoColumnGrid(
      children: [for (var i = 0; i < 4; i++) const Skeleton(height: 200)]);
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
            colors: [Color(0xFFFBF3D5), Color(0xFFE9F0D6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
      ),
      child: Stack(
        children: [
          Positioned(
              right: -6,
              bottom: -10,
              child: ExcludeSemantics(
                  child: CustomPaint(
                      size: const Size(130, 130),
                      painter: _MagnifierPainter()))),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                    width: 190,
                    child: Text(t('home.hero'), style: display(23))),
                const SizedBox(height: 12),
                QButton(t('home.viewAll'),
                    kind: BtnKind.terra,
                    small: true,
                    block: false,
                    onPressed: onTap),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lente d'ingrandimento con cuore (illustrazione del banner di MU-Fig.1a).
class _MagnifierPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 120;
    final center = Offset(48 * s, 48 * s);
    canvas.drawCircle(center, 32 * s, Paint()..color = const Color(0xFFE6F0D9));
    canvas.drawCircle(
        center,
        32 * s,
        Paint()
          ..color = C.greenDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 * s);
    canvas.drawLine(
        Offset(72 * s, 72 * s),
        Offset(104 * s, 104 * s),
        Paint()
          ..color = C.greenDark
          ..strokeWidth = 12 * s
          ..strokeCap = StrokeCap.round);
    final heart = Path()
      ..moveTo(48 * s, 66 * s)
      ..cubicTo(30 * s, 55 * s, 30 * s, 43 * s, 36 * s, 38 * s)
      ..cubicTo(42 * s, 33 * s, 48 * s, 38 * s, 48 * s, 38 * s)
      ..cubicTo(48 * s, 38 * s, 54 * s, 33 * s, 60 * s, 38 * s)
      ..cubicTo(66 * s, 43 * s, 66 * s, 55 * s, 48 * s, 66 * s)
      ..close();
    canvas.drawPath(heart, Paint()..color = C.terra);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
