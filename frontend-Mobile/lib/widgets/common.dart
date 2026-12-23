import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/api.dart';
import '../i18n/i18n.dart';
import '../state/app_state.dart';
import '../theme.dart';

// ---------------------------------------------------------------------------
// Struttura di pagina: header verde + pannello crema con angoli arrotondati
// ---------------------------------------------------------------------------

class HeaderIconButton extends StatelessWidget {
  const HeaderIconButton(
      {super.key,
      required this.icon,
      required this.label,
      required this.onPressed,
      this.terra = false,
      this.background});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool terra;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: background ?? (terra ? C.terra : Colors.white),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: SizedBox(
            width: 46,
            height: 46,
            child: ExcludeSemantics(
                child: Icon(icon,
                    color: terra ? Colors.white : C.terraText, size: 24)),
          ),
        ),
      ),
    );
  }
}

class SheetScaffold extends StatelessWidget {
  const SheetScaffold({
    super.key,
    required this.title,
    this.actions = const [],
    this.children = const [],
    this.body,
    this.headerBottom,
    this.bottom,
    this.floating,
    this.onBack,
    this.padding = const EdgeInsets.fromLTRB(16, 22, 16, 28),
    this.showBack = true,
    this.drawer,
    this.endDrawer,
    this.scaffoldKey,
    this.customHeader,
  });

  final Widget? customHeader;
  final String title;
  final List<Widget> actions;
  final List<Widget> children;
  final Widget? body;
  final Widget? headerBottom;
  final Widget? bottom;
  final Widget? floating;
  final VoidCallback? onBack;
  final EdgeInsets padding;
  final bool showBack;
  final Widget? drawer;
  final Widget? endDrawer;
  final GlobalKey<ScaffoldState>? scaffoldKey;

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    return Scaffold(
      key: scaffoldKey,
      endDrawer: endDrawer,
      backgroundColor: C.header,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Column(
                children: [
                  customHeader ??
                      Row(
                        children: [
                          if (showBack) ...[
                            HeaderIconButton(
                              icon: Icons.arrow_back_rounded,
                              label: t('common.back'),
                              onPressed: onBack ??
                                  () => Navigator.of(context).maybePop(),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          ...actions
                              .expand((a) => [const SizedBox(width: 8), a]),
                        ],
                      ),
                  if (headerBottom != null) ...[
                    const SizedBox(height: 14),
                    headerBottom!
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: C.cream,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: body ??
                          ListView(
                            padding: padding,
                            children: children,
                          ),
                    ),
                    if (floating != null)
                      Positioned(right: 18, bottom: 18, child: floating!),
                  ],
                ),
              ),
            ),
          ),
          if (bottom != null)
            Material(
              color: C.cream,
              child: SafeArea(
                  top: false,
                  child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: bottom)),
            )
          else
            Container(
                color: C.cream, height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Testi e blocchi
// ---------------------------------------------------------------------------

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 2),
        child: Semantics(
            header: true,
            child: Text(text, style: display(19, weight: FontWeight.w600))),
      );
}

class AppCard extends StatelessWidget {
  const AppCard(
      {super.key,
      required this.child,
      this.accent,
      this.color,
      this.padding = const EdgeInsets.all(14),
      this.onTap});
  final Widget child;
  final Color? accent;
  final Color? color;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      decoration: BoxDecoration(
        color: color ?? C.creamLight,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1A39522F), blurRadius: 10, offset: Offset(0, 2))
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (accent != null) Container(width: 5, color: accent),
            Expanded(child: Padding(padding: padding, child: child)),
          ],
        ),
      ),
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: content),
    );
  }
}

enum NoticeKind { info, ok, danger }

class Notice extends StatelessWidget {
  const Notice(this.text, {super.key, this.kind = NoticeKind.info});
  final String text;
  final NoticeKind kind;
  @override
  Widget build(BuildContext context) {
    final bg = switch (kind) {
      NoticeKind.info => C.yellow,
      NoticeKind.ok => C.greenPale,
      NoticeKind.danger => C.dangerPale
    };
    final fg = switch (kind) {
      NoticeKind.info => const Color(0xFF5A4A0F),
      NoticeKind.ok => C.greenDark,
      NoticeKind.danger => C.danger
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Text(text,
            style: TextStyle(
                color: fg,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                height: 1.35)),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text,
      {super.key, this.bg = C.greenPale, this.fg = C.greenDark});
  final String text;
  final Color bg;
  final Color fg;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Text(text,
            style: TextStyle(
                color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
      );
}

class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.height = 80});
  final double height;
  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(
            color: const Color(0xFFE8E3D6),
            borderRadius: BorderRadius.circular(14)),
      );
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 4, this.height = 82});
  final int count;
  final double height;
  @override
  Widget build(BuildContext context) => Semantics(
        label: t('common.loading'),
        liveRegion: true,
        child: Column(children: [
          for (var i = 0; i < count; i++)
            Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Skeleton(height: height))
        ]),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key,
      required this.img,
      required this.title,
      this.text,
      this.action});
  final String img;
  final String title;
  final String? text;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
        child: Column(
          children: [
            ExcludeSemantics(
                child: Text(img, style: const TextStyle(fontSize: 40))),
            const SizedBox(height: 8),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: C.greenDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
            if (text != null) ...[
              const SizedBox(height: 4),
              Text(text!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: C.muted))
            ],
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      );
}

