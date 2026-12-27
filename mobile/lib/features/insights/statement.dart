import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../domain/business.dart';
import '../../shared/layout.dart';

class OperatingStatement extends StatelessWidget {
  final Period period;
  final Figures current, prior;
  final String basis;
  final bool compare;
  final VoidCallback sales, purchases, expenses, costs;
  const OperatingStatement(
      {super.key,
      required this.period,
      required this.sales,
      required this.purchases,
      required this.expenses,
      required this.costs,
      required this.current,
      required this.prior,
      required this.basis,
      required this.compare});
  @override
  Widget build(BuildContext c) {
    int? cost(Figures f) => f.complete ? -f.cost : null;
    int? gross(Figures f) => f.complete ? f.sales - f.cost : null;
    final lines = <(String, int?, int?, VoidCallback?)>[
      (c.t('Net sales', 'فروش خالص'), current.sales, prior.sales, sales),
      (
        c.t('Less cost of sales', 'کسر بهای فروش'),
        cost(current),
        cost(prior),
        costs
      ),
      (c.t('Gross profit', 'سود ناخالص'), gross(current), gross(prior), null),
      (
        c.t('Less operating expenses', 'کسر هزینه‌های عملیاتی'),
        -current.expenses,
        -prior.expenses,
        expenses
      ),
      (
        c.t('Net operating profit', 'سود عملیاتی خالص'),
        current.profit,
        prior.profit,
        null
      ),
    ];
    final unavailable = c.t('Cost incomplete', 'بهای ناقص');
    String amount(int? n) => n == null ? unavailable : c.money(n);
    return Surface(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead(c.t('Operating statement', 'صورت عملکرد'), note: basis),
      if (compare)
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
                c.t('Compared with ${c.date(period.previous.from)} – ${c.date(period.previous.to)}',
                    'مقایسه با ${c.date(period.previous.from)} تا ${c.date(period.previous.to)}'),
                style:
                    TextStyle(color: c.colors.onSurfaceVariant, fontSize: 12))),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (c, box) {
        final table = Theme.of(c).platform == TargetPlatform.windows &&
            box.maxWidth >= 760 &&
            MediaQuery.textScalerOf(c).scale(16) < 22;
        final muted = TextStyle(fontSize: 12, color: c.colors.onSurfaceVariant);
        Widget cells(Widget label, Widget now, Widget before, Widget delta) =>
            Row(children: [
              Expanded(flex: 3, child: label),
              Expanded(flex: 2, child: now),
              if (compare) Expanded(flex: 2, child: before),
              if (compare) Expanded(flex: 2, child: delta),
              const SizedBox(width: 20)
            ]);
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (table)
                Container(
                    color: c.colors.surfaceContainerLow,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                    child: cells(
                        Text(c.t('Measure', 'معیار'), style: muted),
                        Text(c.t('This period', 'بازهٔ فعلی'),
                            textAlign: TextAlign.end, style: muted),
                        Text(c.t('Prior period', 'بازهٔ قبل'),
                            textAlign: TextAlign.end, style: muted),
                        Text(c.t('Difference', 'اختلاف'),
                            textAlign: TextAlign.end, style: muted))),
              for (final r in lines) ...[
                const Divider(),
                Builder(builder: (c) {
                  final diff =
                      r.$2 == null || r.$3 == null ? null : r.$2! - r.$3!;
                  final style = TextStyle(
                      fontWeight:
                          r.$4 == null ? FontWeight.w700 : FontWeight.w500);
                  final line = table
                      ? cells(
                          Text(r.$1, style: style),
                          Text(amount(r.$2),
                              textAlign: TextAlign.end, style: style),
                          Text(amount(r.$3), textAlign: TextAlign.end),
                          Text(diff == null ? '—' : c.money(diff),
                              textAlign: TextAlign.end))
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                              Facts({r.$1: amount(r.$2)}),
                              if (compare)
                                Text('${c.t('Prior', 'قبل')}: ${amount(r.$3)}',
                                    style: muted)
                            ]);
                  return Material(
                      color: r.$4 == null
                          ? c.colors.surfaceContainerLow
                          : Colors.transparent,
                      child: InkWell(
                          onTap: r.$4,
                          child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 12),
                              child: line)));
                })
              ],
            ]);
      }),
      const Divider(),
      const SizedBox(height: 8),
      Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
              onPressed: purchases,
              icon: const Icon(Icons.open_in_new, size: 16),
              label: Text(c.t('Inspect purchases · not deducted again',
                  'بررسی خریدها · دوباره از سود کسر نمی‌شوند'))))
    ]));
  }
}
