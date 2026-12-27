import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../core/format.dart';
import '../../domain/business.dart';
import '../../shared/forms.dart';
import '../../shared/layout.dart';
import '../../shared/period.dart';
import '../insights/attention.dart';
import '../insights/chart.dart';
import '../insights/reports.dart';
import 'preferences.dart';
import '../inventory/inventory.dart';
import '../transactions/history.dart';
import 'activity.dart';
import '../transactions/entry.dart';

class Overview extends StatefulWidget {
  const Overview({super.key});
  @override
  State<Overview> createState() => _OverviewState();
}

class _OverviewState extends State<Overview> {
  Period? range;
  bool expanded = false;
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    range ??= monthPeriod(b, c.desk.now);
    final p = range!, f = b.figures(p), old = b.figures(p.previous);
    final role = b.actor.role;
    final inventory = role == Role.inventory;
    final finance = role.financial;
    final alerts =
        notifications(b).where((a) => a['resolved'] == null).take(3).toList();
    final adv = suggestions(c).where((a) => !dismissed(b, a.id)).firstOrNull;
    final docs = [
      for (final k in DocKind.values)
        ...b.visibleDocs(k).where((d) => p.has(d.date) && !d.voided)
    ]..sort((a, b) => b.date.compareTo(a.date));
    final primary = role == Role.accountant
        ? c.t('Record expense', 'ثبت هزینه')
        : inventory
            ? c.t('Receive goods', 'دریافت کالا')
            : c.t('New sale', 'فروش جدید');
    final quick = {
      if (role.allows(Ability.sale)) 'sale': c.t('New sale', 'فروش جدید'),
      if (role.allows(Ability.purchase))
        'purchase': c.t('Supplier invoice', 'فاکتور خرید'),
      if (role.allows(Ability.expense))
        'expense': c.t('Record expense', 'ثبت هزینه'),
      if (b.stock && role.allows(Ability.stock))
        'stock': c.t('Receive goods', 'دریافت کالا')
    };
    void create(String k) {
      if (k == 'stock') {
        openEditor(c, const StockEditor());
      } else {
        startDocument(c, DocKind.values.byName(k));
      }
    }

