import 'package:flutter/material.dart';
import '../app/context.dart';
import 'desktop.dart';

class Brand extends StatelessWidget {
  final bool compact;
  const Brand({super.key, this.compact = false});
  @override
  Widget build(BuildContext c) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: c.colors.primary,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Center(
              child: CustomPaint(
                size: const Size(20, 20),
                painter: _Mark(c.colors.onPrimary),
              ),
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 10),
            Text(
              c.t('Daftar', 'دفتر'),
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w700,
                color: c.colors.onSurface,
              ),
            ),
          ],
        ],
      );
}

class _Mark extends CustomPainter {
  final Color color;
  _Mark(this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color;
    for (var i = 0; i < 3; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(2.0 + i * 6, 10.0 - i * 3, 4, 9.0 + i * 3),
          const Radius.circular(1.3),
        ),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_Mark o) => o.color != color;
}

class Surface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const Surface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  @override
  Widget build(BuildContext c) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: c.colors.surface,
          border: Border.all(color: c.colors.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: child,
      );
}

class StatusTag extends StatelessWidget {
  final String text;
  final IconData? icon;
  final int tone;
  const StatusTag(this.text, {super.key, this.icon, this.tone = 0});
  @override
  Widget build(BuildContext c) {
    final dark = Theme.of(c).brightness == Brightness.dark;
    final ink = [
      c.colors.onSurfaceVariant,
      c.colors.primary,
      dark ? const Color(0xff84dab0) : const Color(0xff126244),
      dark ? const Color(0xfff4bd76) : const Color(0xff854600),
      dark ? const Color(0xffffa3ac) : const Color(0xffaa2838),
    ][tone];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: dark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            if (icon != null)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 4),
                  child: Icon(icon, size: 14, color: ink),
                ),
              ),
            TextSpan(text: text),
          ],
        ),
        style: TextStyle(color: ink, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }
}

class SectionHead extends StatelessWidget {
  final String title;
  final String? note;
  final Widget? action;
  const SectionHead(this.title, {super.key, this.note, this.action});
  @override
  Widget build(BuildContext c) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(c).textTheme.titleLarge),
                if (note != null)
                  Text(
                    note!,
                    style: TextStyle(
                      color: c.colors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
              ],
            ),
          ),
          if (action != null) action!,
        ],
      );
}

/// Shared page geometry. A Windows workbench may give its ledger the remaining
/// viewport for independent scrolling. Short windows/large type use one scroll.
class WorkPage extends StatelessWidget {
  final String title, eyebrow, description;
  final List<Widget> actions, children;
  final Widget Function(bool bounded)? workbench;
  final double? maxWidth;
  const WorkPage(
      {super.key,
      required this.title,
      required this.eyebrow,
      this.description = '',
      this.actions = const [],
      required this.children,
      this.workbench,
      this.maxWidth});
  @override
  Widget build(BuildContext c) => LayoutBuilder(builder: (c, box) {
        final windows = DesktopLayout.windows(c);
        final pad = windows
            ? DesktopLayout.margin(WindowsSection.maybeOf(c)?.windowWidth ??
                (MediaQuery.sizeOf(c).width -
                    MediaQuery.paddingOf(c).horizontal))
            : box.maxWidth < 600
                ? 16.0
                : 28.0;
        final bound = windows &&
            workbench != null &&
            box.maxHeight.isFinite &&
            box.maxHeight >= 580 &&
            box.maxWidth >= 740 &&
            MediaQuery.textScalerOf(c).scale(16) <= 20;
        final header = PageHeading(
            title: title,
            eyebrow: eyebrow,
            description: description,
            actions: actions);
        final parts = <Widget>[header, const SizedBox(height: 22), ...children];
        Widget center(Widget child) => Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxWidth: maxWidth ?? (windows ? 1440 : 1280)),
                child: child));
        if (bound)
          return Padding(
              padding: EdgeInsets.fromLTRB(pad, 22, pad, 16),
              child: center(Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [...parts, Expanded(child: workbench!(true))])));
        return ListView(
            padding: EdgeInsets.fromLTRB(pad, 24, pad, 40),
            children: [
              center(Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...parts,
                    if (workbench != null) workbench!(false)
                  ]))
            ]);
      });
}

