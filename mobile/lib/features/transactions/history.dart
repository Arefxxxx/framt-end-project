import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../domain/business.dart';
import '../../core/format.dart';
import '../../shared/forms.dart';
import '../../shared/layout.dart';
import '../../shared/ledger.dart';
import '../../shared/period.dart';
import '../../shared/desktop.dart';
import '../catalog/catalog.dart';
import '../insights/reports.dart';
import 'details.dart';
import 'entry.dart';

class HistoryPage extends StatefulWidget {
  final DocKind kind;
  final Period? initial;
  const HistoryPage(this.kind, {super.key, this.initial});
  @override
  State<HistoryPage> createState() => _HistoryState();
}

class _HistoryState extends State<HistoryPage> {
  Period? range;
  String filter = 'all', category = '', method = '';
  var ledger = GlobalKey();
  @override
  Widget build(BuildContext c) {
    final b = c.book, k = widget.kind;
    range ??= widget.initial ?? monthPeriod(b, c.desk.now);
    final period = range!,
        money = b.actor.role != Role.inventory,
        can = b.actor.role.allows(docAbility(k));
    final title = [
      b.actor.role == Role.sales
          ? c.t('My sales', 'فروش‌های من')
          : c.t('Sales', 'فروش‌ها'),
      c.t('Purchases', 'خریدها'),
      c.t('Expenses', 'هزینه‌ها')
    ][k.index];
    final all = b.visibleDocs(k);
    final inPeriod = all.where((d) =>
        period.has(d.date) ||
        d.credits.any((r) => period.has(DateTime.parse(r['date']))));
    bool waiting(Doc d) =>
        d.kind == DocKind.purchase &&
        d.lines.any((l) => b.unreceived(d, l) > 0);
    final docs = inPeriod
        .where((d) =>
            (category.isEmpty || d.category == category) &&
            (method.isEmpty || _paidMethods(d).contains(method)))
        .where((d) => switch (filter) {
              'open' => !d.voided && d.due > 0,
              'receipt' => waiting(d),
              'credits' => d.credits.isNotEmpty,
              'active' => !d.voided,
              'void' => d.voided,
              _ => true
            })
        .toList()
      ..sort((a, b) {
        final date = b.date.compareTo(a.date);
        return date != 0 ? date : b.id.compareTo(a.id);
      });
    final draft = (b.data['drafts'] as Json)[draftKey(b, k)] as Json?;
    final f = b.figures(period);
    final summary = <String, String>{
      if (money)
        c.t('Net in selected period', 'خالص بازه'):
            c.money([f.sales, f.purchases, f.expenses][k.index]),
      c.t('Posted documents', 'اسناد ثبت‌شده'): digits(
          '${all.where((d) => !d.voided && period.has(d.date)).length}', c.fa),
      if (k == DocKind.purchase)
        c.t('Bills awaiting goods · all dates',
                'فاکتورهای در انتظار دریافت · همهٔ تاریخ‌ها'):
            digits('${all.where(waiting).length}', c.fa),
      if (money)
        c.t('Outstanding · all dates', 'مانده · همهٔ تاریخ‌ها'): c.money(
            sum(all.where((d) => !d.voided && d.due > 0).map((d) => d.due))),
    };
    final tabs = {
      'all': c.t('All records', 'همهٔ اسناد'),
      if (money) 'open': c.t('Unpaid balance', 'دارای مانده'),
      if (k == DocKind.purchase)
        'receipt': c.t('To receive', 'در انتظار دریافت'),
      if (k != DocKind.expense) 'credits': c.t('With returns', 'دارای مرجوعی'),
      if (k == DocKind.expense) 'active': c.t('Active', 'فعال'),
      if (k == DocKind.expense) 'void': c.t('Voided', 'باطل‌شده'),
      if (can) 'drafts': c.t('Drafts', 'پیش‌نویس‌ها')
    };
    final desktop = DesktopLayout.windows(c);
    final inDrafts = filter == 'drafts' && can;
    void reset() {
      setState(() {
        category = '';
        method = '';
        filter = 'all';
        range = widget.initial ?? monthPeriod(b, c.desk.now);
        ledger = GlobalKey();
      });
    }

    final options = <String, String>{
      if (k == DocKind.expense) ...{
        'category': c.t('Filter category', 'فیلتر دسته'),
        'method': c.t('Filter payment method', 'فیلتر روش پرداخت'),
        'report': c.t('Expense report', 'گزارش هزینه'),
        if (can) 'manage': c.t('Manage categories', 'مدیریت دسته‌ها')
      } else
        'contacts': k == DocKind.purchase
            ? c.t('Suppliers', 'تأمین‌کنندگان')
            : c.t('Customers', 'مشتریان'),
      'reset': c.t('Reset this list', 'بازنشانی این دفتر')
    };
    Future<void> option(String v) async {
      switch (v) {
        case 'reset':
          reset();
        case 'contacts':
          await openPage(c, Contacts(k == DocKind.purchase));
        case 'manage':
          await openPage(c, const CategoriesPage(expense: true));
        case 'report':
          await openPage(
              c,
              ReportView(Report.expenses,
                  initial: period, initialCategory: category));
        case 'category':
          final result = await choose(c, options[v]!, {
            '': c.t('All categories', 'همهٔ دسته‌ها'),
            for (final e in {
              ...b.strings('expenseCategories'),
              ...all.map((d) => d.category)
            })
              e: e
          });
          if (mounted && result != null) setState(() => category = result);
        case 'method':
          final result = await choose(c, options[v]!,
              {'': c.t('All methods', 'همهٔ روش‌ها'), ...methods(c)});
          if (mounted && result != null) setState(() => method = result);
      }
    }

    Widget draftList(bool bounded) => LedgerList(
            key: ledger,
            bounded: bounded,
            view: 'drafts',
            label:
                c.t('Local draft · all dates', 'پیش‌نویس محلی · همهٔ تاریخ‌ها'),
            valueLabel: c.t('Action', 'عملیات'),
            empty: c.t('No saved draft. Drafts never affect posted totals.',
                'پیش‌نویسی ذخیره نشده است. پیش‌نویس در جمع اسناد اثر ندارد.'),
            rows: [
              if (draft != null)
                LedgerRow(
                    title: (draft['party'] ?? draft['note'] ?? '')
                            .toString()
                            .isNotEmpty
                        ? (draft['party'] ?? draft['note']).toString()
                        : c.docName(k),
                    meta: draft['date'] is String
                        ? c.date(DateTime.parse(draft['date']))
                        : c.t('No posting date set', 'بدون تاریخ ثبت'),
                    status: c.t('Not posted', 'ثبت‌نشده'),
                    value: c.t('Resume draft', 'ادامهٔ پیش‌نویس'),
                    open: () => startDocument(c, k, resume: true))
            ]);
    Widget list(bool bounded) => inDrafts
        ? draftList(bounded)
        : LedgerList(
            key: ledger,
            bounded: bounded,
            view: (period.from, period.to, filter, category, method),
            inspector: (id) => DocDetails(id, embedded: true),
            resolveSelection: (id) {
              final d = all.where((d) => d.id == id).firstOrNull;
              return d == null ? null : documentRow(c, d);
            },
            rows: [for (final d in docs) documentRow(c, d)],
            label: k == DocKind.expense
                ? c.t('Expense / reference', 'هزینه / شناسه')
                : k == DocKind.sale
                    ? c.t('Customer / invoice', 'مشتری / فاکتور')
                    : c.t('Supplier / bill', 'تأمین‌کننده / فاکتور'),
            contextLabel: k == DocKind.purchase
                ? (money
                    ? c.t('Receipt status', 'وضعیت دریافت')
                    : c.t('Warehouse', 'انبار'))
                : k == DocKind.expense
                    ? c.t('Category', 'گروه')
                    : c.t('Returns', 'برگشتی'),
            supportLabel:
                k == DocKind.expense ? c.t('Method', 'روش پرداخت') : null,
            statusLabel: money
                ? c.t('Payment status', 'وضعیت پرداخت')
                : c.t('Receipt status', 'وضعیت دریافت'),
            valueLabel: money
                ? c.t('Document total', 'جمع سند')
                : c.t('Still to receive', 'باقیماندهٔ دریافت'),
            empty: c.t('No documents match this period and filter.',
                'در این بازه و فیلتر سندی نیست.'));
    return WorkPage(
        title: title,
        eyebrow: c.t('OPERATIONS / LEDGER', 'عملیات / دفتر'),
        description: [
          c.t('Sales, credits and open customer balances.',
              'فروش، برگشتی و ماندهٔ مشتریان.'),
          !money
              ? c.t('Physical quantities and receipts by supplier.',
                  'مقدار کالا و رسید به تفکیک تأمین‌کننده.')
              : c.t('Supplier bills and physical receipts, tracked separately.',
                  'فاکتورهای خرید و رسیدهای کالا، جداگانه ثبت می‌شوند.'),
          c.t('Operating costs, including unpaid expenses.',
              'هزینه‌های عملیاتی، شامل هزینه‌های پرداخت‌نشده.')
        ][k.index],
        actions: [
          PeriodButton(period, (v) => setState(() => range = v)),
          if (!money && filter != 'receipt')
            addAction(c.t('Review to receive', 'بررسی اقلام دریافت‌نشده'),
                () => setState(() => filter = 'receipt'),
                icon: Icons.move_to_inbox_outlined),
          if (can)
            addAction(
                [
                  c.t('New sale', 'فروش جدید'),
                  c.t('New supplier bill', 'فاکتور خرید جدید'),
                  c.t('Record expense', 'ثبت هزینه')
                ][k.index],
                () => startDocument(c, k))
        ],
        workbench: desktop ? list : null,
        children: [
          desktop ? _LedgerTotals(summary) : Surface(child: Facts(summary)),
          const SizedBox(height: 12),
          LayoutBuilder(builder: (c, box) {
            final compact =
                box.maxWidth < 660 || MediaQuery.textScalerOf(c).scale(14) > 20;
            return Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (compact)
                    OutlinedButton.icon(
                        onPressed: () async {
                          final v = await choose(
                              c, c.t('Filter documents', 'فیلتر اسناد'), tabs);
                          if (v != null && mounted) setState(() => filter = v);
                        },
                        icon: const Icon(Icons.filter_list, size: 17),
                        label: Text(tabs[filter]!))
                  else
                    for (final e in tabs.entries)
                      ChoiceChip(
                          label: Text(e.value),
                          selected: filter == e.key,
                          onSelected: (_) => setState(() => filter = e.key)),
                  if (!inDrafts && category.isNotEmpty)
                    InputChip(
                        label: Text(category),
                        onDeleted: () => setState(() => category = '')),
                  if (!inDrafts && method.isNotEmpty)
                    InputChip(
                        label: Text(methods(c)[method]!),
                        onDeleted: () => setState(() => method = '')),
                  MenuAnchor(
                      menuChildren: [
                        for (final e in options.entries)
                          MenuItemButton(
                              onPressed: () => option(e.key),
                              child: Text(e.value))
                      ],
                      builder: (c, menu, _) => TextButton.icon(
                          onPressed: menu.isOpen ? menu.close : menu.open,
                          icon: const Icon(Icons.more_horiz, size: 18),
                          label: Text(c.t('List options', 'گزینه‌های دفتر')))),
                ]);
          }),
          const SizedBox(height: 12),
          if (!desktop) list(false),
        ]);
  }
}