    Widget metric(String label, String value, String note, {int? delta}) =>
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: TextStyle(
                  color: c.colors.onSurfaceVariant,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  fontSize: 32,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: c.colors.onSurface)),
          const SizedBox(height: 4),
          Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (delta != null)
                  StatusTag(
                      '${delta >= 0 ? '+' : ''}${fixed(delta, 1, fa: c.fa)}%',
                      icon:
                          delta >= 0 ? Icons.trending_up : Icons.trending_down,
                      tone: delta >= 0 ? 2 : 4),
                Text(note,
                    style: TextStyle(
                        color: c.colors.onSurfaceVariant, fontSize: 12))
              ])
        ]);
    final band = Surface(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Icon(
            inventory
                ? Icons.layers_outlined
                : Icons.account_balance_wallet_outlined,
            color: c.colors.primary,
            size: 18),
        const SizedBox(width: 8),
        Expanded(
            child: Text(
                inventory
                    ? c.t('Inventory position', 'وضعیت انبار')
                    : c.t('Financial overview', 'نمای مالی'),
                style: const TextStyle(fontWeight: FontWeight.w600))),
        StatusTag(inventory ? c.t('Current', 'اکنون') : b.currency)
      ]),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (c, box) {
        final pair = [
          inventory
              ? metric(
                  c.t('Low-stock lines', 'اقلام کم‌موجودی'),
                  c.qty(b
                          .stockSignals(c.desk.now)
                          .where((s) => s.type == 'low')
                          .length *
                      1000),
                  c.t('Across monitored locations', 'در انبارهای پایش‌شده'))
              : metric(
                  finance
                      ? c.t('Net sales', 'فروش خالص')
                      : c.t('My net sales', 'فروش خالص من'),
                  c.money(f.sales),
                  old.sales <= 0
                      ? c.t('No prior baseline', 'بدون مبنای مقایسه')
                      : c.t(
                          'vs ${c.date(p.previous.from, short: true)} – ${c.date(p.previous.to, short: true)}',
                          'نسبت به ${c.date(p.previous.from, short: true)} تا ${c.date(p.previous.to, short: true)}'),
                  delta: old.sales <= 0
                      ? null
                      : portion(f.sales - old.sales, 1000, old.sales)),
          inventory
              ? metric(
                  c.t('Expiring lots', 'سری‌های نزدیک انقضا'),
                  c.qty(b
                          .stockSignals(c.desk.now)
                          .where((s) => s.type == 'expiring')
                          .length *
                      1000),
                  c.t('Next 30 days', '۳۰ روز آینده'))
              : finance
                  ? metric(
                      c.t('Net operating profit', 'سود عملیاتی خالص'),
                      f.profit == null
                          ? c.t('Cost incomplete', 'بهای ناقص')
                          : c.money(f.profit),
                      c.t('After cost of sales and expenses',
                          'پس از بهای فروش و هزینه‌ها'))
                  : metric(
                      c.t('My sale count', 'تعداد فروش من'),
                      c.qty(docs.where((d) => d.kind == DocKind.sale).length *
                          1000),
                      c.t('Posted in this period', 'ثبت‌شده در این بازه'))
        ];
        return box.maxWidth < 535 || MediaQuery.textScalerOf(c).scale(14) > 20
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [pair.first, const SizedBox(height: 16), pair.last])
            : Row(children: [
                Expanded(child: pair.first),
                Container(height: 76, width: 1, color: c.colors.outlineVariant),
                const SizedBox(width: 28),
                Expanded(child: pair.last)
              ]);
      }),
      if (finance) ...[
        const SizedBox(height: 16),
        const Divider(),
        Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
                onPressed: () => setState(() => expanded = !expanded),
                icon: Icon(expanded ? Icons.expand_less : Icons.expand_more,
                    size: 18),
                label: Text(c.t('Financial breakdown', 'جزئیات مالی')))),
        if (expanded)
          Column(children: [
            for (final r in [
              (Report.purchases, f.purchases),
              (Report.expenses, f.expenses),
              (Report.products, f.complete ? f.cost : null),
              (
                Report.balances,
                sum(b.docs
                    .where(
                        (d) => d.kind == DocKind.sale && !d.voided && d.due > 0)
                    .map((d) => d.due))
              )
            ])
              ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(r.$1 == Report.balances
                      ? c.t('Receivable · current', 'دریافتنی · فعلی')
                      : r.$1 == Report.products
                          ? c.t('Cost of sales', 'بهای فروش')
                          : reportName(c, r.$1)),
                  trailing: Text(c.money(r.$2)),
                  onTap: () => openPage(c, ReportView(r.$1, initial: p))),
            ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(c.t('Payable · current', 'پرداختنی · فعلی')),
                trailing: Text(c.money(sum(b.docs
                    .where(
                        (d) => !d.voided && d.kind != DocKind.sale && d.due > 0)
                    .map((d) => d.due)))),
                onTap: () =>
                    openPage(c, ReportView(Report.balances, initial: p)))
          ])
      ]
    ]));
    final attention = Surface(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHead(c.t('Needs attention', 'نیازمند بررسی'),
          note: c.t('Current workspace conditions', 'وضعیت فعلی فضای کاری')),
      const SizedBox(height: 10),
      if (alerts.isEmpty)
        Empty(c.t('No active notices', 'اعلان فعالی نیست'),
            c.t('New issues appear here.', 'موارد جدید اینجا دیده می‌شوند.')),
      for (final a in alerts)
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
                a['type'] == 'payment'
                    ? Icons.receipt_outlined
                    : Icons.warning_amber_outlined,
                color: c.colors.onSurfaceVariant,
                size: 20),
            title: Text(alertTitle(c, a),
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle:
                Text(alertEvidence(c, a), style: const TextStyle(fontSize: 12)),
            onTap: () => openAlert(c, a)),
      const Divider(),
      TextButton.icon(
          onPressed: () =>
              openPage(c, Detail(c.t('Inbox', 'پیام‌ها'), const AlertsPage())),
          icon: const Icon(Icons.arrow_forward, size: 16),
          label: Text(c.t('Open inbox', 'مشاهدهٔ اعلان‌ها')))
    ]));
    final activity = RecentActivity(p);
    final rec = adv == null
        ? null
        : Surface(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            StatusTag(c.t('Sample recommendation', 'پیشنهاد نمونه'),
                tone: 1, icon: Icons.lightbulb_outline),
            const SizedBox(height: 12),
            Text(adv.title, style: Theme.of(c).textTheme.titleLarge),
            Text(c.t('As of ${c.date(c.desk.now)}', 'تا ${c.date(c.desk.now)}'),
                style:
                    TextStyle(color: c.colors.onSurfaceVariant, fontSize: 12)),
            const SizedBox(height: 6),
            Text(adv.evidence,
                style: TextStyle(color: c.colors.onSurfaceVariant)),
            Text(adv.benefit),
            TextButton(
                onPressed: () => openPage(c, AdviceDetail(adv)),
                child: Text(c.t('Review evidence →', 'بررسی شواهد ←')))
          ]));
    final measure = overviewMetric(b);
    final trend = inventory || !showOnOverview(b, 'trend')
        ? null
        : TrendChart(series(b, p, measure),
            title: [
              c.t('Sales trend', 'روند فروش'),
              c.t('Purchases trend', 'روند خرید'),
              c.t('Expense trend', 'روند هزینه‌ها')
            ][measure.index],
            unit: '${b.currency} · ${c.t('before tax', 'پیش از مالیات')}',
            report: finance
                ? () => openPage(
                    c,
                    ReportView(
                        [
                          Report.sales,
                          Report.purchases,
                          Report.expenses
                        ][measure.index],
                        initial: p))
                : null,
            drill: (bucket) => openPage(
                c,
                Detail(c.docName(measure),
                    HistoryPage(measure, initial: bucket))));
    final urgent = alerts.any((a) => a['type'] == 'expired');
    final showAttention = urgent || showOnOverview(b, 'attention');
    final mainColumn = <Widget>[
      if (trend != null) trend,
      if (showOnOverview(b, 'activity')) activity
    ];
    final sideColumn = <Widget>[
      if (showAttention) attention,
      if (rec != null && showOnOverview(b, 'advice')) rec
    ];
    Widget stack(List<Widget> widgets) =>
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < widgets.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            widgets[i]
          ]
        ]);
    final zone = b.data['zone'] ?? 'device';
    return WorkPage(
        maxWidth: 1280,
        title: c.t('Business overview', 'نمای کلی کسب‌وکار'),
        eyebrow: c.t('WORKSPACE / OVERVIEW', 'فضای کاری / نمای کلی'),
        description:
            '${b.name} · ${c.date(c.desk.now)} · ${zone == 'device' ? c.t('Device time', 'زمان دستگاه') : zone == 'tehran' ? 'Asia/Tehran' : 'UTC'}',
        actions: [
          IconButton(
              tooltip: c.t('Customize overview', 'شخصی‌سازی نمای کلی'),
              onPressed: () => customizeOverview(c),
              icon: const Icon(Icons.tune, size: 20)),
          PeriodButton(p, (v) => setState(() => range = v)),
          if (quick.isNotEmpty)
            addAction(
                primary,
                () => create(inventory
                    ? 'stock'
                    : role == Role.accountant
                        ? 'expense'
                        : 'sale')),
          if (quick.length > 1)
            IconButton.outlined(
                tooltip: c.t('More actions', 'عملیات بیشتر'),
                onPressed: () async {
                  final k = await choose(
                      c, c.t('Record activity', 'ثبت فعالیت'), quick);
                  if (k != null && c.mounted) create(k);
                },
                icon: const Icon(Icons.more_horiz))
        ],
        children: [
          band,
          const SizedBox(height: 16),
          LayoutBuilder(builder: (c, box) {
            if (box.maxWidth < 1000 ||
                mainColumn.isEmpty ||
                sideColumn.isEmpty ||
                MediaQuery.textScalerOf(c).scale(16) > 24) {
              return stack([
                if (urgent) attention,
                ...mainColumn,
                ...sideColumn.where((w) => !urgent || w != attention)
              ]);
            }
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 2, child: stack(mainColumn)),
              const SizedBox(width: 24),
              Expanded(child: stack(sideColumn))
            ]);
          }),
        ]);
  }
}
