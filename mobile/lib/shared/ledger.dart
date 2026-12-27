import 'package:flutter/material.dart';
import '../app/context.dart';
import '../domain/business.dart';
import '../core/format.dart';
import 'layout.dart';

import 'desktop.dart';
import 'windows_ledger.dart';
import 'ledger_row.dart';
export 'ledger_row.dart';

class LedgerList extends StatefulWidget {
  final List<LedgerRow> rows;
  final String label, valueLabel, empty;
  final bool search, bounded;
  final String? contextLabel, statusLabel, supportLabel, inspectorLabel;
  final Object? view;
  final Widget Function(String id)? inspector;
  final LedgerRow? Function(String id)? resolveSelection;
  const LedgerList({
    super.key,
    required this.rows,
    required this.label,
    required this.valueLabel,
    this.empty = '',
    this.search = true,
    this.bounded = false,
    this.view,
    this.inspector,
    this.resolveSelection,
    this.contextLabel,
    this.supportLabel,
    this.inspectorLabel,
    this.statusLabel,
  });
  @override
  State<LedgerList> createState() => _LedgerListState();
}

class _LedgerListState extends State<LedgerList> {
  String query = '';
  int count = 25, sort = 0;
  bool descending = false;
  final input = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    if (DesktopLayout.windows(c))
      return WindowsLedger(
          rows: widget.rows,
          label: widget.label,
          valueLabel: widget.valueLabel,
          contextLabel: widget.contextLabel,
          supportLabel: widget.supportLabel,
          inspectorLabel: widget.inspectorLabel,
          statusLabel: widget.statusLabel,
          search: widget.search,
          empty: widget.empty,
          bounded: widget.bounded,
          inspector: widget.inspector,
          resolveSelection: widget.resolveSelection,
          view: widget.view);
    final rows = widget.rows
        .where(
          (r) => normalize(
            '${r.title} ${r.meta} ${r.extra} ${r.status}',
          ).contains(normalize(query)),
        )
        .toList();
    if (sort != 0) {
      rows.sort((a, b) {
        final int byValue;
        if (sort == 2 && (a.order != null || b.order != null)) {
          if (a.order == null) return 1;
          if (b.order == null) return -1;
          byValue = a.order!.compareTo(b.order!);
        } else {
          byValue = normalize(sort == 1 ? a.title : a.value)
              .compareTo(normalize(sort == 1 ? b.title : b.value));
        }
        final stable = byValue != 0 ? byValue : a.meta.compareTo(b.meta);
        return descending ? -stable : stable;
      });
    }
    return Surface(
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (c, b) {
          final wide =
              b.maxWidth >= 760 && MediaQuery.textScalerOf(c).scale(14) < 22;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.search)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: input,
                          decoration: InputDecoration(
                            isDense: true,
                            prefixIcon: const Icon(Icons.search, size: 20),
                            hintText: c.t(
                              'Search records…',
                              'جست‌وجو در سوابق…',
                            ),
                            suffixIcon: query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: c.t(
                                      'Clear search',
                                      'پاک کردن جست‌وجو',
                                    ),
                                    onPressed: () {
                                      input.clear();
                                      setState(() => query = '');
                                    },
                                    icon: const Icon(Icons.close, size: 18),
                                  ),
                          ),
                          onChanged: (s) => setState(() {
                            query = s;
                            count = 25;
                          }),
                        ),
                      ),
                      PopupMenuButton<int>(
                        tooltip: c.t('Sort', 'مرتب‌سازی'),
                        icon: Icon(sort == 0
                            ? Icons.sort
                            : descending
                                ? Icons.arrow_downward
                                : Icons.arrow_upward),
                        onSelected: (s) => setState(() {
                          descending = s == sort ? !descending : s == 2;
                          sort = s;
                        }),
                        itemBuilder: (c) => [
                          PopupMenuItem(
                            value: 0,
                            child: Text(c.t('Default order', 'ترتیب پیش‌فرض')),
                          ),
                          PopupMenuItem(
                            value: 1,
                            child: Text(c.t('Sort by name', 'مرتب‌سازی نام')),
                          ),
                          PopupMenuItem(
                            value: 2,
                            child: Text(widget.valueLabel),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              if (wide)
                Container(
                  color: c.colors.onSurface.withValues(alpha: .035),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(flex: 4, child: Text(widget.label)),
                      Expanded(flex: 2, child: Text(c.t('Context', 'جزئیات'))),
                      Expanded(flex: 2, child: Text(c.t('Status', 'وضعیت'))),
                      Expanded(
                        flex: 2,
                        child: Text(
                          widget.valueLabel,
                          textAlign: TextAlign.end,
                        ),
                      ),
                      const SizedBox(width: 22),
                    ],
                  ),
                ),
              if (rows.isEmpty)
                Empty(
                  query.isNotEmpty
                      ? c.t('No matching records', 'نتیجه‌ای پیدا نشد')
                      : c.t('No records yet', 'هنوز سابقه‌ای نیست'),
                  query.isNotEmpty
                      ? c.t(
                          'Try another name or reference.',
                          'نام یا شمارهٔ دیگری وارد کنید.',
                        )
                      : widget.empty,
                ),
              for (final r in rows.take(count)) ...[
                const Divider(),
                Semantics(
                    selected: r.selected,
                    button: true,
                    child: Material(
                        color: r.selected
                            ? c.colors.primaryContainer
                            : Colors.transparent,
                        child: InkWell(
                          onTap: r.open,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 13,
                            ),
                            child: wide
                                ? Row(
                                    children: [
                                      Expanded(flex: 4, child: _Identity(r)),
                                      Expanded(flex: 2, child: Text(r.extra)),
                                      Expanded(
                                        flex: 2,
                                        child: Align(
                                          alignment:
                                              AlignmentDirectional.centerStart,
                                          child: r.status.isEmpty
                                              ? const SizedBox.shrink()
                                              : StatusTag(r.status,
                                                  tone: r.tone),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          r.value,
                                          textAlign: TextAlign.end,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(Icons.chevron_right, size: 16),
                                    ],
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _Identity(r),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 12,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            r.value,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          if (r.status.isNotEmpty)
                                            StatusTag(r.status, tone: r.tone),
                                          if (r.extra.isNotEmpty)
                                            Text(
                                              r.extra,
                                              style: TextStyle(
                                                color:
                                                    c.colors.onSurfaceVariant,
                                                fontSize: 12,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                          ),
                        ))),
              ],
              if (rows.isNotEmpty)
                Padding(
                    padding:
                        const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 10),
                    child: Text(
                        c.t('Showing ${rows.take(count).length} of ${rows.length}',
                            'نمایش ${digits('${rows.take(count).length}', true)} از ${digits('${rows.length}', true)}'),
                        style: TextStyle(
                            color: c.colors.onSurfaceVariant, fontSize: 12))),
              if (rows.length > count)
                TextButton(
                  onPressed: () => setState(() => count += 25),
                  child: Text(c.t('Load 25 more', 'نمایش ۲۵ مورد دیگر')),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Identity extends StatelessWidget {
  final LedgerRow r;
  const _Identity(this.r);
  @override
  Widget build(BuildContext c) => Row(
        children: [
          r.thumbnail ??
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: c.colors.onSurface.withValues(alpha: .045),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(r.icon, size: 18, color: c.colors.onSurfaceVariant),
              ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.title,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(
                  r.meta,
                  style:
                      TextStyle(color: c.colors.onSurfaceVariant, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      );
}
