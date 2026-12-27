import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/business.dart';
import '../../features/insights/attention.dart';
import '../../features/settings/settings.dart';
import '../../shared/desktop.dart';
import '../context.dart';
import '../navigation.dart';
import '../search.dart';
import 'sidebar.dart';
import 'toolbar.dart';

/// Each visited section owns a Navigator. Following an invoice or stock link
/// keeps the Windows frame in place, even when a different section is visited.
class WindowsWorkspace extends StatefulWidget {
  const WindowsWorkspace({super.key});
  @override
  State<WindowsWorkspace> createState() => _WindowsWorkspaceState();
}

class _SectionStack extends NavigatorObserver {
  final key = GlobalKey<NavigatorState>();
  final find = SectionFind();
  final labels = Expando<String>();
  Route<dynamic>? top;
  String? get label => top == null ? null : labels[top!];
  void describe(Route<dynamic> route, String title) {
    if (labels[route] != title) {
      labels[route] = title;
      if (route == top) changed();
    }
  }

  final VoidCallback changed;
  _SectionStack(this.changed);
  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    top = topRoute;
    changed();
  }
}

class _WindowsWorkspaceState extends State<WindowsWorkspace> {
  final scaffold = GlobalKey<ScaffoldState>();
  Destination section = Destination.overview;
  final stacks = <Destination, _SectionStack>{};
  final folded = <String>{};
  bool framePending = false;
  void refreshBar() {
    if (framePending || !mounted) return;
    framePending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      framePending = false;
      if (mounted) setState(() {});
    });
  }

  _SectionStack stackFor(Destination d) =>
      stacks.putIfAbsent(d, () => _SectionStack(refreshBar));
  void go(Destination d, {bool toRoot = false}) {
    if (!mounted || !d.allowed(context.book) || d == Destination.more) return;
    if (d == section || toRoot)
      stacks[d]?.key.currentState?.popUntil((r) => r.isFirst);
    // Opening a link to a previously folded group reveals its selection.
    setState(() {
      section = d;
      folded.remove(switch (d) {
        Destination.sales ||
        Destination.purchases ||
        Destination.expenses =>
          'operations',
        Destination.catalog ||
        Destination.inventory ||
        Destination.production =>
          'catalog',
        Destination.reports || Destination.advice => 'insights',
        _ => ''
      });
    });
  }

  Future<void> back() async {
    if (scaffold.currentState?.isDrawerOpen == true) {
      scaffold.currentState!.closeDrawer();
      return;
    }
    if (stacks[section]?.find.closePane() == true) return;
    final n = stacks[section]?.key.currentState;
    if (n != null && n.canPop()) {
      await n.maybePop();
      return;
    }
    if (section != Destination.overview) go(Destination.overview);
  }

  Future<void> jump() async {
    final hit = await searchWorkspace(context);
    if (!mounted || hit == null || !hit.section.allowed(context.book)) return;
    go(hit.section, toRoot: true);
    if (hit.record == null) return;
    await WidgetsBinding.instance.endOfFrame;
    if (mounted && section == hit.section)
      await stacks[section]?.key.currentState?.pushNamed(
          '/workspace/${context.book.id}/${section.name}/${hit.record}');
  }

  void storage() {
    stacks[section]
        ?.key
        .currentState
        ?.push(MaterialPageRoute<void>(builder: (_) => const LocalStatus()));
  }

  void find() {
    if (stacks[section]?.find.invoke() != true) jump();
  }

  @override
  Widget build(BuildContext c) {
    final b = c.book;
    if (!section.allowed(b)) section = Destination.overview;
    final active = stackFor(section),
        nested = active.key.currentState?.canPop() ?? false;
    final unread = notifications(b)
        .where((a) => a['resolved'] == null && !isRead(b, a['id']))
        .length;
    final inventory = b.actor.role == Role.inventory;
    return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyK, control: true): jump,
          const SingleActivator(LogicalKeyboardKey.keyF, control: true): find,
          const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): back,
          const SingleActivator(LogicalKeyboardKey.digit1, control: true): () =>
              go(Destination.overview),
          const SingleActivator(LogicalKeyboardKey.digit2, control: true): () =>
              go(inventory
                  ? (b.stock ? Destination.inventory : Destination.catalog)
                  : Destination.sales),
          const SingleActivator(LogicalKeyboardKey.digit3, control: true): () =>
              go(b.stock && !inventory && b.actor.role != Role.sales
                  ? Destination.inventory
                  : Destination.catalog),
        },
        child: Focus(
            autofocus: true,
            child: LayoutBuilder(builder: (c, box) {
              final width = box.maxWidth - MediaQuery.paddingOf(c).horizontal;
              final narrow = width < 600,
                  canPin = DesktopLayout.canPin(width),
                  rail = DesktopLayout.collapsed(
                      width, b.prefs['compactNav'] as bool?);
              void openMenu() => scaffold.currentState?.openDrawer();
              void resize() {
                if (!canPin) {
                  openMenu();
                  return;
                }
                runLocal(
                    c,
                    () => c.desk.edit(
                        Ability.personal, (b) => b.prefs['compactNav'] = !rail),
                    notify: false);
              }

              Widget sidebar(bool drawer) => WorkspaceSidebar(
                  rail: !drawer && rail,
                  drawer: drawer,
                  canPin: canPin,
                  current: section,
                  folded: folded,
                  fold: (g) => setState(() {
                        if (!folded.remove(g)) folded.add(g);
                      }),
                  go: (d) {
                    if (drawer) scaffold.currentState?.closeDrawer();
                    go(d);
                  },
                  resize: resize,
                  storage: () {
                    if (drawer) scaffold.currentState?.closeDrawer();
                    storage();
                  });
              return PopScope(
                  canPop: !nested && section == Destination.overview,
                  onPopInvokedWithResult: (p, _) {
                    if (!p) back();
                  },
                  child: Scaffold(
                      key: scaffold,
                      drawer: !canPin
                          ? Drawer(
                              width: DesktopLayout.sidebar,
                              child: SafeArea(child: sidebar(true)))
                          : null,
                      body: SafeArea(
                          child: Row(children: [
                        if (!narrow) sidebar(false),
                        Expanded(
                            child: Column(children: [
                          WorkspaceToolbar(
                              section: section,
                              detailLabel: active.label,
                              narrow: narrow,
                              nested: nested,
                              canBack:
                                  nested || section != Destination.overview,
                              unread: unread,
                              back: back,
                              menu: openMenu,
                              root: () => go(section),
                              search: jump,
                              inbox: () => go(Destination.alerts),
                              profile: () => go(Destination.settings)),
                          Expanded(
                              child: Stack(fit: StackFit.expand, children: [
                            for (final e in stacks.entries
                                .where((e) => e.key.allowed(b)))
                              Offstage(
                                  key: ValueKey(e.key),
                                  offstage: e.key != section,
                                  child: ExcludeFocus(
                                      excluding: e.key != section,
                                      child: TickerMode(
                                          enabled: e.key == section,
                                          child: WindowsSection(
                                              windowWidth: width,
                                              find: e.value.find,
                                              describe: e.value.describe,
                                              child: HeroControllerScope.none(
                                                  child: Navigator(
                                                      key: e.value.key,
                                                      observers: [e.value],
                                                      onGenerateRoute: (s) => s
                                                                  .name ==
                                                              '/'
                                                          ? MaterialPageRoute<void>(
                                                              settings: s,
                                                              builder: (_) =>
                                                                  e.key.page())
                                                          : resolveRoute(
                                                              s, c.desk)))))))
                          ])),
                        ]))
                      ]))));
            })));
  }
}
