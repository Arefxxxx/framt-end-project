import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../core/format.dart';
import '../../domain/business.dart';
import '../../shared/forms.dart';
import '../../shared/layout.dart';
import '../../shared/period.dart';
import '../catalog/catalog.dart';
import 'details.dart';
import 'trade_review.dart';

Ability docAbility(DocKind k) =>
    [Ability.sale, Ability.purchase, Ability.expense][k.index];
String draftKey(Book b, DocKind k) => '${b.actor.id}/${k.name}';
Future<void> startDocument(BuildContext c, DocKind k,
    {bool resume = false,
    String? product,
    String? site,
    int quantity = 1000}) async {
  if (!resume &&
      (c.book.data['drafts'] as Json).containsKey(draftKey(c.book, k))) {
    final choice = await choose(
        c,
        c.t('A saved draft already exists', 'یک پیش‌نویس از قبل ذخیره شده است'),
        {
          'resume': c.t('Resume saved draft', 'ادامهٔ پیش‌نویس ذخیره‌شده'),
          'new': c.t(
              'Discard saved draft and start over', 'حذف پیش‌نویس و شروع مجدد')
        });
    if (!c.mounted || choice == null) return;
    if (choice == 'resume') {
      resume = true;
    } else {
      if (!await confirm(
              c,
              c.t('Discard saved draft?', 'پیش‌نویس حذف شود؟'),
              c.t('No posted document or stock will change.',
                  'اسناد و موجودی ثبت‌شده تغییر نمی‌کنند.'),
              action: c.t('Discard draft', 'حذف پیش‌نویس')) ||
          !c.mounted) return;
      if (!await runLocal(
              c,
              () => c.desk.edit(docAbility(k),
                  (b) => (b.data['drafts'] as Json).remove(draftKey(b, k))),
              notify: false) ||
          !c.mounted) return;
    }
  }
  final result = await openEditor<Object>(
      c,
      k == DocKind.expense
          ? ExpenseEditor(resume: resume)
          : TradeEditor(k,
              resume: resume, product: product, site: site, quantity: quantity),
      withReview: k != DocKind.expense);
  if (result is String && result.isNotEmpty && c.mounted)
    await openPage(c, DocDetails(result));
}

Map<String, String> methods(BuildContext c) => {
      'cash': c.t('Cash', 'نقدی'),
      'bank': c.t('Bank transfer', 'انتقال بانکی'),
      'card': c.t('Card', 'کارت')
    };

class TradeEditor extends StatefulWidget {
  final DocKind kind;
  final bool resume;
  final int quantity;
  final String? product, site;
  const TradeEditor(this.kind,
      {super.key,
      this.resume = false,
      this.product,
      this.site,
      this.quantity = 1000});
  @override
  State<TradeEditor> createState() => _TradeEditorState();
}