class Gap extends StatelessWidget {
  const Gap(this.size, {super.key});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(height: size, width: size);
}

// ---------------------------------------------------------------------------
// Pulsanti, chip, campi
// ---------------------------------------------------------------------------

enum BtnKind { primary, terra, ghost }

class QButton extends StatelessWidget {
  const QButton(this.label,
      {super.key,
      required this.onPressed,
      this.kind = BtnKind.primary,
      this.icon,
      this.small = false,
      this.block = true});
  final String label;
  final VoidCallback? onPressed;
  final BtnKind kind;
  final IconData? icon;
  final bool small;
  final bool block;

  @override
  Widget build(BuildContext context) {
    final size = Size(block ? double.infinity : 0, small ? 40 : 50);
    const shape = StadiumBorder();
    const text = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    if (kind == BtnKind.ghost) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: C.greenDark,
          minimumSize: size,
          shape: shape,
          textStyle: text,
          side: const BorderSide(color: C.greenDark, width: 1.5),
        ),
        child: child,
      );
    }
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: kind == BtnKind.terra ? C.terra : C.header,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFB9C4B4),
        disabledForegroundColor: Colors.white,
        minimumSize: size,
        shape: shape,
        textStyle: text,
      ),
      child: child,
    );
  }
}

class LinkButton extends StatelessWidget {
  const LinkButton(this.label,
      {super.key, required this.onPressed, this.color = C.terraText});
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
            foregroundColor: color,
            minimumSize: const Size(48, 44),
            textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline)),
        child: Text(label),
      );
}

class QChip extends StatelessWidget {
  const QChip(this.label,
      {super.key,
      required this.selected,
      required this.onTap,
      this.terra = false,
      this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool terra;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final on = terra ? C.terra : C.header;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? on : Colors.white,
        shape: StadiumBorder(
            side: BorderSide(color: selected ? on : C.greenSoft, width: 1.5)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ExcludeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon,
                          size: 16,
                          color: selected ? Colors.white : C.greenDark),
                      const SizedBox(width: 6)
                    ],
                    Text(label,
                        style: TextStyle(
                            color: selected ? Colors.white : C.greenDark,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Riga di chip scorrevole in orizzontale.
class ChipScroller extends StatelessWidget {
  const ChipScroller({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 46,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: children.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => Center(child: children[i]),
        ),
      );
}

class QField extends StatelessWidget {
  const QField({
    super.key,
    required this.label,
    required this.controller,
    this.error,
    this.obscure = false,
    this.keyboardType,
    this.readOnly = false,
    this.enabled = true,
    this.autofillHints,
    this.hint,
    this.maxLines = 1,
    this.textInputAction,
    this.onSubmitted,
  });
  final String label;
  final TextEditingController controller;
  final String? error;
  final bool obscure;
  final TextInputType? keyboardType;
  final bool readOnly;
  final bool enabled;
  final Iterable<String>? autofillHints;
  final String? hint;
  final int maxLines;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      readOnly: readOnly,
      enabled: enabled,
      autofillHints: autofillHints,
      maxLines: maxLines,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      style: const TextStyle(fontSize: 15, color: C.text),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: error,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        labelStyle: const TextStyle(
            color: C.greenDark, fontWeight: FontWeight.w600, fontSize: 15),
        errorStyle:
            const TextStyle(color: C.danger, fontWeight: FontWeight.w600),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: C.header, width: 2)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: C.danger, width: 1.5)),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: C.danger, width: 2)),
      ),
    );
  }
}

class SearchBox extends StatelessWidget {
  const SearchBox(
      {super.key,
      required this.controller,
      required this.hint,
      this.onChanged,
      this.onSubmitted,
      this.dense = false});
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool dense;
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x1A39522F),
                  blurRadius: 10,
                  offset: Offset(0, 2))
            ]),
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF6D7869)),
            prefixIcon: const Icon(Icons.search_rounded, color: C.greenDark),
            border: InputBorder.none,
            isDense: dense,
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
          ),
        ),
      );
}

