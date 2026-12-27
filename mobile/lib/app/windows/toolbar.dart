import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../context.dart';
import '../navigation.dart';

class WorkspaceToolbar extends StatelessWidget {
  final Destination section;
  final bool narrow, nested, canBack;
  final int unread;
  final String? detailLabel;
  final VoidCallback menu, back, root, search, inbox, profile;
  const WorkspaceToolbar(
      {super.key,
      required this.section,
      this.detailLabel,
      required this.narrow,
      required this.nested,
      required this.canBack,
      required this.unread,
      required this.menu,
      required this.back,
      required this.root,
      required this.search,
      required this.inbox,
      required this.profile});
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    final ancestor = switch (section) {
      Destination.sales ||
      Destination.purchases ||
      Destination.expenses =>
        c.t('Operations', 'عملیات'),
      Destination.catalog ||
      Destination.inventory ||
      Destination.production =>
        c.t('Catalog & stock', 'کالا و موجودی'),
      Destination.reports || Destination.advice => c.t('Insights', 'بینش'),
      _ => c.t('Workspace', 'فضای کاری')
    };
    final searchLabel = c.t('Search ${b.name}', 'جست‌وجو در ${b.name}');
    return DecoratedBox(
        decoration: BoxDecoration(
            color: c.colors.surface,
            border: Border(bottom: BorderSide(color: c.colors.outlineVariant))),
        child: LayoutBuilder(builder: (c, box) {
          final roomy =
              box.maxWidth >= 840 && MediaQuery.textScalerOf(c).scale(14) < 20;
          final tiny = box.maxWidth < 360 ||
              (narrow && MediaQuery.textScalerOf(c).scale(16) > 24);
          return Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                  narrow ? 4 : 12, 4, narrow ? 4 : 16, 4),
              child: Row(children: [
                if (narrow)
                  TextButton.icon(
                      onPressed: menu,
                      icon: const Icon(Icons.menu, size: 18),
                      label: Text(c.t('Menu', 'منو'))),
                if (canBack)
                  IconButton(
                      tooltip: c.t('Back · Alt+Left', 'بازگشت · Alt+Left'),
                      onPressed: back,
                      icon: const BackButtonIcon()),
                Expanded(
                    child: Row(children: [
                  if (roomy) ...[
                    Text(ancestor,
                        style: TextStyle(
                            color: c.colors.onSurfaceVariant, fontSize: 13)),
                    const SizedBox(width: 6),
                    Icon(Icons.chevron_right,
                        size: 16, color: c.colors.onSurfaceVariant),
                    const SizedBox(width: 6)
                  ],
                  Flexible(
                      child: nested
                          ? TextButton(
                              onPressed: root,
                              child: Text(section.label(c),
                                  maxLines: 1, overflow: TextOverflow.ellipsis))
                          : Text(section.label(c),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w600))),
                  if (roomy && nested) ...[
                    const Icon(Icons.chevron_right, size: 16),
                    Flexible(
                        child: Text(detailLabel ?? c.t('Details', 'جزئیات'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: c.colors.onSurfaceVariant,
                                fontSize: 13)))
                  ]
                ])),
                if (tiny)
                  PopupMenuButton<int>(
                      tooltip: c.t('Workspace tools', 'ابزارهای فضای کاری'),
                      icon: const Icon(Icons.more_vert),
                      onSelected: (i) => [search, inbox, profile][i](),
                      itemBuilder: (c) => [
                            PopupMenuItem(value: 0, child: Text(searchLabel)),
                            PopupMenuItem(
                                value: 1,
                                child: Text(
                                    '${c.t('Notifications', 'اعلان‌ها')} · ${digits('$unread', c.fa)}')),
                            PopupMenuItem(value: 2, child: Text(b.actor.name))
                          ])
                else ...[
                  if (roomy)
                    ConstrainedBox(
                        constraints:
                            BoxConstraints(maxWidth: box.maxWidth * .34),
                        child: OutlinedButton(
                            onPressed: search,
                            style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 36),
                                foregroundColor: c.colors.onSurfaceVariant),
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.search, size: 17),
                              const SizedBox(width: 8),
                              Flexible(
                                  child: Text(searchLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis)),
                              const SizedBox(width: 12),
                              DecoratedBox(
                                  decoration: BoxDecoration(
                                      color: c.colors.surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(4)),
                                  child: const Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 5, vertical: 1),
                                      child: Text('Ctrl K',
                                          textDirection: TextDirection.ltr,
                                          style: TextStyle(fontSize: 11))))
                            ])))
                  else
                    IconButton(
                        tooltip: '$searchLabel · Ctrl+K',
                        onPressed: search,
                        icon: const Icon(Icons.search)),
                  const SizedBox(width: 4),
                  IconButton(
                      onPressed: inbox,
                      tooltip:
                          '${c.t('Notifications', 'اعلان‌ها')} · ${digits('$unread', c.fa)}',
                      icon: Badge(
                          isLabelVisible: unread > 0,
                          label: Text(
                              digits(unread > 99 ? '99+' : '$unread', c.fa)),
                          child: const Icon(Icons.notifications_outlined,
                              size: 20))),
                  if (!narrow) ...[
                    const SizedBox(width: 8),
                    SizedBox(
                        height: 20,
                        child: VerticalDivider(color: c.colors.outlineVariant)),
                    const SizedBox(width: 8)
                  ],
                  Tooltip(
                      message: '${b.actor.name} · ${c.roleName(b.actor.role)}',
                      child: IconButton(
                          onPressed: profile,
                          icon: CircleAvatar(
                              radius: 15,
                              backgroundColor: c.colors.primaryContainer,
                              child: Text(
                                  b.actor.name.characters.take(1).toString(),
                                  style: TextStyle(
                                      color: c.colors.primary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600))))),
                ]
              ]));
        }));
  }
}