class _TradeEditorState extends State<TradeEditor> with Inputs<TradeEditor> {
  final lines = <TradeLine>[];
  String site = '', party = '', method = 'cash', result = '', postKey = '';
  bool receive = false, init = false;
  late DateTime date;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (init) return;
    init = true;
    final b = context.book;
    date = context.desk.now;
    site = widget.site ?? b.sites.firstOrNull ?? '';
    postKey = operation;
    final j = (b.data['drafts'] as Json)[draftKey(b, widget.kind)] as Json?;
    if (widget.resume && j != null) {
      site = j['site'];
      party = j['party'];
      method = j['method'];
      postKey = j['operation'];
      if (j['date'] is String) date = DateTime.parse(j['date']);
      receive = j['receive'];
      field('paid', j['paid']);
      field('ext', j['ext']);
      lines.addAll((j['lines'] as List).cast<Json>().map(TradeLine.fromJson));
    } else if (widget.product != null) {
      final p = b.item(widget.product!);
      if (p.cost != null) lines.add(TradeLine(p.id, widget.quantity, p.cost!));
    }
  }

  Future<void> editLine([int? i]) async {
    final v = await openEditor<Object>(context,
        LineEditor(widget.kind, site: site, line: i == null ? null : lines[i]));
    if (v is TradeLine && mounted)
      setState(() {
        if (i == null) {
          lines.add(v);
        } else {
          lines[i] = v;
        }
      });
  }

  void removeLine(int i) {
    final removed = lines[i];
    setState(() => lines.removeAt(i));
    final c = context;
    ScaffoldMessenger.of(c)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(c.t('Line removed', 'ردیف حذف شد')),
          action: SnackBarAction(
              label: c.t('Undo', 'برگرداندن'),
              onPressed: () {
                if (mounted && ModalRoute.of(context)?.isCurrent == true)
                  setState(() =>
                      lines.insert(i.clamp(0, lines.length).toInt(), removed));
              })));
  }

  @override
  Widget build(BuildContext c) {
    final b = c.book, sale = widget.kind == DocKind.sale;
    final windows = Theme.of(c).platform == TargetPlatform.windows;
    final hasStock = lines.any((e) => b.item(e.item).physical);
    final net =
            sum(lines.map((e) => portion(e.price, e.qty, 1000) - e.discount)),
        tax = sum(lines.map((e) => portion(
            portion(e.price, e.qty, 1000) - e.discount, e.taxRate, 10000)));
    final parties = {
      if (sale) '': c.t('Walk-in customer', 'مشتری حضوری'),
      for (final r in b.rows('contacts').where((r) => r['supplier'] == !sale))
        r['name'] as String: r['name'] as String
    };
    return EditFrame(
        fingerprint: (
          Object.hashAll(lines),
          date,
          site,
          receive,
          party,
          method
        ),
        title: sale
            ? c.t('New sale', 'فروش جدید')
            : c.t('New supplier invoice', 'فاکتور خرید جدید'),
        subtitle: sale
            ? c.t('Review lines and payment before recording the sale.',
                'اقلام و پرداخت را پیش از ثبت فروش بررسی کنید.')
            : c.t(
                'Record the bill once. Receiving or matching goods is a separate step.',
                'فاکتور را یک‌بار ثبت کنید. دریافت یا تطبیق کالا مرحله‌ای جداست.'),
        review: windows
            ? TradeReview(
                lines: lines,
                sale: sale,
                receive: receive,
                site: site,
                method: methods(c)[method]!,
                net: net,
                tax: tax,
                paid: fixedInput(field('paid', '0').text, b.precision))
            : null,
        result: () => result,
        saveLabel: sale
            ? c.t('Record sale', 'ثبت فروش')
            : receive && hasStock
                ? c.t('Record purchase & receive', 'ثبت خرید و دریافت کالا')
                : c.t('Record purchase', 'ثبت خرید'),
        saveDraft: () => c.desk.edit(docAbility(widget.kind), (b) {
              (b.data['drafts'] as Json)[draftKey(b, widget.kind)] = {
                'operation': postKey,
                'date': stamp(date),
                'site': site,
                'party': party,
                'method': method,
                'receive': receive,
                'paid': text('paid'),
                'ext': text('ext'),
                'lines': lines.map((e) => e.toJson()).toList()
              };
            }),
        children: [
          Pick(sale ? c.t('Customer', 'مشتری') : c.t('Supplier', 'تأمین‌کننده'),
              party, parties, (v) => setState(() => party = v)),
          Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                  onPressed: () async {
                    final s = await askText(
                        c,
                        sale
                            ? c.t('New customer', 'مشتری جدید')
                            : c.t('New supplier', 'تأمین‌کننده جدید'));
                    if (s == null || !c.mounted) return;
                    final ok = await runLocal(
                        c,
                        () => c.desk.edit(docAbility(widget.kind), (b) {
                              nameCheck(s);
                              require(
                                  !b.rows('contacts').any((r) =>
                                      r['supplier'] == !sale &&
                                      normalize(r['name']) == normalize(s)),
                                  'Name already exists.',
                                  'نام تکراری است.');
                              b
                                  .rows('contacts')
                                  .add({'name': s, 'supplier': !sale});
                            }));
                    if (ok && mounted) setState(() => party = s);
                  },
                  icon: const Icon(Icons.person_add_alt_outlined, size: 16),
                  label: Text(c.t('Quick add contact', 'افزودن مخاطب')))),
          if (!sale)
            Input(
                c.t('Supplier reference (optional)',
                    'شمارهٔ فاکتور تأمین‌کننده (اختیاری)'),
                field('ext'),
                requiredValue: false),
          DateField(c.t('Posting date', 'تاریخ ثبت'), date,
              (v) => setState(() => date = v)),
          if (b.stock && b.sites.isNotEmpty)
            Pick(
                c.t('Warehouse for physical lines', 'انبار اقلام فیزیکی'),
                site,
                {for (final s in b.sites) s: s},
                (v) => setState(() => site = v)),
          SectionHead(c.t('Line items', 'ردیف‌های فاکتور')),
          TradeLines(lines, edit: (i) => editLine(i), remove: removeLine),
          OutlinedButton.icon(
              onPressed: () => editLine(),
              icon: const Icon(Icons.add),
              label: Text(c.t('Add line item', 'افزودن ردیف'))),
          if (!sale && hasStock)
            SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: receive,
                onChanged: (v) => setState(() => receive = v),
                title: Text(
                    c.t('Receive all goods now', 'دریافت همهٔ اقلام اکنون')),
                subtitle: Text(c.t(
                    'Leave off for partial delivery or a previously recorded receipt.',
                    'برای دریافت جزئی یا تطبیق رسید قبلی خاموش بگذارید.'))),
          if (sale && hasStock)
            Text(c.t(
                'Physical stock or recipe inputs leave this warehouse when posted. Eligible lots are used earliest-expiry first.',
                'پس از ثبت، موجودی کالا یا مواد مصرفی از این انبار کسر می‌شود. اولویت با نزدیک‌ترین انقضاست.')),
          if (!windows)
            Facts({
              c.t('Net before tax', 'خالص پیش از مالیات'): c.money(net),
              c.t('Tax', 'مالیات'): c.money(tax),
              c.t('Invoice total', 'جمع فاکتور'): c.money(net + tax)
            }),
          Pair(
              Input(
                  '${c.t('Payment recorded', 'پرداخت ثبت‌شده')} · ${b.currency}',
                  field('paid', '0'),
                  numeric: true,
                  decimals: b.precision,
                  changed: (_) => setState(() {})),
              Pick(c.t('Method', 'روش'), method, methods(c),
                  (v) => setState(() => method = v))),
          Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                  onPressed: () => setState(
                      () => field('paid').text = fixed(net + tax, b.precision)),
                  child: Text(c.t('Mark fully paid', 'ثبت پرداخت کامل')))),
          if (!windows)
            StatusTag(
                '${c.t('Remaining', 'مانده')}: ${c.money(net + tax - (fixedInput(text('paid'), b.precision) ?? 0))}',
                tone: 1)
        ],
        save: () async {
          await c.desk.edit(docAbility(widget.kind), (b) {
            require(
                !hasStock ||
                    (!sale && !receive) ||
                    day(date) == day(c.desk.now),
                'For this demo, stock-changing documents use business today.',
                'در نمونه، اسناد تغییردهندهٔ موجودی باید به تاریخ امروز باشند.');
            if (receive)
              require(
                  lines.every((l) =>
                      l.expiry == null || !day(l.expiry!).isBefore(day(date))),
                  'Use the separate receipt form for expired goods.',
                  'برای کالای منقضی از فرم دریافت جداگانه استفاده کنید.');
            if (party != '')
              require(
                  b
                      .rows('contacts')
                      .any((r) => r['name'] == party && r['supplier'] == !sale),
                  'Choose an existing contact.',
                  'مخاطب موجود انتخاب کنید.');
            final doc = b.post(
                kind: widget.kind,
                party: party,
                entry: lines,
                site: site,
                paid: number('paid', b.precision),
                method: method,
                date: date,
                external: text('ext'),
                receiveNow: receive);
            result = doc.id;
            (b.data['drafts'] as Json).remove(draftKey(b, widget.kind));
          }, operation: postKey);
        });
  }
}

