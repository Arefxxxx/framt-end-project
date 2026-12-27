import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app/context.dart';
import '../core/format.dart';
import '../domain/business.dart';
import 'desktop.dart';
import 'layout.dart';
import 'ledger_row.dart';
import 'ledger_cells.dart';

enum _Column { original, name, date, value }

/// Desktop view of the same rows used on Android. The master has a fixed
/// search/header/footer in a bounded workspace. A summary row replaces the
/// table when its *own* width shrinks (including when an inspector opens).
class WindowsLedger extends StatefulWidget {
  final List<LedgerRow> rows;
  final String label, valueLabel, empty;
  final String? contextLabel, statusLabel, supportLabel, inspectorLabel;
  final bool search, bounded;
  final Object? view;
  final Widget Function(String id)? inspector;
  final LedgerRow? Function(String id)? resolveSelection;
  const WindowsLedger(
      {super.key,
      required this.rows,
      required this.label,
      required this.valueLabel,
      required this.search,
      required this.empty,
      required this.bounded,
      this.contextLabel,
      this.supportLabel,
      this.inspectorLabel,
      this.statusLabel,
      this.view,
      this.inspector,
      this.resolveSelection});
  @override
  State<WindowsLedger> createState() => _WindowsLedgerState();
}

class _WindowsLedgerState extends State<WindowsLedger> {
  static const size = 25;
  final query = TextEditingController(),
      searchNode = FocusNode(debugLabel: 'Ledger search');
  final scroll = ScrollController(), masterKey = GlobalKey();
  final nodes =
      List.generate(size, (i) => FocusNode(debugLabel: 'Ledger row $i'));
  SectionFind? find;
  VoidCallback? visiblePaneClose;
  int page = 0;
  String? selected;
  _Column order = _Column.original;
  bool descending = false;