class PageHeading extends StatelessWidget {
  final String title, eyebrow, description;
  final List<Widget> actions;
  const PageHeading(
      {super.key,
      required this.title,
      required this.eyebrow,
      this.description = '',
      this.actions = const []});
  @override
  Widget build(BuildContext c) => LayoutBuilder(builder: (c, box) {
        final label =
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(eyebrow,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: c.colors.primary)),
          const SizedBox(height: 4),
          Semantics(
              header: true,
              child: Text(title, style: Theme.of(c).textTheme.headlineMedium)),
          if (description.isNotEmpty)
            Text(description,
                style: TextStyle(color: c.colors.onSurfaceVariant)),
        ]);
        final tools = Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: actions);
        if (actions.isEmpty) return label;
        if (DesktopLayout.windows(c) &&
            actions.length > 1 &&
            MediaQuery.textScalerOf(c).scale(16) >= 24) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                label,
                const SizedBox(height: 12),
                _HeadingActions(actions)
              ]);
        }
        if (box.maxWidth >= 780 && MediaQuery.textScalerOf(c).scale(14) < 20)
          return Row(children: [
            Expanded(child: label),
            const SizedBox(width: 16),
            ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * .53),
                child: tools)
          ]);
        return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [label, const SizedBox(height: 12), tools]);
      });
}

class _HeadingActions extends StatefulWidget {
  final List<Widget> actions;
  const _HeadingActions(this.actions);
  @override
  State<_HeadingActions> createState() => _HeadingActionsState();
}

class _HeadingActionsState extends State<_HeadingActions> {
  bool expanded = false;
  @override
  Widget build(BuildContext c) {
    final primary = widget.actions.whereType<FilledButton>().firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        if (primary != null) primary,
        OutlinedButton.icon(
            onPressed: () => setState(() => expanded = !expanded),
            icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
            label: Text(c.t('Page actions', 'عملیات صفحه')))
      ]),
      if (expanded) ...[
        const SizedBox(height: 8),
        Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.actions.where((a) => a != primary).toList())
      ]
    ]);
  }
}

class Detail extends StatelessWidget {
  final String title;
  final Widget child;
  const Detail(this.title, this.child, {super.key});
  @override
  Widget build(BuildContext c) {
    final section = WindowsSection.maybeOf(c), route = ModalRoute.of(c);
    if (section != null && route != null && !route.isFirst)
      section.describe(route, title);
    if (section != null)
      return Semantics(
          scopesRoute: true,
          namesRoute: true,
          label: title,
          child: Material(
              color: Theme.of(c).scaffoldBackgroundColor, child: child));
    return Scaffold(
        appBar: AppBar(title: Text(title)), body: SafeArea(child: child));
  }
}

class Empty extends StatelessWidget {
  final String title, detail;
  final IconData icon;
  final Widget? action;
  const Empty(
    this.title,
    this.detail, {
    super.key,
    this.icon = Icons.inbox_outlined,
    this.action,
  });
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: c.colors.onSurfaceVariant),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.colors.onSurfaceVariant),
            ),
            if (action != null) action!,
          ],
        ),
      );
}

class Facts extends StatelessWidget {
  final Map<String, String> values;
  const Facts(this.values, {super.key});
  @override
  Widget build(BuildContext c) => Column(
        children: [
          for (final e in values.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      e.key,
                      style: TextStyle(color: c.colors.onSurfaceVariant),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      e.value,
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
}

Widget addAction(String label, VoidCallback fn, {IconData icon = Icons.add}) =>
    FilledButton.icon(
      onPressed: fn,
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