class QSwitchRow extends StatelessWidget {
  const QSwitchRow(
      {super.key,
      required this.label,
      required this.value,
      required this.onChanged});
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 15))),
            Switch(
              value: value,
              onChanged: onChanged,
              activeTrackColor: C.header,
            ),
          ],
        ),
      );
}

class QtyStepper extends StatelessWidget {
  const QtyStepper(
      {super.key,
      required this.value,
      required this.onMinus,
      required this.onPlus,
      required this.minusLabel,
      required this.plusLabel});
  final int value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final String minusLabel;
  final String plusLabel;

  Widget _btn(IconData icon, String label, VoidCallback? onTap) => Semantics(
        button: true,
        enabled: onTap != null,
        label: label,
        child: Material(
          color: Colors.white,
          shape: CircleBorder(
              side: BorderSide(
                  color: onTap == null ? const Color(0xFFE3DECF) : C.greenSoft,
                  width: 1.5)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
                width: 40,
                height: 40,
                child: ExcludeSemantics(
                    child: Icon(icon,
                        size: 18,
                        color: onTap == null
                            ? const Color(0xFFB0B8AC)
                            : C.greenDark))),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn(Icons.remove_rounded, minusLabel, onMinus),
          SizedBox(
              width: 30,
              child: Text('$value',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15))),
          _btn(Icons.add_rounded, plusLabel, onPlus),
        ],
      );
}

class StarRating extends StatelessWidget {
  const StarRating(this.value, {super.key, this.size = 15});
  final double value;
  final double size;
  @override
  Widget build(BuildContext context) {
    final full = value.round();
    return Semantics(
      label: t('shop.ratingOf', {'n': value.toStringAsFixed(1)}),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 5; i++)
              Icon(Icons.star_rounded,
                  size: size,
                  color: i <= full ? C.star : const Color(0xFFCDC6B4))
          ],
        ),
      ),
    );
  }
}

/// Foto del prodotto; se [img] non è un asset (liste vecchie, segnaposto) mostra il testo.
class ProductImage extends StatelessWidget {
  const ProductImage(this.img, {super.key, this.fontSize = 24});
  final String img;
  final double fontSize;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: img.startsWith('assets/')
            ? Image.asset(img,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (_, __, ___) =>
                    Icon(Icons.image_not_supported_outlined, size: fontSize))
            : Center(child: Text(img, style: TextStyle(fontSize: fontSize))),
      );
}

class imgThumb extends StatelessWidget {
  const imgThumb(this.img,
      {super.key, this.size = 52, this.tint = 0, this.circle = false});
  final String img;
  final double size;
  final int tint;
  final bool circle;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            color: C.tints[tint % 4],
            borderRadius: BorderRadius.circular(circle ? size : 12)),
        child: ProductImage(img, fontSize: size * 0.5),
      );
}

int tintOf(String id) =>
    (int.tryParse(id.replaceAll(RegExp(r'\D'), '')) ?? 0) % 4;

// ---------------------------------------------------------------------------
// Caricamento asincrono con skeleton / errori
// ---------------------------------------------------------------------------

class LoaderBuilder<T> extends StatefulWidget {
  const LoaderBuilder(
      {super.key,
      required this.load,
      required this.builder,
      this.reloadKey,
      this.skeleton});
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, bool refreshing) builder;
  final Object? reloadKey;
  final Widget? skeleton;
  @override
  State<LoaderBuilder<T>> createState() => _LoaderBuilderState<T>();
}

class _LoaderBuilderState<T> extends State<LoaderBuilder<T>> {
  T? _data;
  bool _hasData = false;
  bool _loading = true;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(LoaderBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadKey != widget.reloadKey) {
      setState(() {
        _loading = true;
        _error = null;
      });
      _fetch();
    }
  }

  Future<void> _fetch() async {
    final generation = ++_generation;
    try {
      final data = await widget.load();
      if (!mounted || generation != _generation) return;
      setState(() {
        _data = data;
        _hasData = true;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = e.code;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = 'error';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    if (_error != null && !_hasData) {
      return Notice(
          _error == 'offline' ? t('offline.unavailable') : t('err.error'),
          kind: _error == 'offline' ? NoticeKind.info : NoticeKind.danger);
    }
    if (!_hasData) return widget.skeleton ?? const SkeletonList();
    return widget.builder(context, _data as T, _loading);
  }
}

/// Griglia a due colonne con altezza fissa per scheda (si adatta alla scala del testo).
class TwoColumnGrid extends StatelessWidget {
  const TwoColumnGrid({super.key, required this.children, this.extent = 214});
  final List<Widget> children;
  final double extent;
  @override
  Widget build(BuildContext context) {
    final scale =
        math.max(1.0, MediaQuery.textScalerOf(context).scale(14) / 14);
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: extent * scale,
      ),
      children: children,
    );
  }
}
