import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../domain/business.dart';
import '../../core/format.dart';
import '../../shared/forms.dart';
import '../../shared/layout.dart';
import '../../shared/ledger.dart';
import '../../shared/period.dart';
import '../inventory/inventory.dart';
import '../transactions/details.dart';
import 'contributors.dart';
import 'chart.dart';
import 'statement.dart';

enum Report {
  profit,
  sales,
  purchases,
  expenses,
  products,
  inventory,
  trends,
  balances
}

String reportName(BuildContext c, Report r) => c.t(
    [
      'Profit & loss',
      'Net sales',
      'Net purchases',
      'Operating expenses',
      'Product profitability',
      'Inventory by location',
      'Period comparisons',
      'Outstanding balances'
    ][r.index],
    [
      'سود و زیان',
      'فروش خالص',
      'خرید خالص',
      'هزینه‌های عملیاتی',
      'سودآوری محصول',
      'موجودی به تفکیک انبار',
      'مقایسهٔ بازه‌ها',
      'مانده حساب‌ها'
    ][r.index]);

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});
  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  Period? period;
  @override
  Widget build(BuildContext c) {
    period ??= monthPeriod(c.book, c.desk.now);
    Widget group(bool performance) => Surface(
        padding: EdgeInsets.zero,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
              padding: const EdgeInsets.all(18),
              child: SectionHead(
                  performance
                      ? c.t('Performance', 'عملکرد')
                      : c.t('Activity & positions', 'فعالیت و مانده'),
                  note: performance
                      ? c.t('What contributed to the result?',
                          'چه عواملی بر نتیجه اثر داشتند؟')
                      : c.t('Which records explain these figures?',
                          'این ارقام از کدام اسناد به دست آمده‌اند؟'))),
          for (final r in Report.values.where((r) =>
              [Report.profit, Report.products, Report.trends].contains(r) ==
                  performance &&
              (r != Report.inventory || c.book.stock))) ...[
            const Divider(),
            ListTile(
                leading:
                    Icon(_reportIcon(r), size: 20, color: c.colors.primary),
                title: Text(reportName(c, r)),
                subtitle: Text(_reportNote(c, r)),
                trailing: const Icon(Icons.chevron_right, size: 18),
                onTap: () => openPage(c, ReportView(r, initial: period)))
          ]
        ]));
    return WorkPage(
        title: c.t('Reports', 'گزارش‌ها'),
        eyebrow: c.t('INSIGHTS / ANALYSIS', 'بینش / تحلیل'),
        description: c.t('Follow the figures back to the records behind them.',
            'از ارقام گزارش به اسناد ثبت‌شده برسید.'),
        actions: [
          PeriodButton(period!, (p) => setState(() => period = p))
        ],
        children: [
          LayoutBuilder(
              builder: (c, box) =>
                  Theme.of(c).platform == TargetPlatform.windows &&
                          box.maxWidth >= 1000 &&
                          MediaQuery.textScalerOf(c).scale(16) <= 22
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                              Expanded(child: group(false)),
                              const SizedBox(width: 24),
                              Expanded(child: group(true))
                            ])
                      : Column(children: [
                          group(false),
                          const SizedBox(height: 16),
                          group(true)
                        ]))
        ]);
  }

  IconData _reportIcon(Report r) => [
        Icons.account_balance_outlined,
        Icons.trending_up,
        Icons.shopping_bag_outlined,
        Icons.receipt_long_outlined,
        Icons.insights_outlined,
        Icons.warehouse_outlined,
        Icons.timeline,
        Icons.account_balance_wallet_outlined
      ][r.index];
  String _reportNote(BuildContext c, Report r) => c.t(
      [
        'Revenue less attributable cost and operating expenses',
        'Sales net of discounts and credits, before tax',
        'Bills less supplier credits; not a cash-flow measure',
        'Posted costs, whether settled or outstanding',
        'Contribution before overhead, by item',
        'Current sellable quantities and stock movements',
        'Like-length current and preceding date ranges',
        'Open customer, supplier and operating balances'
      ][r.index],
      [
        'درآمد پس از بهای فروش و هزینه‌های عملیاتی',
        'فروش پس از تخفیف و برگشتی، قبل از مالیات',
        'فاکتورها منهای برگشتی، مستقل از پرداخت',
        'هزینه‌های ثبت‌شده، چه پرداخت‌شده چه پرداخت‌نشده',
        'سهم هر قلم پیش از هزینه‌های سربار',
        'موجودی قابل فروش و گردش‌های انبار',
        'بازه‌های هم‌طول فعلی و قبل',
        'ماندهٔ مشتریان، تأمین‌کنندگان و هزینه‌ها'
      ][r.index]);
}

