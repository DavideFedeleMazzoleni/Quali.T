import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/seed.dart';
import '../i18n/i18n.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

Future<void> showLocationSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.creamLight,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (_) => const _LocationSheet(),
  );
}

class _LocationSheet extends StatefulWidget {
  const _LocationSheet();
  @override
  State<_LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<_LocationSheet> {
  final _query = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<Place> get _matches {
    final q = _query.text.trim().toLowerCase();
    return kPlaces.where((p) => p.label.toLowerCase().contains(q)).toList();
  }

  Future<void> _gps(AppState app) async {
    setState(() => _busy = true);
    final ok = await app.useGps();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      Navigator.of(context).pop();
    } else {
      app.toast(t('location.gpsDenied'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          18, 20, 18, 22 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                    child: Text(t('location.title'),
                        style: display(21, weight: FontWeight.w600))),
                IconButton(
                    tooltip: t('common.close'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop()),
              ],
            ),
            const Gap(12),
            QButton(_busy ? t('common.loading') : t('location.useGps'),
                icon: Icons.my_location_rounded,
                kind: BtnKind.terra,
                onPressed: _busy ? null : () => _gps(app)),
            const Gap(8),
            Text(t('location.privacy'),
                style: const TextStyle(color: C.muted, fontSize: 12.5)),
            const Gap(16),
            QField(
                label: t('location.address'),
                controller: _query,
                hint: t('location.addressPlaceholder'),
                keyboardType: TextInputType.streetAddress),
            const Gap(10),
            // I controller ricostruiscono la lista: usiamo un ValueListenableBuilder.
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _query,
              builder: (context, _, __) {
                final matches = _matches;
                if (matches.isEmpty)
                  return Text(t('common.noResults'),
                      style: const TextStyle(color: C.muted));
                return Column(
                  children: [
                    for (final place in matches)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: QChip(
                            place.label,
                            icon: Icons.place_outlined,
                            selected:
                                !app.usingGps && app.reference.id == place.id,
                            onTap: () {
                              app.setPlace(place);
                              Navigator.of(context).pop();
                            },
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
