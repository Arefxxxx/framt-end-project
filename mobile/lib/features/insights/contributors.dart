import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../domain/business.dart';
import '../../shared/layout.dart';
import '../../shared/ledger.dart';
import '../transactions/details.dart';

/// Uses the very same dated line/credit projection as the metric above it.
/// A return this month against last month's invoice appears as a negative row,
/// not as the entire original invoice total.
class ContributingLines extends StatelessWidget {
  final Period period;
  final DocKind kind;
  final String? item, category;
  const ContributingLines(this.period, this.kind,
      {super.key, this.item, this.category});
  @override
  Widget build(BuildContext c) {
    final events = c.book
        .events(period, kind: kind, itemId: item)
        .where((e) => category == null || e.doc.category == category)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return LedgerList(
        contextLabel: kind == DocKind.expense
            ? c.t('Category', 'دسته')
            : c.t('Counterparty', 'طرف حساب'),
        statusLabel: c.t('Event', 'رویداد'),
        label: c.t('Source line / document', 'ردیف منبع / سند'),
        valueLabel: c.t('Period amount', 'مبلغ در بازه'),
        empty: c.t('No contributing events in this period.',
            'رویداد مؤثری در این بازه نیست.'),
        rows: [
          for (final e in events)
            LedgerRow(
                reference: e.ref,
                date: e.date,
                dateLabel: c.date(e.date, short: true),
                title: e.line.name,
                meta: '${e.ref} · ${c.date(e.date, short: true)}',
                extra: e.doc.party.isEmpty ? e.doc.category : e.doc.party,
                status: e.credit ? c.t('Credit', 'برگشت') : c.docName(kind),
                value: c.money(e.net),
                order: e.net,
                tone: e.credit ? 3 : 0,
                open: () => openPage(c, DocDetails(e.doc.id)))
        ]);
  }
}

class ProductContribution extends StatelessWidget {
  final String item;
  final Period period;
  const ProductContribution(this.item, this.period, {super.key});
  @override
  Widget build(BuildContext c) {
    final b = c.book, p = b.item(item), f = b.figures(period, itemId: item);
    return Detail(
        c.t('Product contribution', 'سهم سود محصول'),
        WorkPage(
            eyebrow: '${c.date(period.from)} – ${c.date(period.to)}',
            title: p.name,
            description: p.sku,
            children: [
              Surface(
                  child: Facts({
                c.t('Net sales', 'فروش خالص'): c.money(f.sales),
                c.t('Posted cost of sales', 'بهای فروش ثبت‌شده'):
                    c.money(f.complete ? f.cost : null),
                c.t('Gross contribution', 'سهم سود ناخالص'): c.money(f.profit)
              })),
              const SizedBox(height: 18),
              if (!f.complete)
                Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(c.t(
                        'Contribution is unavailable: at least one line below has no reliable posted cost.',
                        'سود قابل محاسبه نیست؛ دست‌کم یک ردیف بهای ثبت‌شدهٔ قابل اتکا ندارد.'))),
              ContributingLines(period, DocKind.sale, item: item),
            ]));
  }
}