class LineEditor extends StatefulWidget {
  final DocKind kind;
  final String site;
  final TradeLine? line;
  const LineEditor(this.kind, {super.key, required this.site, this.line});
  @override
  State<LineEditor> createState() => _LineEditorState();
}

class _LineEditorState extends State<LineEditor> with Inputs<LineEditor> {
  String selected = '', search = '', lot = '';
  DateTime? expiry;
  TradeLine? result;
  bool init = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (init) return;
    init = true;
    final l = widget.line;
    final b = context.book;
    selected = l?.item ?? '';
    lot = l?.lot ?? '';
    expiry = l?.expiry;
    field('qty', l == null ? '1' : fixed(l.qty, 3, trim: true));
    field('price', l == null ? '' : fixed(l.price, b.precision));
    field('discount', fixed(l?.discount ?? 0, b.precision));
    field('tax', fixed(l?.taxRate ?? 0, 2));
    field('lot', lot);
  }

  @override
  Widget build(BuildContext c) {
    final b = c.book, sale = widget.kind == DocKind.sale;
    final eligible = b.items.where((p) =>
        p.active &&
        (b.stock || !p.physical) &&
        (sale
            ? p.sellable
            : p.purchasable && b.recipeFor(p.id)?.atSale != true));
    final options = eligible.where((p) =>
        p.id == selected ||
        normalize('${p.name} ${p.barcode} ${p.sku}')
            .contains(normalize(search)));
    final p = eligible.where((p) => p.id == selected).firstOrNull;
    return EditFrame(
        fingerprint: (lot, expiry, selected),
        title: c.t('Invoice line', 'ردیف فاکتور'),
        saveLabel: c.t('Use this line', 'تأیید ردیف'),
        transient: true,
        result: () => result,
        children: [
          Input(c.t('Find name, SKU or barcode', 'نام، شناسه یا بارکد'),
              field('search'),
              autofocus: Theme.of(c).platform == TargetPlatform.windows,
              requiredValue: false,
              changed: (v) => setState(() => search = v)),
          Pick(
              c.t('Item', 'قلم'),
              selected,
              {for (final p in options) p.id: '${p.name} · ${p.sku}'},
              (v) => setState(() {
                    selected = v;
                    final p = b.item(v);
                    field('price').text = (!sale && p.cost == null)
                        ? ''
                        : fixed(sale ? p.price : p.cost!, b.precision);
                    lot = '';
                  })),
          if (eligible.isEmpty && b.actor.role.allows(Ability.catalog))
            OutlinedButton(
                onPressed: () => openEditor(c, const ItemEditor()),
                child: Text(c.t('Create catalog item', 'ایجاد قلم'))),
          Pair(
              Input('${c.t('Quantity', 'مقدار')} · ${p?.unit ?? ''}',
                  field('qty'), numeric: true, decimals: 3),
              Input('${c.t('Unit price', 'قیمت واحد')} · ${b.currency}',
                  field('price'),
                  numeric: true, decimals: b.precision)),
          if (sale && p?.physical == true)
            StatusTag(
                b.recipeFor(selected)?.atSale == true
                    ? '${c.t('Available to make', 'ظرفیت تولید')}: ${c.qty(b.offerable(selected, widget.site, c.desk.now))} ${p?.unit ?? ''}'
                    : '${c.t('Available here', 'موجودی اینجا')}: ${c.qty(b.available(selected, widget.site, c.desk.now))}',
                tone: 1),
          if (p?.tracked == true) ...[
            if (sale)
              Pick(
                  c.t('Lot allocation', 'انتخاب سری ساخت'),
                  lot,
                  {
                    '': c.t('Automatic · earliest expiry',
                        'خودکار · نزدیک‌ترین انقضا'),
                    for (final r
                        in b.eligible(selected, widget.site, c.desk.now))
                      r.lot: '${r.lot} · ${c.qty(r.qty)}'
                  },
                  (v) => setState(() => lot = v))
            else ...[
              Input(
                  c.t('Lot for immediate receipt (optional)',
                      'سری ساخت برای دریافت فوری (اختیاری)'),
                  field('lot'),
                  requiredValue: false),
              DateField(c.t('Receipt expiry', 'تاریخ انقضا'),
                  expiry ?? c.desk.now, (v) => setState(() => expiry = v),
                  future: true)
            ]
          ],
          ExpansionTile(
              title: Text(c.t('Discount & tax', 'تخفیف و مالیات')),
              children: [
                Input('${c.t('Line discount', 'تخفیف ردیف')} · ${b.currency}',
                    field('discount'),
                    numeric: true, decimals: b.precision),
                const SizedBox(height: 12),
                Input(c.t('Tax rate (%)', 'نرخ مالیات (٪)'), field('tax'),
                    numeric: true, decimals: 2)
              ])
        ],
        save: () async {
          require(p != null, 'Select an item.', 'قلم را انتخاب کنید.');
          final q = number('qty', 3),
              price = number('price', b.precision),
              discount = number('discount', b.precision),
              rate = number('tax', 2);
          p!.validateQty(q);
          require(
              price >= 0 &&
                  discount >= 0 &&
                  discount <= portion(price, q, 1000) &&
                  rate >= 0 &&
                  rate <= 10000,
              'Check the line amounts.',
              'مقادیر ردیف را بررسی کنید.');
          result = TradeLine(p.id, q, price,
              discount: discount,
              taxRate: rate,
              lot: sale ? lot : text('lot'),
              expiry: expiry);
        });
  }
}