  @override
  void didUpdateWidget(WindowsLedger old) {
    super.didUpdateWidget(old);
    if (old.view != widget.view) {
      page = 0;
      selected = null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = WindowsSection.maybeOf(context)?.find;
    if (find != next) {
      find?.detach(this);
      find = next;
      find?.attach(this, focusSearch, closePane: () {
        if (!mounted ||
            visiblePaneClose == null ||
            ModalRoute.of(context)?.isCurrent != true ||
            !TickerMode.of(context)) return false;
        visiblePaneClose!();
        return true;
      });
    }
  }

  bool focusSearch() {
    if (!mounted ||
        !widget.search ||
        searchNode.context == null ||
        ModalRoute.of(context)?.isCurrent == false ||
        !TickerMode.of(context)) return false;
    searchNode.requestFocus();
    query.selection =
        TextSelection(baseOffset: 0, extentOffset: query.text.length);
    Scrollable.ensureVisible(searchNode.context!, alignment: .15);
    return true;
  }

  @override
  void dispose() {
    find?.detach(this);
    query.dispose();
    searchNode.dispose();
    scroll.dispose();
    for (final n in nodes) n.dispose();
    super.dispose();
  }

  void first() {
    page = 0;
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void sort(_Column col) {
    setState(() {
      descending = col == order
          ? !descending
          : col == _Column.value || col == _Column.date;
      order = col;
      first();
    });
  }

  void turn(int to, {bool focus = false}) {
    setState(() {
      page = to;
      selected = null;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
    if (focus)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) focusRow(0);
      });
  }

  void focusRow(int index) {
    final node = nodes[index];
    if (node.context != null) {
      node.requestFocus();
      Scrollable.ensureVisible(node.context!, alignment: .5);
    }
  }

  int compareRows(LedgerRow a, LedgerRow b) {
    final int result;
    switch (order) {
      case _Column.name:
        result = normalize(a.title).compareTo(normalize(b.title));
      case _Column.date:
        result = (a.date?.microsecondsSinceEpoch ?? 0)
            .compareTo(b.date?.microsecondsSinceEpoch ?? 0);
      case _Column.value:
        if (a.order != null || b.order != null) {
          if (a.order == null) return 1;
          if (b.order == null) return -1;
          result = a.order!.compareTo(b.order!);
        } else {
          result = a.value.compareTo(b.value);
        }
      case _Column.original:
        return 0;
    }
    if (result == 0) return (a.id ?? a.meta).compareTo(b.id ?? b.meta);
    return descending ? -result : result;
  }

  @override
  Widget build(BuildContext c) => LayoutBuilder(builder: (c, box) {
        final q = normalize(query.text);
        bool matches(LedgerRow r) =>
            q.isEmpty ||
            normalize(
                    '${r.title} ${r.meta} ${r.extra} ${r.status} ${r.supporting} ${r.dateLabel ?? ''}')
                .contains(q);
        final rows = widget.rows.where(matches).toList();
        if (order != _Column.original) rows.sort(compareRows);
        final last = rows.isEmpty ? 0 : (rows.length - 1) ~/ size;
        final current = page.clamp(0, last).toInt();
        final slice = rows.skip(current * size).take(size).toList();
        final matched = selected == null
            ? null
            : rows.where((r) => r.id == selected).firstOrNull;
        // Posting from an "Unpaid"/"To receive" view can remove its only row.
        // Re-resolve through the role-scoped source rather than retaining a
        // stale document. The list updates, the completed action stays visible.
        final retained = matched == null && selected != null
            ? widget.resolveSelection?.call(selected!)
            : null;
        final chosen = matched ??
            (retained != null && matches(retained) ? retained : null);
        final canInspect = widget.inspector != null &&
            widget.bounded &&
            DesktopLayout.split(
                box.maxWidth, MediaQuery.textScalerOf(c).scale(16));
        final inspected = canInspect ? chosen : null;
        String n(int x) => digits('$x', c.fa);
        final dates = widget.rows.any((r) => r.date != null);
        final master = Surface(
            key: masterKey,
            padding: EdgeInsets.zero,
            child: LayoutBuilder(builder: (c, space) {
              final width = space.maxWidth +
                  2; // Surface border consumes one pixel per edge.
              final table =
                  width >= 760 && MediaQuery.textScalerOf(c).scale(14) < 21;
              final showContext =
                  table && widget.rows.any((r) => r.extra.isNotEmpty);
              final showState =
                  table && widget.rows.any((r) => r.status.isNotEmpty);
              final showDate = table && width >= 1024 && dates;
              final columns = LedgerColumns(
                  date: showDate,
                  context: showContext,
                  status: showState,
                  supporting:
                      table && width >= 1024 && widget.supportLabel != null);
              final sortLabel = switch (order) {
                _Column.original => c.t('Default order', 'ترتیب پیش‌فرض'),
                _Column.name => widget.label,
                _Column.value => widget.valueLabel,
                _Column.date => c.t('Date', 'تاریخ')
              };
              Widget sortControl() => PopupMenuButton<_Column>(
                  tooltip: c.t('Sort: $sortLabel', 'مرتب‌سازی: $sortLabel'),
                  onSelected: sort,
                  itemBuilder: (c) => [
                        for (final col in _Column.values
                            .where((v) => v != _Column.date || dates))
                          CheckedPopupMenuItem(
                              value: col,
                              checked: order == col,
                              child: Text(switch (col) {
                                _Column.original =>
                                  c.t('Default order', 'ترتیب پیش‌فرض'),
                                _Column.name => widget.label,
                                _Column.date => c.t('Date', 'تاریخ'),
                                _Column.value => widget.valueLabel
                              }))
                      ],
                  icon: Icon(
                      order == _Column.original
                          ? Icons.sort
                          : descending
                              ? Icons.arrow_downward
                              : Icons.arrow_upward,
                      size: 19));
              final toolbar = Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  child: Row(children: [
                    Expanded(
                        child: TextField(
                            controller: query,
                            focusNode: searchNode,
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                    vertical: 9, horizontal: 12),
                                prefixIcon: const Icon(Icons.search, size: 18),
                                hintText:
                                    c.t('Search records…', 'جست‌وجو در سوابق…'),
                                suffixIcon: query.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: c.t(
                                            'Clear search', 'پاک کردن جست‌وجو'),
                                        onPressed: () {
                                          query.clear();
                                          setState(first);
                                          searchNode.requestFocus();
                                        },
                                        icon:
                                            const Icon(Icons.close, size: 16))),
                            onChanged: (_) => setState(first))),
                    const SizedBox(width: 6),
                    sortControl()
                  ]));
              Widget heading(String text, {_Column? col, bool number = false}) {
                final style = TextStyle(
                    color: c.colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    fontSize: 12);
                if (col == null) return Text(text, style: style);
                return InkWell(
                    onTap: () => sort(col),
                    borderRadius: BorderRadius.circular(4),
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 36),
                        child: Row(
                            mainAxisAlignment: number
                                ? MainAxisAlignment.end
                                : MainAxisAlignment.start,
                            children: [
                              Flexible(child: Text(text, style: style)),
                              if (order == col)
                                Icon(
                                    descending
                                        ? Icons.arrow_downward
                                        : Icons.arrow_upward,
                                    size: 13,
                                    color: c.colors.primary)
                            ])));
              }

