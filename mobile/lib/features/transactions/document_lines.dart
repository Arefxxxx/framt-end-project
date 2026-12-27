import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../domain/business.dart';
import '../../shared/desktop.dart';
import '../../shared/layout.dart';

/// An inspector and its full route read one posted document. Financial cells
/// are not constructed for the receipt-only role, including semantics labels.
class DocumentLines extends StatelessWidget {
  final Doc document;
  const DocumentLines(this.document, {super.key});
  @override
  Widget build(BuildContext c) {
    final d = document,
        b = c.book,
        money = b.actor.role != Role.inventory,
        bill = d.kind == DocKind.purchase;
    final lines = d.lines.where((l) => money || l.physical).toList();
    final muted = TextStyle(color: c.colors.onSurfaceVariant, fontSize: 12);
    String qty(DocLine l, int q) => '${c.qty(q)} ${l.unit}';
    String received(DocLine l) => l.physical ? qty(l, b.received(l.id)) : '—';
    String remaining(DocLine l) =>
        l.physical ? qty(l, b.unreceived(d, l)) : '—';
    String canceled(DocLine l) =>
        l.physical ? qty(l, d.creditQty(l.id, mode: 'cancel')) : '—';
    final delivery = <String, String>{
      if (bill) ...{
        if (d.external.isNotEmpty)
          c.t('Supplier reference', 'شمارهٔ فاکتور تأمین‌کننده'): d.external,
        if (d.site.isNotEmpty) c.t('Warehouse', 'انبار'): d.site,
        c.t('Receipt status', 'وضعیت دریافت'): c.deliveryName(d),
        c.t('Linked receipt lines', 'ردیف‌های تطبیق‌یافته'):
            c.qty(b.rows('links').where((r) => r['doc'] == d.id).length * 1000),
      }
    };
    final finance = <String, String>{
      if (money) ...{
        c.t('Net before tax', 'خالص پیش از مالیات'): c.money(d.net),
        if (d.tax != 0) c.t('Tax', 'مالیات'): c.money(d.tax),
        d.kind == DocKind.expense
            ? c.t('Expense amount', 'مبلغ هزینه')
            : c.t('Original total', 'جمع اولیه'): c.money(d.total),
        if (d.credited != 0) ...{
          c.t('Credits applied', 'اعتبار برگشتی'): c.money(-d.credited),
          c.t('After credits', 'خالص پس از برگشتی'):
              c.money(d.total - d.credited)
        },
        c.t('Net paid', 'پرداخت خالص'): c.money(d.paid),
        d.due < 0
            ? c.t('Credit balance', 'بستانکاری')
            : c.t('Amount due', 'ماندهٔ پرداخت'): c.money(d.due.abs()),
      }
    };
    Widget facts(String label, Map<String, String> data) =>
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Facts(data)
        ]);
    return Surface(child: LayoutBuilder(builder: (c, box) {
      final table = DesktopLayout.windows(c) &&
          box.maxWidth >= 760 &&
          MediaQuery.textScalerOf(c).scale(16) < 22;
      final wide = table && box.maxWidth >= 1024;
      final headings = <String>[
        c.t('Item', 'قلم'),
        bill ? c.t('Billed', 'مقدار فاکتور') : c.t('Quantity', 'مقدار'),
        if (bill) ...[
          c.t('Received', 'دریافت‌شده'),
          c.t('Credited before receipt', 'برگشت پیش از دریافت'),
          c.t('Still to receive', 'باقیماندهٔ دریافت')
        ] else if (money) ...[
          c.t('Unit price', 'قیمت واحد'),
          if (wide) ...[c.t('Discount', 'تخفیف'), c.t('Tax', 'مالیات')]
        ],
        if (money) c.t('Line total', 'جمع ردیف')
      ];
      Widget cells(List<Widget> values) =>
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < values.length; i++)
              Expanded(
                  flex: i == 0 ? 3 : 2,
                  child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: values[i]))
          ]);
      Widget identity(DocLine l) =>
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.name, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (money && (bill || !wide) && (l.discount > 0 || l.tax > 0))
              Text(
                  '${c.t('Discount', 'تخفیف')}: ${c.money(l.discount)} · ${c.t('Tax', 'مالیات')}: ${c.money(l.tax)}',
                  style: muted)
          ]);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionHead(c.t('Document lines', 'ردیف‌های سند')),
        const SizedBox(height: 12),
        if (table)
          Container(
              color: c.colors.surfaceContainerLow,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: cells([
                for (var i = 0; i < headings.length; i++)
                  Text(headings[i],
                      textAlign: i == headings.length - 1
                          ? TextAlign.end
                          : TextAlign.start,
                      style: muted)
              ])),
        for (final l in lines) ...[
          const Divider(),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: table
                  ? cells([
                      identity(l),
                      Text(qty(l, l.qty)),
                      if (bill) ...[
                        Text(received(l)),
                        Text(canceled(l)),
                        Text(remaining(l),
                            textAlign: money ? TextAlign.start : TextAlign.end)
                      ] else if (money) ...[
                        Text(c.money(l.price)),
                        if (wide) ...[
                          Text(c.money(l.discount)),
                          Text(c.money(l.tax))
                        ]
                      ],
                      if (money)
                        Text(c.money(l.total), textAlign: TextAlign.end)
                    ])
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                          Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 3, child: identity(l)),
                                if (money) ...[
                                  const SizedBox(width: 8),
                                  Flexible(
                                      flex: 2,
                                      child: Text(c.money(l.total),
                                          textAlign: TextAlign.end))
                                ]
                              ]),
                          Text(
                              '${qty(l, l.qty)}${money ? ' × ${c.money(l.price)}' : ''}',
                              style: muted),
                          if (bill && l.physical)
                            Facts({
                              c.t('Received', 'دریافت‌شده'): received(l),
                              if (d.creditQty(l.id, mode: 'cancel') > 0)
                                c.t('Credited before receipt',
                                    'برگشت پیش از دریافت'): canceled(l),
                              c.t('Still to receive', 'باقیماندهٔ دریافت'):
                                  remaining(l)
                            })
                        ]))
        ],
        const Divider(),
        const SizedBox(height: 14),
        if (table && money && bill)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: facts(c.t('Payment', 'پرداخت'), finance)),
            const SizedBox(width: 24),
            Expanded(child: facts(c.t('Fulfillment', 'تحویل کالا'), delivery))
          ])
        else ...[
          if (money) facts(c.t('Payment', 'پرداخت'), finance),
          if (bill) ...[
            if (money) const SizedBox(height: 12),
            facts(c.t('Fulfillment', 'تحویل کالا'), delivery)
          ],
        ]
      ]);
    }));
  }
}
