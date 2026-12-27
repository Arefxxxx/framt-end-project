import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../domain/business.dart';
import '../../shared/forms.dart';
import '../../shared/layout.dart';
import '../inventory/inventory.dart';
import '../transactions/details.dart';
import '../transactions/history.dart';

class _Event {
  final DateTime date;
  final String ref, name, type, value;
  final VoidCallback inspect;
  _Event(this.date, this.ref, this.name, this.type, this.value, this.inspect);
}

/// This ledger shows events, not a cash-flow total. Credits belong to the day
/// of the return; a stock-only viewer never receives financial row values.
class RecentActivity extends StatelessWidget {
  final Period period;
  const RecentActivity(this.period, {super.key});
  @override
  Widget build(BuildContext c) {
    final b = c.book, inventory = b.actor.role == Role.inventory;
    final events = <_Event>[];
    if (!inventory)
      for (final k in DocKind.values) {
        for (final d in b.visibleDocs(k).where((d) => !d.voided)) {
          final party = d.kind == DocKind.expense
              ? d.note
              : d.party.isEmpty
                  ? c.t('Walk-in customer', 'مشتری حضوری')
                  : d.party;
          void inspect() => openPage(c, DocDetails(d.id));
          if (period.has(d.date))
            events.add(_Event(
                d.date, d.id, party, c.docName(k), c.money(d.total), inspect));
          for (final r in d.credits) {
            final date = DateTime.parse(r['date']);
            if (period.has(date))
              events.add(_Event(
                  date,
                  r['id'],
                  party,
                  k == DocKind.sale
                      ? c.t('Sales return', 'مرجوعی فروش')
                      : c.t('Supplier credit', 'برگشت خرید'),
                  c.money(-((r['net'] as int) + (r['tax'] as int))),
                  inspect));
          }
        }
      }
    if (b.stock && b.actor.role != Role.sales)
      for (final m in b.moves.where((m) => period.has(m.date))) {
        // Avoid listing the same sale twice in a financial overview. A stock
        // viewer instead sees the physical lines, with their actual locations.
        if (!inventory &&
            [StockFlow.sale, StockFlow.returned, StockFlow.consumption]
                .contains(m.flow)) continue;
        final item = b.item(m.item);
        events.add(_Event(
            m.date,
            m.ref,
            '${item.name} · ${m.site}',
            c.flowName(m.flow),
            '${m.qty > 0 ? '+' : ''}${c.qty(m.qty)} ${item.unit}',
            () => openPage(c, MovementDetail(m.ref))));
      }
    events.sort((a, b) {
      final date = b.date.compareTo(a.date);
      return date != 0 ? date : b.ref.compareTo(a.ref);
    });
    final choices = <String, String>{
      if (!inventory)
        'sale': b.actor.role == Role.sales
            ? c.t('My sales', 'فروش‌های من')
            : c.t('Sales', 'فروش‌ها'),
      if (b.actor.role.financial) 'purchase': c.t('Purchases', 'خریدها'),
      if (b.actor.role.financial) 'expense': c.t('Expenses', 'هزینه‌ها'),
      if (b.stock && b.actor.role != Role.sales)
        'stock': c.t('Stock movements', 'گردش کالا')
    };
    Future<void> history() async {
      final k = choices.length == 1
          ? choices.keys.first
          : await choose(
              c, c.t('Choose a history', 'انتخاب دفتر سوابق'), choices);
      if (k == null || !c.mounted) return;
      if (k == 'stock') {
        await openPage(c, MovementHistory(initial: period));
      } else {
        await openPage(
            c,
            Detail(choices[k]!,
                HistoryPage(DocKind.values.byName(k), initial: period)));
      }
    }

    return Surface(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead(c.t('Recent activity', 'فعالیت‌های اخیر'),
          note:
              c.t('Posted in the selected period', 'ثبت‌شده در بازهٔ انتخابی')),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (c, box) {
        final table = Theme.of(c).platform == TargetPlatform.windows &&
            box.maxWidth >= 550 &&
            MediaQuery.textScalerOf(c).scale(16) < 22;
        final max = Theme.of(c).platform == TargetPlatform.windows ? 5 : 3;
        Widget cells(Widget ref, Widget party, Widget type, Widget value) =>
            Row(children: [
              Expanded(flex: 2, child: ref),
              Expanded(flex: 3, child: party),
              Expanded(flex: 2, child: type),
              Expanded(flex: 2, child: value)
            ]);
        final muted = TextStyle(color: c.colors.onSurfaceVariant, fontSize: 12);
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (events.isEmpty)
                Empty(
                    c.t('No posted activity in this period',
                        'در این بازه فعالیت ثبت‌شده‌ای نیست'),
                    c.t('Choose another range or record an operation.',
                        'بازه را تغییر دهید یا فعالیتی ثبت کنید.')),
              if (table && events.isNotEmpty)
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: cells(
                        Text(c.t('Reference', 'شناسه'), style: muted),
                        Text(c.t('Party / location', 'طرف حساب / مکان'),
                            style: muted),
                        Text(c.t('Event', 'رویداد'), style: muted),
                        Text(
                            inventory
                                ? c.t('Quantity', 'مقدار')
                                : c.t('Amount / qty', 'مبلغ / مقدار'),
                            textAlign: TextAlign.end,
                            style: muted))),
              for (final e in events.take(max)) ...[
                const Divider(),
                InkWell(
                    onTap: e.inspect,
                    child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: table
                            ? cells(
                                Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(e.ref,
                                          textDirection: TextDirection.ltr),
                                      Text(c.date(e.date, short: true),
                                          style: muted)
                                    ]),
                                Text(e.name),
                                Text(e.type),
                                Text(e.value,
                                    textAlign: TextAlign.end,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)))
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                    Row(children: [
                                      Expanded(
                                          child: Text(e.name,
                                              style: const TextStyle(
                                                  fontWeight:
                                                      FontWeight.w600))),
                                      const SizedBox(width: 8),
                                      Flexible(
                                          child: Text(e.value,
                                              textAlign: TextAlign.end))
                                    ]),
                                    Text(
                                        '${e.type} · ${e.ref} · ${c.date(e.date, short: true)}',
                                        style: muted)
                                  ])))
              ],
            ]);
      }),
      if (choices.isNotEmpty)
        Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
                onPressed: history,
                child: Text(c.t('See history', 'مشاهدهٔ سوابق'))))
    ]));
  }
}