class ExpenseEditor extends StatefulWidget {
  final String? id;
  final bool resume;
  const ExpenseEditor({super.key, this.id, this.resume = false});
  @override
  State<ExpenseEditor> createState() => _ExpenseState();
}

class _ExpenseState extends State<ExpenseEditor> with Inputs<ExpenseEditor> {
  String category = '', method = 'cash', result = '';
  DateTime? date;
  bool init = false;
  late String postKey = operation;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (init) return;
    init = true;
    final b = context.book;
    final d = widget.id == null ? null : b.doc(widget.id!);
    final draft = widget.id == null && widget.resume
        ? (b.data['drafts'] as Json)[draftKey(b, DocKind.expense)] as Json?
        : null;
    if (draft != null) {
      postKey = draft['operation'] ?? operation;
      category = draft['category'];
      method = draft['method'];
      date = DateTime.parse(draft['date']);
      for (final k in ['note', 'amount', 'paid']) field(k, draft[k]);
      return;
    }
    category = d?.category ?? b.strings('expenseCategories').first;
    date = d?.date ?? context.desk.now;
    field('note', d?.note ?? '');
    field('amount', d == null ? '' : fixed(d.total, b.precision));
    field('paid', d == null ? '0' : fixed(d.paid, b.precision));
  }

  @override
  Widget build(BuildContext c) {
    final b = c.book;
    return EditFrame(
        fingerprint: (date, category, method),
        title: widget.id == null
            ? c.t('Record expense', 'ثبت هزینه')
            : c.t('Correct expense', 'اصلاح هزینه'),
        subtitle: c.t(
            'The local operating report counts the cost once, even when payment is still due.',
            'هزینه حتی با پرداخت‌نشدن، یک‌بار در گزارش عملیاتی محلی لحاظ می‌شود.'),
        result: () => result,
        saveLabel: widget.id == null
            ? c.t('Save expense', 'ثبت هزینه')
            : c.t('Save correction', 'ثبت اصلاحیه'),
        saveDraft: widget.id != null
            ? null
            : () => c.desk.edit(Ability.expense, (b) {
                  (b.data['drafts'] as Json)[draftKey(b, DocKind.expense)] = {
                    'operation': postKey,
                    'date': stamp(date!),
                    'method': method,
                    'category': category,
                    for (final k in ['amount', 'paid', 'note']) k: text(k)
                  };
                }),
        children: [
          Input('${c.t('Amount', 'مبلغ')} · ${b.currency}', field('amount'),
              numeric: true, decimals: b.precision),
          Pick(
              c.t('Category', 'گروه'),
              category,
              {for (final v in b.strings('expenseCategories')) v: v},
              (v) => setState(() => category = v)),
          Input(
              c.t('Description / payee', 'شرح / دریافت‌کننده'), field('note')),
          DateField(c.t('Expense date', 'تاریخ هزینه'), date!,
              (v) => setState(() => date = v)),
          if (widget.id == null)
            Pair(
                Input(
                    c.t('Paid now (0 for unpaid)', 'پرداخت فعلی (۰ برای بدهی)'),
                    field('paid'),
                    numeric: true,
                    decimals: b.precision),
                Pick(c.t('Payment method', 'روش پرداخت'), method, methods(c),
                    (v) => setState(() => method = v)))
          else
            Input(c.t('Correction reason', 'دلیل اصلاح'), field('reason'))
        ],
        save: () => c.desk.edit(Ability.expense, (b) {
              if (widget.id == null) {
                result = b
                    .expense(
                        category,
                        text('note'),
                        number('amount', b.precision),
                        number('paid', b.precision),
                        method,
                        date!)
                    .id;
                (b.data['drafts'] as Json).remove(draftKey(b, DocKind.expense));
              } else {
                final d = b.doc(widget.id!);
                nameCheck(text('reason'));
                final amount = number('amount', b.precision);
                require(
                    !d.voided && amount > 0 && amount >= d.paid,
                    'Expense cannot be reduced below recorded payments.',
                    'هزینه نباید کمتر از پرداخت ثبت‌شده شود.');
                (d.j.putIfAbsent('revisions', () => <Json>[]) as List).add({
                  'amount': d.total,
                  'date': stamp(c.desk.now),
                  'reason': text('reason'),
                  'category': d.category
                });
                d.lines.first.j.addAll({'price': amount, 'name': text('note')});
                d.j.addAll({
                  'date': stamp(date!),
                  'category': category,
                  'note': text('note')
                });
                result = d.id;
              }
            }, operation: postKey));
  }
}