class _LedgerTotals extends StatelessWidget {
  final Map<String, String> figures;
  const _LedgerTotals(this.figures);
  @override
  Widget build(BuildContext c) => Surface(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: LayoutBuilder(builder: (c, b) {
        if (b.maxWidth / figures.length < 150 ||
            MediaQuery.textScalerOf(c).scale(16) > 22) return Facts(figures);
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final entry in figures.entries) ...[
            if (entry.key != figures.keys.first) ...[
              Container(width: 1, height: 44, color: c.colors.outlineVariant),
              const SizedBox(width: 16)
            ],
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(entry.key,
                      style: TextStyle(
                          color: c.colors.onSurfaceVariant, fontSize: 12)),
                  Text(entry.value, style: Theme.of(c).textTheme.titleLarge)
                ]))
          ]
        ]);
      }));
}

Set<String> _paidMethods(Doc d) => d.payments
    .where((p) =>
        (p['amount'] as int) > 0 &&
        (p['reversal'] ?? '') == '' &&
        !d.payments.any((r) => r['reversal'] == p['id']))
    .map((p) => p['method'] as String)
    .toSet();

LedgerRow documentRow(BuildContext c, Doc d) {
  final money = c.book.actor.role != Role.inventory;
  final ref = [d.id, if (d.external.isNotEmpty) d.external]
      .map((s) => '\u2066$s\u2069')
      .join(' · ');
  final remaining = <String, int>{};
  if (!money)
    for (final l in d.lines.where((l) => l.physical)) {
      final q = c.book.unreceived(d, l);
      if (q > 0) remaining.update(l.unit, (v) => v + q, ifAbsent: () => q);
    }
  final methodLabels = money && d.kind == DocKind.expense
      ? _paidMethods(d).map((m) => methods(c)[m] ?? m).join(' / ')
      : '';
  return LedgerRow(
      id: d.id,
      date: d.date,
      dateLabel: c.date(d.date, short: true),
      title: d.kind == DocKind.expense
          ? d.note
          : d.party.isEmpty
              ? c.t('Walk-in sale', 'فروش حضوری')
              : d.party,
      meta: '$ref · ${c.date(d.date, short: true)}',
      reference: ref,
      supporting: methodLabels.isEmpty ? '—' : methodLabels,
      extra: d.kind == DocKind.purchase
          ? (money ? c.deliveryName(d) : d.site)
          : d.kind == DocKind.expense
              ? d.category
              : d.credits.isEmpty
                  ? '—'
                  : digits('${d.credits.length}', c.fa),
      status: money ? c.paymentStatus(d) : c.deliveryName(d),
      tone: !money
          ? 1
          : d.voided
              ? 0
              : d.due > 0
                  ? 3
                  : 2,
      value: money
          ? c.money(d.total)
          : remaining.isEmpty
              ? digits('0', c.fa)
              : remaining.entries
                  .map((e) => '${c.qty(e.value)} ${e.key}')
                  .join(' · '),
      order: money ? d.total : null,
      open: () => openPage(c, DocDetails(d.id)));
}