class ReportView extends StatefulWidget {
  final Report report;
  final Period? initial;
  final String initialCategory;
  const ReportView(this.report,
      {super.key, this.initial, this.initialCategory = ''});
  @override
  State<ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<ReportView> {
  Period? period;
  DocKind metric = DocKind.sale;
  bool compare = true;
  late String category = widget.initialCategory;
  @override
  Widget build(BuildContext c) {
    final b = c.book, r = widget.report;
    period ??= widget.initial ?? monthPeriod(b, c.desk.now);
    final p = period!, f = b.figures(p), prior = b.figures(p.previous);
    final basis = c.t(
        'Local operating view · before tax. Costs are demo snapshots; unknown or mixed costs are not treated as zero.',
        'گزارش عملیاتی محلی پیش از مالیات. بهای نمونه بر اساس سند است؛ بهای نامعلوم یا ترکیبی صفر نیست.');
    Widget balances(DocKind k) => LedgerList(
            rows: [
              for (final d
                  in b.visibleDocs(k).where((d) => !d.voided && d.due != 0))
                LedgerRow(
                    title: d.kind == DocKind.expense ? d.note : d.party,
                    meta: d.id,
                    extra: c.date(d.date, short: true),
                    status: c.paymentStatus(d),
                    value: c.money(d.due),
                    order: d.due,
                    open: () => openPage(c, DocDetails(d.id)))
            ],
            label: c.t('Open document', 'سند باز'),
            valueLabel: c.t('Current balance', 'ماندهٔ فعلی'),
            empty: c.t('No outstanding balance.', 'مانده‌ای باز نیست.'));
    final children = <Widget>[];
    if (r == Report.profit) {
      void inspect(Report r) => openPage(c, ReportView(r, initial: p));
      children.add(OperatingStatement(
          sales: () => inspect(Report.sales),
          purchases: () => inspect(Report.purchases),
          costs: () => inspect(Report.products),
          expenses: () => inspect(Report.expenses),
          period: p,
          current: f,
          prior: prior,
          basis: basis,
          compare: compare));
    } else if (r == Report.products) {
      children.add(LedgerList(
          contextLabel: c.t('Net sales', 'فروش خالص'),
          statusLabel: c.t('Margin / coverage', 'حاشیهٔ سود / پوشش'),
          supportLabel: c.t('Cost of sales', 'بهای فروش'),
          label: c.t('Product / service', 'کالا / خدمت'),
          valueLabel: c.t('Gross contribution', 'سهم سود ناخالص'),
          rows: [
            for (final item in b.items.where((i) => b
                .visibleDocs(DocKind.sale)
                .any((d) => d.lines.any((l) =>
                    l.item == i.id &&
                    (p.has(d.date) ||
                        d.credits.any((x) =>
                            x['line'] == l.id &&
                            p.has(DateTime.parse(x['date'])))))))) ...[
              BuilderRow.product(c, item, b.figures(p, itemId: item.id),
                  () => openPage(c, ProductContribution(item.id, p)))
            ]
          ]));
    } else if (r == Report.inventory) {
      children.add(Surface(
          child: Column(children: [
        for (final site in b.sites)
          ListTile(
              title: Text(site),
              subtitle: Text(c.t('Current position · open stock by lot',
                  'وضعیت فعلی · موجودی به تفکیک سری')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  openPage(c, Detail(site, InventoryPage(initialSite: site))))
      ])));
      children.add(SectionHead(c.t('Movement evidence', 'مدارک گردش')));
      children.add(const MovementList());
    } else if (r == Report.balances) {
      for (final k in DocKind.values) {
        final total =
            sum(b.visibleDocs(k).where((d) => !d.voided).map((d) => d.due));
        children.add(SectionHead(c.docName(k), note: c.money(total)));
        children.add(balances(k));
      }
    } else {
      final k = r == Report.trends
          ? metric
          : r == Report.sales
              ? DocKind.sale
              : r == Report.purchases
                  ? DocKind.purchase
                  : DocKind.expense;
      if (r == Report.trends)
        children.add(Pick(
            c.t('Measure', 'معیار'),
            k,
            {for (final k in DocKind.values) k: c.docName(k)},
            (v) => setState(() => metric = v)));
      children.add(Surface(
          child: Facts({
        c.t('Current period', 'بازهٔ فعلی'):
            c.money([f.sales, f.purchases, f.expenses][k.index]),
        c.t('Previous period', 'بازهٔ قبل'):
            c.money([prior.sales, prior.purchases, prior.expenses][k.index]),
        c.t('Comparison dates', 'تاریخ‌های مقایسه'):
            '${c.date(p.previous.from)} – ${c.date(p.previous.to)}'
      })));
      children.add(Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilterChip(
              label: Text(c.t('Compare prior period', 'مقایسه با بازهٔ قبل')),
              selected: compare,
              onSelected: (v) => setState(() => compare = v))));
      children.add(TrendChart(series(b, p, k),
          title: reportName(c, r), unit: b.currency, compare: compare));
      children.add(SectionHead(c.t('Source documents', 'اسناد منبع')));
      if (k == DocKind.expense) {
        children.add(Pick(
            c.t('Filter source lines by category',
                'فیلتر ردیف‌های منبع بر اساس گروه'),
            category,
            {
              '': c.t('All expense categories', 'همهٔ گروه‌های هزینه'),
              for (final v in b.strings('expenseCategories')) v: v
            },
            (v) => setState(() => category = v)));
        if (category.isNotEmpty)
          children.add(Facts({
            category: c.money(sum(b
                .events(p, kind: k)
                .where((e) => e.doc.category == category)
                .map((e) => e.net)))
          }));
      }
      children.add(ContributingLines(p, k,
          category:
              k == DocKind.expense && category.isNotEmpty ? category : null));
    }
    return Detail(
        c.t('Report', 'گزارش'),
        WorkPage(
            title: reportName(c, r),
            eyebrow: c.t('INSIGHTS / REPORT', 'بینش / گزارش'),
            description: r == Report.balances || r == Report.inventory
                ? c.t('Current local position', 'وضعیت فعلی محلی')
                : basis,
            actions: [
              if (r == Report.profit)
                FilterChip(
                    label: Text(
                        c.t('Compare prior period', 'مقایسه با بازهٔ قبل')),
                    selected: compare,
                    onSelected: (v) => setState(() => compare = v)),
              if (r != Report.inventory && r != Report.balances)
                PeriodButton(p, (v) => setState(() => period = v))
            ],
            children: [
              for (final w in children) ...[w, const SizedBox(height: 14)]
            ]));
  }
}

abstract final class BuilderRow {
  static LedgerRow product(
          BuildContext c, Item i, Figures f, VoidCallback open) =>
      LedgerRow(
          title: i.name,
          meta: i.sku,
          extra: c.money(f.sales),
          supporting: c.money(f.complete ? f.cost : null),
          status: f.profit == null
              ? c.t('Cost incomplete', 'بهای ناقص')
              : f.sales <= 0
                  ? '—'
                  : '${fixed(portion(f.profit!, 1000, f.sales), 1, fa: c.fa)}%',
          value: c.money(f.profit),
          order: f.profit,
          open: open);
}
