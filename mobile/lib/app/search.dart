import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../domain/business.dart';
import '../shared/layout.dart';
import 'context.dart';
import 'navigation.dart';

class SearchHit {
  final Destination section;
  final String title, detail, terms;
  final String? record;
  SearchHit(this.section, this.title, this.detail,
      {this.record, String extra = ''})
      : terms = normalize('$title $detail $extra');
}

Future<SearchHit?> searchWorkspace(BuildContext c) {
  final compact = Theme.of(c).platform != TargetPlatform.windows &&
      MediaQuery.sizeOf(c).width < 600;
  if (compact)
    return showModalBottomSheet<SearchHit>(
        context: c,
        isScrollControlled: true,
        showDragHandle: true,
        useSafeArea: true,
        builder: (c) => Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
            child: SizedBox(
                height: MediaQuery.sizeOf(c).height * .74,
                child: const _Search())));
  return showDialog<SearchHit>(
      context: c,
      builder: (c) => Dialog(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600, maxHeight: 520),
              child: const _Search())));
}

class _Search extends StatefulWidget {
  const _Search();
  @override
  State<_Search> createState() => _SearchState();
}

class _SearchState extends State<_Search> {
  String query = '';
  int cursor = 0;
  final scroll = ScrollController();
  late final FocusNode input = FocusNode(onKeyEvent: (_, event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent)
      return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key != LogicalKeyboardKey.arrowDown &&
        key != LogicalKeyboardKey.arrowUp) return KeyEventResult.ignored;
    if (hits.isNotEmpty) {
      setState(() => cursor =
          (cursor + (key == LogicalKeyboardKey.arrowDown ? 1 : -1))
              .clamp(0, hits.length - 1)
              .toInt());
      if (scroll.hasClients) {
        final position = scroll.position;
        final targetY = cursor * rowHeight;
        if (targetY < position.pixels ||
            targetY + rowHeight > position.pixels + position.viewportDimension)
          scroll
              .jumpTo(targetY.clamp(0.0, position.maxScrollExtent).toDouble());
      }
    }
    return KeyEventResult.handled;
  });
  List<SearchHit> hits = [];
  double rowHeight = 62;
  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final b = c.book;
    final q = normalize(query);
    final sections =
        Destination.values.where((d) => d != Destination.more && d.allowed(b));
    final entries = <SearchHit>[
      for (final d in sections)
        SearchHit(d, d.label(c), c.t('Workspace section', 'بخش فضای کاری')),
      if (q.isNotEmpty) ...[
        for (final p in b.items.where(
            (p) => p.active && (b.actor.role != Role.sales || p.sellable)))
          SearchHit(
              Destination.catalog, p.name, '${p.sku} · ${c.itemKind(p.kind)}',
              record: p.id, extra: p.barcode),
        for (final k in DocKind.values)
          for (final d in b.visibleDocs(k).reversed)
            SearchHit(
                [
                  Destination.sales,
                  Destination.purchases,
                  Destination.expenses
                ][k.index],
                d.id,
                '${d.kind == DocKind.expense ? d.note : d.party} · ${c.date(d.date, short: true)}',
                record: d.id,
                extra: d.external)
      ]
    ];
    hits = entries.where((h) => h.terms.contains(q)).take(50).toList();
    final selected =
        hits.isEmpty ? 0 : cursor.clamp(0, hits.length - 1).toInt();
    rowHeight = MediaQuery.textScalerOf(c).scale(16) > 20 ? 96 : 64;
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 8, 12),
              child: Row(children: [
                Expanded(
                    child: TextField(
                        autofocus: true,
                        focusNode: input,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.search),
                            labelText: c.t('Search this workspace',
                                'جست‌وجو در فضای کاری'),
                            hintText: c.t('Section, SKU, customer or invoice',
                                'بخش، شناسه، مشتری یا فاکتور')),
                        onChanged: (v) {
                          setState(() {
                            query = v;
                            cursor = 0;
                          });
                          if (scroll.hasClients) scroll.jumpTo(0);
                        },
                        onSubmitted: (_) {
                          if (hits.isNotEmpty) Navigator.pop(c, hits[selected]);
                        })),
                IconButton(
                    tooltip: c.t('Close search', 'بستن جست‌وجو'),
                    onPressed: () => Navigator.pop(c),
                    icon: const Icon(Icons.close, size: 18))
              ])),
          Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 10),
              child: Text(
                  q.isEmpty
                      ? c.t('Go to a section', 'رفتن به یک بخش')
                      : c.t('Matching sections and records',
                          'بخش‌ها و سوابق مرتبط'),
                  style: TextStyle(
                      color: c.colors.onSurfaceVariant, fontSize: 13))),
          const Divider(),
          if (hits.isEmpty)
            Flexible(
                child: SingleChildScrollView(
                    child: Empty(
                        c.t('No matching records', 'نتیجه‌ای پیدا نشد'),
                        c.t('Try a different name, SKU or reference.',
                            'نام، شناسه یا شمارهٔ سند دیگری وارد کنید.'))))
          else
            Flexible(
                child: ListView.builder(
                    controller: scroll,
                    itemExtent: rowHeight,
                    shrinkWrap: true,
                    itemCount: hits.length,
                    itemBuilder: (c, i) {
                      final h = hits[i];
                      return Material(
                          color: i == selected
                              ? c.colors.primaryContainer
                              : Colors.transparent,
                          child: ListTile(
                              selected: i == selected,
                              leading: Icon(h.section.icon),
                              title: Text(h.title,
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text(h.detail,
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                              onTap: () => Navigator.pop(c, h)));
                    })),
        ]);
  }
}