class Contacts extends StatelessWidget {
  final bool supplier;
  const Contacts(this.supplier, {super.key});
  @override
  Widget build(BuildContext c) {
    final b = c.book, k = supplier ? DocKind.purchase : DocKind.sale;
    final title = supplier
        ? c.t('Suppliers', 'تأمین‌کنندگان')
        : c.t('Customers', 'مشتریان');
    return Detail(
        title,
        WorkPage(
            title: title,
            eyebrow: c.t('OPERATIONS / DIRECTORY', 'عملیات / مخاطبان'),
            actions: [
              if (b.actor.role.allows(docAbility(k)))
                addAction(c.t('Add contact', 'افزودن مخاطب'), () async {
                  final name =
                      await askText(c, c.t('Contact name', 'نام مخاطب'));
                  if (name != null && c.mounted)
                    await runLocal(
                        c,
                        () => c.desk.edit(docAbility(k), (b) {
                              nameCheck(name);
                              require(
                                  !b.rows('contacts').any((r) =>
                                      r['supplier'] == supplier &&
                                      normalize(r['name']) == normalize(name)),
                                  'Contact already exists.',
                                  'مخاطب تکراری است.');
                              b
                                  .rows('contacts')
                                  .add({'supplier': supplier, 'name': name});
                            }));
                })
            ],
            children: [
              LedgerList(
                  label: title,
                  valueLabel: c.t('Documents', 'اسناد'),
                  rows: [
                    for (final r in b
                        .rows('contacts')
                        .where((r) => r['supplier'] == supplier))
                      LedgerRow(
                          title: r['name'],
                          meta: title,
                          value: digits(
                              '${b.visibleDocs(k).where((d) => d.party == r['name']).length}',
                              c.fa),
                          icon: Icons.person_outline,
                          open: () => openPage(
                              c,
                              Detail(
                                  r['name'],
                                  WorkPage(
                                      title: r['name'],
                                      eyebrow: title,
                                      children: [
                                        LedgerList(
                                            label: c.t('Related documents',
                                                'اسناد مرتبط'),
                                            valueLabel: c.t('Total', 'جمع'),
                                            rows: [
                                              for (final d in b
                                                  .visibleDocs(k)
                                                  .reversed
                                                  .where((d) =>
                                                      d.party == r['name']))
                                                documentRow(c, d)
                                            ])
                                      ]))))
                  ])
            ]));
  }
}
