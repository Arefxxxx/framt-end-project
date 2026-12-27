import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/format.dart';
import '../../domain/business.dart';
import '../../features/insights/attention.dart';
import '../../features/settings/settings.dart';
import '../../shared/layout.dart';
import '../context.dart';
import '../navigation.dart';
import '../search.dart';

class AndroidWorkspace extends StatefulWidget {
  const AndroidWorkspace({super.key});
  @override
  State<AndroidWorkspace> createState() => _AndroidWorkspaceState();
}

class _AndroidWorkspaceState extends State<AndroidWorkspace> {
  Destination current = Destination.overview;
  final visited = <Destination>{Destination.overview};
  final key = GlobalKey<ScaffoldState>();
  void go(Destination d) {
    if (!d.allowed(context.book)) return;
    setState(() {
      current = d;
      visited.add(d);
    });
  }

  Future<void> jump() async {
    final hit = await searchWorkspace(context);
    if (hit == null || !mounted || !hit.section.allowed(context.book)) return;
    go(hit.section);
    if (hit.record != null)
      await Navigator.of(context).pushNamed(
          '/workspace/${context.book.id}/${hit.section.name}/${hit.record}');
  }

  @override
  Widget build(BuildContext c) {
    final b = c.book;
    final width = MediaQuery.sizeOf(c).width;
    final phone = width < 600;
    final small = (b.prefs['compactRail'] as bool?) ?? width < 1200;
    final collapsed = width < 840 || small;
    final allowed = Destination.values.where((d) => d.allowed(b)).toList();
    final dest = allowed.contains(current) ? current : Destination.overview;
    final roots = [
      Destination.overview,
      b.actor.role == Role.inventory
          ? (b.stock ? Destination.inventory : Destination.catalog)
          : Destination.sales,
      b.actor.role == Role.inventory
          ? (b.stock ? Destination.catalog : Destination.settings)
          : b.stock && b.actor.role != Role.sales
              ? Destination.inventory
              : Destination.catalog,
      Destination.more
    ];
    final navIndex = roots.indexOf(dest);
    final unseen = notifications(b)
        .where((a) => !isRead(b, a['id']) && a['resolved'] == null)
        .length;
    Widget more() => WorkPage(
            title: c.t('All destinations', 'همهٔ بخش‌ها'),
            eyebrow: b.name,
            children: [
              Surface(
                  padding: EdgeInsets.zero,
                  child: Column(children: [
                    for (final d in allowed.where((d) => d != Destination.more))
                      ListTile(
                          leading: Icon(d.icon),
                          title: Text(d.label(c)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => go(d))
                  ]))
            ]);
    Widget sidebar(bool rail, bool drawer) {
      Widget item(Destination d) {
        final selected = dest == d;
        void tap() {
          if (drawer) Navigator.pop(c);
          go(d);
        }

        return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Material(
                color:
                    selected ? c.colors.primaryContainer : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
                child: rail
                    ? IconButton(
                        isSelected: selected,
                        tooltip: d.label(c),
                        onPressed: tap,
                        icon: Icon(d.icon,
                            color: selected
                                ? c.colors.primary
                                : c.colors.onSurfaceVariant,
                            size: 21))
                    : ListTile(
                        dense: true,
                        selected: selected,
                        selectedColor: c.colors.primary,
                        contentPadding:
                            const EdgeInsetsDirectional.only(start: 12, end: 8),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(7)),
                        leading: Icon(d.icon, size: 20),
                        title: Text(d.label(c),
                            style: TextStyle(
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w400)),
                        onTap: tap)));
      }

      final groups = [
        ('', [Destination.overview]),
        (
          c.t('Operations', 'عملیات'),
          [Destination.sales, Destination.purchases, Destination.expenses]
        ),
        (
          c.t('Catalog & stock', 'کالا و موجودی'),
          [Destination.catalog, Destination.inventory, Destination.production]
        ),
        (
          c.t('Insights', 'بینش'),
          [Destination.reports, Destination.advice, Destination.alerts]
        )
      ];
      return Container(
          width: rail ? 72 : 224,
          decoration: BoxDecoration(
              color: c.colors.surface,
              border: BorderDirectional(
                  end: BorderSide(color: c.colors.outlineVariant))),
          child: Column(children: [
            Padding(
                padding: EdgeInsets.symmetric(
                    vertical: 20, horizontal: rail ? 0 : 14),
                child: Align(
                    alignment: rail
                        ? Alignment.center
                        : AlignmentDirectional.centerStart,
                    child: Brand(compact: rail))),
            const Divider(),
            Expanded(
                child: ListView(children: [
              for (final group in groups) ...[
                if (group.$1 != '' && !rail)
                  Padding(
                      padding:
                          const EdgeInsetsDirectional.fromSTEB(20, 15, 10, 5),
                      child: Text(group.$1,
                          style: TextStyle(
                              fontSize: 12,
                              color: c.colors.onSurfaceVariant,
                              fontWeight: FontWeight.w600)))
                else
                  const SizedBox(height: 8),
                for (final d in group.$2.where((d) => d.allowed(b))) item(d)
              ]
            ])),
            const Divider(),
            if (Destination.team.allowed(b)) item(Destination.team),
            item(Destination.settings),
            if (!drawer)
              IconButton(
                  tooltip: c.t('Change navigation width', 'تغییر عرض منو'),
                  icon: Icon(rail ? Icons.menu_open : Icons.last_page),
                  onPressed: width < 840
                      ? () => key.currentState?.openDrawer()
                      : () => runLocal(
                          c,
                          () => c.desk.edit(Ability.personal,
                              (b) => b.prefs['compactRail'] = !collapsed),
                          notify: false)),
            const SizedBox(height: 8)
          ]));
    }