              final header = Container(
                  color: c.colors.surfaceContainerLow,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  constraints: const BoxConstraints(minHeight: 40),
                  child: columns.cells(
                      identity: heading(widget.label, col: _Column.name),
                      dateCell:
                          heading(c.t('Date', 'تاریخ'), col: _Column.date),
                      contextCell: heading(
                          widget.contextLabel ?? c.t('Context', 'جزئیات')),
                      statusCell:
                          heading(widget.statusLabel ?? c.t('Status', 'وضعیت')),
                      supportingCell: heading(widget.supportLabel ?? ''),
                      value: heading(widget.valueLabel,
                          col: _Column.value, number: true)));
              Widget row(int index) {
                final r = slice[index];
                final isSelected =
                    r.selected || (r.id != null && r.id == selected);
                void activate() {
                  if (widget.inspector != null && r.id != null)
                    setState(() => selected = r.id);
                  if (!canInspect || r.id == null) r.open();
                }

                return Semantics(
                    selected: isSelected,
                    child: Material(
                        color: isSelected
                            ? c.colors.primaryContainer
                            : Colors.transparent,
                        child: InkWell(
                            key: r.id == null
                                ? null
                                : ValueKey('ledger-row-${r.id}'),
                            focusNode: nodes[index],
                            onTap: activate,
                            child: ConstrainedBox(
                                constraints:
                                    BoxConstraints(minHeight: table ? 48 : 64),
                                child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 7),
                                    child:
                                        columns.record(c, r, table: table))))));
              }

              void step(int delta) {
                final at = nodes.indexWhere((n) => n.hasPrimaryFocus);
                if (at >= 0 && slice.isNotEmpty)
                  focusRow((at + delta).clamp(0, slice.length - 1).toInt());
              }

              final body = CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                        step(1),
                    const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                        step(-1),
                    const SingleActivator(LogicalKeyboardKey.pageDown): () {
                      if (current < last) turn(current + 1, focus: true);
                    },
                    const SingleActivator(LogicalKeyboardKey.pageUp): () {
                      if (current > 0) turn(current - 1, focus: true);
                    }
                  },
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (slice.isEmpty)
                          Empty(
                              q.isEmpty
                                  ? c.t('No records in this view',
                                      'سندی در این نما نیست')
                                  : c.t('No matching records',
                                      'نتیجه‌ای پیدا نشد'),
                              q.isEmpty
                                  ? widget.empty
                                  : c.t('Try another name or reference.',
                                      'نام یا شمارهٔ دیگری وارد کنید.')),
                        for (var i = 0; i < slice.length; i++) ...[
                          if (i > 0) const Divider(),
                          row(i)
                        ]
                      ]));
              final footer = Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 6, 4),
                  child: Row(children: [
                    Expanded(
                        child: Text(
                            rows.isEmpty
                                ? c.t('0 records', '۰ سابقه')
                                : c.t(
                                    '${n(current * size + 1)}–${n(current * size + slice.length)} of ${n(rows.length)}',
                                    '${n(current * size + 1)} تا ${n(current * size + slice.length)} از ${n(rows.length)}'),
                            style: TextStyle(
                                color: c.colors.onSurfaceVariant,
                                fontSize: 12))),
                    IconButton(
                        tooltip: c.t('Previous page', 'صفحهٔ قبل'),
                        onPressed:
                            current == 0 ? null : () => turn(current - 1),
                        icon: const Icon(Icons.chevron_left, size: 18)),
                    IconButton(
                        tooltip: c.t('Next page', 'صفحهٔ بعد'),
                        onPressed:
                            current == last ? null : () => turn(current + 1),
                        icon: const Icon(Icons.chevron_right, size: 18))
                  ]));
              final bounded = widget.bounded && space.hasBoundedHeight;
              final pinned = bounded && space.maxHeight >= 240;
              final contents = Column(
                  mainAxisSize: pinned ? MainAxisSize.max : MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.search) toolbar,
                    if (table) header,
                    const Divider(),
                    if (pinned)
                      Expanded(
                          child: SingleChildScrollView(
                              primary: false, controller: scroll, child: body))
                    else
                      body,
                    const Divider(),
                    footer
                  ]);
              return bounded && !pinned
                  ? SingleChildScrollView(
                      primary: false, controller: scroll, child: contents)
                  : contents;
            }));
        visiblePaneClose = null;
        if (inspected == null) return master;
        final detailWidth = math.max(
            480.0, math.min(620.0, (box.maxWidth - DesktopLayout.gap) * .46));
        void closePane() {
          final index = slice.indexWhere((r) => r.id == selected);
          setState(() => selected = null);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            if (index >= 0) {
              focusRow(index);
            } else {
              focusSearch();
            }
          });
        }

        visiblePaneClose = closePane;
        return CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): closePane
            },
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: master),
              const SizedBox(width: DesktopLayout.gap),
              SizedBox(
                  width: detailWidth,
                  child: Surface(
                      padding: EdgeInsets.zero,
                      child: Column(children: [
                        Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                                16, 3, 6, 3),
                            child: Row(children: [
                              Expanded(
                                  child: Text(
                                      widget.inspectorLabel ??
                                          c.t('Document details', 'جزئیات سند'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600))),
                              IconButton(
                                  tooltip:
                                      c.t('Open full detail', 'نمایش کامل سند'),
                                  onPressed: inspected.open,
                                  icon:
                                      const Icon(Icons.open_in_new, size: 17)),
                              IconButton(
                                  tooltip:
                                      c.t('Close details pane', 'بستن جزئیات'),
                                  onPressed: closePane,
                                  icon: const Icon(Icons.close, size: 18))
                            ])),
                        if (matched == null)
                          Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 4),
                              child: Text(
                                  c.t('This record no longer matches the list filter.',
                                      'این سند دیگر با فیلتر فهرست مطابقت ندارد.'),
                                  style: TextStyle(
                                      color: c.colors.onSurfaceVariant,
                                      fontSize: 12))),
                        const Divider(),
                        Expanded(
                            child: KeyedSubtree(
                                key: ValueKey('inspector-${inspected.id}'),
                                child: widget.inspector!(inspected.id!)))
                      ])))
            ]));
      });
}
