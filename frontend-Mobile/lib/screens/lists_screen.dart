import 'package:flutter/material.dart';

import '../core/models.dart';
import '../i18n/i18n.dart';
import '../nav.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ListsScreen extends StatelessWidget {
  const ListsScreen({super.key});

  Future<void> _confirmDelete(
      BuildContext context, AppState app, ShoppingList list) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('lists.deleteTitle')),
        content: Text(t('lists.deleteText', {'name': list.name})),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(t('common.cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.terra),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(t('common.delete')),
          ),
        ],
      ),
    );
    if (ok == true) {
      app.removeList(list.id);
      app.toast(t('lists.deleted'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final offline = app.offline;
    final totalItems = app.lists.fold<int>(0, (s, l) => s + l.count);
    return SheetScaffold(
      title: t('lists.title'),
      floating: Semantics(
        button: true,
        label: t('lists.addList'),
        child: Material(
          color: offline ? const Color(0xFFB9B2A2) : C.terra,
          shape: const CircleBorder(),
          elevation: 4,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: offline ? null : () => openListEdit(context),
            child: const SizedBox(
                width: 58,
                height: 58,
                child: ExcludeSemantics(
                    child: Icon(Icons.add_rounded,
                        color: Colors.white, size: 28))),
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 100),
      children: [
        if (offline) ...[Notice(t('lists.offlineReadOnly')), const Gap(12)],
        SectionTitle(t('lists.yours')),
        const Gap(10),
        for (final list in app.lists)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              accent: C.header,
              padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
              onTap: () => openList(context, list.id),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                          color: C.greenPale, shape: BoxShape.circle),
                      child: Text('${list.count}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, color: C.greenDark)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(list.name,
                            style: const TextStyle(
                                color: C.greenDark,
                                fontWeight: FontWeight.w700,
                                fontSize: 15.5)),
                        Text(
                            '${t('lists.productsCount', {
                                  'n': list.count
                                })} · ${money(list.total)}',
                            style: const TextStyle(
                                color: C.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: t('lists.delete', {'name': list.name}),
                    icon: const Icon(Icons.close_rounded,
                        size: 20, color: C.muted),
                    onPressed: offline
                        ? null
                        : () => _confirmDelete(context, app, list),
                  ),
                ],
              ),
            ),
          ),
        AppCard(
          onTap: offline ? null : () => openListEdit(context),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('lists.addList'),
                    style: const TextStyle(
                        color: C.greenDark, fontWeight: FontWeight.w700)),
                Text(t('lists.addListHint'),
                    style: const TextStyle(color: C.muted, fontSize: 12.5)),
              ],
            ),
          ),
        ),
        if (app.lists.isNotEmpty) ...[
          const Gap(12),
          Center(
              child: Text(
                  t('lists.summary',
                      {'lists': app.lists.length, 'items': totalItems}),
                  style: const TextStyle(color: C.muted, fontSize: 12.5))),
          if (app.loggedIn)
            Center(
                child: Text(t('lists.synced'),
                    style: const TextStyle(color: C.muted, fontSize: 12.5))),
        ],
      ],
    );
  }
}