    return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyK, control: true): jump,
          const SingleActivator(LogicalKeyboardKey.digit1, control: true): () =>
              go(Destination.overview),
          const SingleActivator(LogicalKeyboardKey.digit2, control: true): () =>
              go(roots[1]),
          const SingleActivator(LogicalKeyboardKey.digit3, control: true): () =>
              go(roots[2])
        },
        child: Focus(
            autofocus: true,
            child: PopScope(
                canPop: dest == Destination.overview,
                onPopInvokedWithResult: (did, _) {
                  if (!did) go(Destination.overview);
                },
                child: Scaffold(
                    key: key,
                    drawer: !phone && width < 840
                        ? Drawer(child: SafeArea(child: sidebar(false, true)))
                        : null,
                    body: SafeArea(
                        child: Row(children: [
                      if (!phone) sidebar(collapsed, false),
                      Expanded(
                          child: Column(children: [
                        Container(
                            padding: EdgeInsetsDirectional.fromSTEB(
                                phone ? 8 : 20, 6, phone ? 8 : 18, 6),
                            decoration: BoxDecoration(
                                color: c.colors.surface,
                                border: Border(
                                    bottom: BorderSide(
                                        color: c.colors.outlineVariant))),
                            child: Row(children: [
                              Expanded(
                                  child: Align(
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: Tooltip(
                                          message: c.t(
                                              'Search sections and records · Ctrl+K',
                                              'جست‌وجو در بخش‌ها و سوابق · Ctrl+K'),
                                          child: TextButton.icon(
                                              style: TextButton.styleFrom(
                                                  alignment: AlignmentDirectional
                                                      .centerStart,
                                                  foregroundColor:
                                                      c.colors.onSurface),
                                              onPressed: jump,
                                              icon: const Icon(Icons.search,
                                                  size: 19),
                                              label: Text(phone ? c.t('Search', 'جست‌وجو') : c.t('Search ${b.name}', 'جست‌وجو در ${b.name}'),
                                                  overflow: TextOverflow.ellipsis))))),
                              if (!phone)
                                TextButton.icon(
                                    onPressed: () =>
                                        openPage(c, const LocalStatus()),
                                    icon: const Icon(Icons.storage_outlined,
                                        size: 15),
                                    label: Text(c.t(
                                        'On this device', 'در این دستگاه'))),
                              if (!phone && b.sample)
                                StatusTag(
                                    c.t('Sample workspace', 'فضای نمونه')),
                              IconButton(
                                  tooltip:
                                      '${c.t('Notifications', 'اعلان‌ها')} · ${digits('$unseen', c.fa)}',
                                  onPressed: () => go(Destination.alerts),
                                  icon: Icon(unseen > 0
                                      ? Icons.notifications_active_outlined
                                      : Icons.notifications_outlined)),
                              Tooltip(
                                  message: b.actor.name,
                                  child: IconButton(
                                      onPressed: () => go(Destination.settings),
                                      icon: CircleAvatar(
                                          radius: 15,
                                          backgroundColor:
                                              c.colors.primaryContainer,
                                          child: Text(
                                              b.actor.name.characters
                                                  .take(1)
                                                  .toString(),
                                              style: TextStyle(
                                                  fontSize: 13,
                                                  color: c.colors.primary)))))
                            ])),
                        Expanded(
                            child: IndexedStack(
                                index: allowed.indexOf(dest),
                                sizing: StackFit.expand,
                                children: [
                              for (final d in allowed)
                                KeyedSubtree(
                                    key: ValueKey(d),
                                    child: visited.contains(d) || dest == d
                                        ? (d == Destination.more
                                            ? more()
                                            : d.page())
                                        : const SizedBox.shrink())
                            ]))
                      ]))
                    ])),
                    bottomNavigationBar: phone
                        ? NavigationBar(
                            selectedIndex: navIndex < 0 ? 3 : navIndex,
                            onDestinationSelected: (i) => go(roots[i]),
                            destinations: [
                                for (final d in roots)
                                  NavigationDestination(
                                      icon: Icon(d.icon), label: d.label(c))
                              ])
                        : null))));
  }
}
