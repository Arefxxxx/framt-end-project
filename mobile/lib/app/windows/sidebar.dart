import 'package:flutter/material.dart';
import '../../domain/business.dart';
import '../../shared/desktop.dart';
import '../../shared/layout.dart';
import '../context.dart';
import '../navigation.dart';

class WorkspaceSidebar extends StatelessWidget {
  final Destination current;
  final bool rail, drawer, canPin;
  final Set<String> folded;
  final ValueChanged<String> fold;
  final ValueChanged<Destination> go;
  final VoidCallback resize, storage;
  const WorkspaceSidebar(
      {super.key,
      required this.current,
      required this.rail,
      required this.drawer,
      required this.canPin,
      required this.folded,
      required this.fold,
      required this.go,
      required this.resize,
      required this.storage});

  @override
  Widget build(BuildContext c) {
    final b = c.book;
    Widget link(Destination d) => _SideLink(
        key: ValueKey('side-${d.name}'),
        label: d.label(c),
        icon: d.icon,
        selected: current == d,
        rail: rail,
        press: () => go(d));
    final groups = <(String, String, List<Destination>)>[
      (
        'operations',
        c.t('Operations', 'عملیات'),
        [Destination.sales, Destination.purchases, Destination.expenses]
      ),
      (
        'catalog',
        c.t('Catalog & stock', 'کالا و موجودی'),
        [Destination.catalog, Destination.inventory, Destination.production]
      ),
      (
        'insights',
        c.t('Insights', 'بینش'),
        [Destination.reports, Destination.advice]
      ),
    ];
    final menu = <Widget>[
      link(Destination.overview),
      for (final group
          in groups.where((g) => g.$3.any((d) => d.allowed(b)))) ...[
        if (rail)
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 6, horizontal: 16),
              child: Divider())
        else
          Padding(
              padding: const EdgeInsets.only(top: 10),
              child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => fold(group.$1),
                  child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      child: Row(children: [
                        Expanded(
                            child: Text(group.$2,
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: c.colors.onSurfaceVariant))),
                        Icon(
                            folded.contains(group.$1)
                                ? Icons.expand_more
                                : Icons.expand_less,
                            size: 15,
                            color: c.colors.onSurfaceVariant)
                      ])))),
        if (rail || !folded.contains(group.$1))
          for (final d in group.$3.where((d) => d.allowed(b))) link(d),
      ]
    ];
    final footer = <Widget>[
      if (Destination.team.allowed(b)) link(Destination.team),
      link(Destination.settings),
      _SideLink(
          label: c.desk.busy
              ? c.t('Saving locally…', 'در حال ذخیرهٔ محلی…')
              : c.t('On this device', 'در این دستگاه'),
          icon: Icons.storage_outlined,
          rail: rail,
          press: storage),
      if (!drawer)
        _SideLink(
            label: !canPin
                ? c.t('Open full menu', 'باز کردن منوی کامل')
                : rail
                    ? c.t('Expand sidebar', 'گسترش منو')
                    : c.t('Collapse sidebar', 'جمع کردن منو'),
            icon: rail ? Icons.menu_open : Icons.vertical_split_outlined,
            rail: rail,
            press: resize),
    ];
    return SizedBox(
        width: rail ? DesktopLayout.rail : DesktopLayout.sidebar,
        child: Material(
            color: c.colors.surfaceContainerLow,
            child: DecoratedBox(
                decoration: BoxDecoration(
                    border: BorderDirectional(
                        end: BorderSide(color: c.colors.outlineVariant))),
                child: LayoutBuilder(builder: (c, box) {
                  final short = box.maxHeight < 560 ||
                      MediaQuery.textScalerOf(c).scale(14) > 21;
                  return Column(children: [
                    Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: rail ? 0 : 16, vertical: 16),
                        child: rail
                            ? Tooltip(
                                message: b.name,
                                child: const Brand(compact: true))
                            : Row(children: [
                                const Brand(compact: true),
                                const SizedBox(width: 10),
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      Text(b.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600)),
                                      Text(
                                          b.sample
                                              ? c.t('Sample workspace',
                                                  'فضای کاری نمونه')
                                              : c.t('Business workspace',
                                                  'فضای کاری کسب‌وکار'),
                                          style: TextStyle(
                                              color: c.colors.onSurfaceVariant,
                                              fontSize: 12))
                                    ]))
                              ])),
                    const Divider(),
                    Expanded(
                        child: ListView(
                            primary: false,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 12),
                            children: [
                          ...menu,
                          if (short) ...[const Divider(), ...footer]
                        ])),
                    if (!short) ...[
                      const Divider(),
                      Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(children: footer))
                    ]
                  ]);
                }))));
  }
}

class _SideLink extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool selected, rail;
  final VoidCallback press;
  const _SideLink(
      {super.key,
      required this.label,
      required this.icon,
      required this.rail,
      required this.press,
      this.selected = false});
  @override
  State<_SideLink> createState() => _SideLinkState();
}

class _SideLinkState extends State<_SideLink> {
  final hint = GlobalKey<TooltipState>();
  bool keyboardFocus = false;
  @override
  Widget build(BuildContext c) {
    final selected = widget.selected,
        rail = widget.rail,
        label = widget.label,
        icon = widget.icon,
        press = widget.press;
    final color = selected ? c.colors.primary : c.colors.onSurfaceVariant;
    final content = Semantics(
        button: true,
        selected: selected,
        label: label,
        onTap: press,
        excludeSemantics: true,
        child: Material(
            color: selected ? c.colors.primaryContainer : Colors.transparent,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(7),
                side: BorderSide(
                    width: 2,
                    color:
                        keyboardFocus ? c.colors.primary : Colors.transparent)),
            child: InkWell(
                onFocusChange: (focused) {
                  if (!mounted) return;
                  final visible = focused &&
                      FocusManager.instance.highlightMode ==
                          FocusHighlightMode.traditional;
                  if (visible != keyboardFocus)
                    setState(() => keyboardFocus = visible);
                  if (widget.rail) {
                    if (visible) {
                      hint.currentState?.ensureTooltipVisible();
                    } else if (!focused) {
                      Tooltip.dismissAllToolTips();
                    }
                  }
                },
                borderRadius: BorderRadius.circular(7),
                onTap: press,
                child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40),
                    child: Stack(
                        alignment: AlignmentDirectional.centerStart,
                        children: [
                          if (selected)
                            Container(
                                width: 3,
                                height: 16,
                                decoration: BoxDecoration(
                                    color: c.colors.primary,
                                    borderRadius: BorderRadius.circular(2))),
                          Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: rail ? 0 : 12, vertical: 7),
                              child: Row(
                                  mainAxisAlignment: rail
                                      ? MainAxisAlignment.center
                                      : MainAxisAlignment.start,
                                  children: [
                                    Icon(icon, color: color, size: 20),
                                    if (!rail) ...[
                                      const SizedBox(width: 10),
                                      Expanded(
                                          child: Text(label,
                                              style: TextStyle(
                                                  color: selected
                                                      ? color
                                                      : c.colors.onSurface,
                                                  fontWeight: selected
                                                      ? FontWeight.w600
                                                      : FontWeight.w400)))
                                    ]
                                  ]))
                        ])))));
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: rail
            ? Tooltip(
                key: hint,
                message: label,
                excludeFromSemantics: true,
                child: content)
            : content);
  }
}
