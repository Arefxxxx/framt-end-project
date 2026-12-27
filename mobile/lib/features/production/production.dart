import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../core/format.dart';
import '../../domain/business.dart';
import '../../shared/forms.dart';
import '../../shared/layout.dart';
import '../../shared/ledger.dart';
import '../../shared/period.dart';
import '../inventory/inventory.dart';

class ProductionPage extends StatefulWidget {
  const ProductionPage({super.key});
  @override
  State<ProductionPage> createState() => _ProductionState();
}

class _ProductionState extends State<ProductionPage> {
  String? location;
  int tab = 0;
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    final site = location ?? b.sites.firstOrNull ?? '';
    final enabled = b.recipes && b.actor.role.allows(Ability.stock);
    return WorkPage(
        title: c.t('Production', 'تولید'),
        eyebrow: c.t('CATALOG / MATERIALS', 'فهرست / مواد اولیه'),
        description: c.t(
            'Plan a batch, understand capacity and trace actual material use.',
            'برنامه‌ریزی بچ، بررسی ظرفیت و پیگیری مصرف واقعی مواد.'),
        actions: [
          if (enabled)
            addAction(c.t('New formula', 'فرمول جدید'),
                () => openEditor(c, const FormulaEditor()))
        ],
        children: [
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (var i = 0; i < 3; i++)
              ChoiceChip(
                  label: Text([
                    c.t('Formulas', 'فرمول‌ها'),
                    c.t('Batch history', 'سوابق تولید'),
                    c.t('Material use', 'مصرف مواد')
                  ][i]),
                  selected: tab == i,
                  onSelected: (_) => setState(() => tab = i)),
            if (b.sites.isNotEmpty)
              TextButton.icon(
                  onPressed: () async {
                    final v = await choose(c, c.t('Warehouse', 'انبار'),
                        {for (final s in b.sites) s: s});
                    if (v != null) setState(() => location = v);
                  },
                  icon: const Icon(Icons.warehouse_outlined),
                  label: Text(site))
          ]),
          const SizedBox(height: 16),
          if (tab == 0)
            LedgerList(
                contextLabel: c.t('Warehouse', 'انبار'),
                statusLabel: c.t('Posting mode', 'روش ثبت'),
                label: c.t('Output / version', 'محصول / نسخه'),
                valueLabel: c.t('Full batches possible', 'بچ کامل ممکن'),
                rows: [
                  for (final f in b.formulas.where((r) => r.active))
                    LedgerRow(
                        title: b.item(f.output).name,
                        meta: '${f.id} · v${f.version}',
                        extra: site,
                        status: f.atSale
                            ? c.t('Use at sale', 'مصرف هنگام فروش')
                            : c.t('Build to stock', 'تولید برای انبار'),
                        value: c
                            .qty(b.batchesPossible(f, site, c.desk.now) * 1000),
                        icon: Icons.account_tree_outlined,
                        open: () => openPage(c, FormulaDetails(f.id, site)))
                ],
                empty: c.t(
                    'Define the inputs for one batch. Saving a formula consumes nothing.',
                    'مواد یک بچ را تعریف کنید. ذخیرهٔ فرمول هیچ موجودی‌ای کسر نمی‌کند.'))
          else if (tab == 1)
            LedgerList(
                contextLabel: c.t('Expected output', 'خروجی مورد انتظار'),
                label: c.t('Batch', 'بچ'),
                valueLabel: c.t('Actual output', 'تولید واقعی'),
                rows: [
                  for (final r in b
                      .rows('batches')
                      .reversed
                      .where((r) => r['site'] == site))
                    LedgerRow(
                        title: r['id'],
                        meta: c.date(DateTime.parse(r['date'])),
                        status: c.t('Posted', 'ثبت‌شده'),
                        extra:
                            '${c.t('Expected', 'انتظار')}: ${c.qty(r['expected'])}',
                        value: c.qty(r['actual']),
                        open: () => openPage(c, BatchReceipt(r['id'])))
                ])
          else
            LedgerList(
                contextLabel: c.t('Warehouse', 'انبار'),
                label: c.t('Material / source', 'ماده / منبع'),
                valueLabel: c.t('Consumed', 'مصرف‌شده'),
                rows: [
                  for (final m in b.moves.reversed.where(
                      (m) => m.flow == StockFlow.consumption && m.site == site))
                    LedgerRow(
                        title: b.item(m.item).name,
                        meta: '${m.ref} · ${c.date(m.date)}',
                        extra: m.site,
                        value: '${c.qty(-m.qty)} ${b.item(m.item).unit}',
                        open: () => openPage(c, MovementDetail(m.ref)))
                ])
        ]);
  }
}

class FormulaDetails extends StatelessWidget {
  final String id, site;
  const FormulaDetails(this.id, this.site, {super.key});
  @override
  Widget build(BuildContext c) {
    final b = c.book,
        f = b.formulas.firstWhere((r) => r.id == id),
        p = b.item(f.output);
    final can = b.recipes && f.active && b.actor.role.allows(Ability.stock);
    return Detail(
        c.t('Formula details', 'جزئیات فرمول'),
        WorkPage(
            title: p.name,
            eyebrow: '$id / v${f.version}',
            description: f.atSale
                ? c.t('Inputs are consumed only on posting a sale.',
                    'مواد فقط هنگام ثبت فروش مصرف می‌شوند.')
                : c.t(
                    'A batch consumes materials and adds the finished output.',
                    'هر بچ مواد را مصرف و محصول نهایی را اضافه می‌کند.'),
            actions: [
              if (can)
                OutlinedButton(
                    onPressed: () => openEditor(c, FormulaEditor(id: id)),
                    child: Text(c.t('Edit formula', 'ویرایش فرمول'))),
              if (can && !f.atSale)
                addAction(c.t('Plan a batch', 'برنامه‌ریزی بچ'),
                    () => openEditor(c, BatchEditor(id, site)))
            ],
            children: [
              Surface(
                  child: Facts({
                c.t('Location', 'انبار'): site,
                c.t('Standard yield', 'بازده استاندارد'):
                    '${c.qty(f.yieldQty)} ${p.unit}',
                c.t('Whole batches possible', 'تعداد بچ کامل ممکن'):
                    c.qty(b.batchesPossible(f, site, c.desk.now) * 1000)
              })),
              const SizedBox(height: 18),
              SectionHead(c.t('Material requirements', 'مواد موردنیاز'),
                  note: c.t('For one standard batch at this location.',
                      'برای یک بچ استاندارد در این انبار.')),
              const SizedBox(height: 8),
              Surface(
                  child: Column(children: [
                for (final e in f.inputs.entries)
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(b.item(e.key).name),
                      subtitle: Text(
                          '${c.t('Available', 'موجود')}: ${c.qty(b.available(e.key, site, c.desk.now))} ${b.item(e.key).unit}'),
                      trailing: Text('${c.qty(e.value)} ${b.item(e.key).unit}'),
                      onTap: () => openPage(c, StockDetail(e.key, site)))
              ]))
            ]));
  }
}

class FormulaEditor extends StatefulWidget {
  final String? id;
  const FormulaEditor({super.key, this.id});
  @override
  State<FormulaEditor> createState() => _FormulaEditorState();
}

class _FormulaEditorState extends State<FormulaEditor>
    with Inputs<FormulaEditor> {
  String output = '';
  bool atSale = false, init = false;
  final materials = <String, int>{};
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (init) return;
    init = true;
    final f = context.book.formulas.where((f) => f.id == widget.id).firstOrNull;
    if (f != null) {
      output = f.output;
      atSale = f.atSale;
      materials.addAll(f.inputs);
      field('yield', fixed(f.yieldQty, 3, trim: true));
    }
  }

  @override
  Widget build(BuildContext c) {
    final b = c.book;
    final items = b.items.where((p) => p.active && p.physical);
    return EditFrame(
        fingerprint: (
          output,
          atSale,
          Object.hashAll(
              materials.entries.map((e) => Object.hash(e.key, e.value)))
        ),
        title: c.t('Production formula', 'فرمول تولید'),
        subtitle: c.t(
            'Choose what a batch makes, then what it uses. New versions affect future operations only.',
            'خروجی و سپس مواد مصرفی یک بچ را مشخص کنید. نسخهٔ جدید فقط روی عملیات آینده اثر دارد.'),
        children: [
          Pick(
              c.t('Finished output', 'محصول نهایی'),
              output,
              {
                for (final p in items.where((p) => widget.id != null
                    ? p.id == output
                    : (b.recipeFor(p.id) == null)))
                  p.id: p.name
              },
              (v) => setState(() => output = v)),
          Input(c.t('Output per standard batch', 'خروجی هر بچ استاندارد'),
              field('yield', '1'),
              numeric: true, decimals: 3),
          Pick(
              c.t('When materials leave stock', 'زمان کسر مواد'),
              atSale,
              {
                false: c.t('Prepare in advance · record a batch',
                    'تولید از پیش · ثبت بچ'),
                true: c.t('Prepare on sale · consume on posting',
                    'تولید سفارشی · هنگام ثبت فروش')
              },
              (v) => setState(() => atSale = v)),
          SectionHead(c.t('Ingredients / materials', 'مواد اولیه')),
          for (final e in materials.entries)
            ListTile(
                title: Text(b.item(e.key).name),
                subtitle: Text('${c.qty(e.value)} ${b.item(e.key).unit}'),
                trailing: IconButton(
                    tooltip: c.t('Remove material', 'حذف ماده'),
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => setState(() => materials.remove(e.key)))),
          OutlinedButton.icon(
              onPressed: () async {
                final id =
                    await choose(c, c.t('Choose material', 'انتخاب ماده'), {
                  for (final p in items.where((p) =>
                      p.id != output && b.recipeFor(p.id)?.atSale != true))
                    p.id: p.name
                });
                if (id == null || !c.mounted) return;
                final s = await askText(c,
                    '${c.t('Quantity per batch', 'مقدار در هر بچ')} · ${b.item(id).unit}',
                    initial: fixed(materials[id] ?? 1000, 3, trim: true));
                if (s == null || !c.mounted) return;
                await runLocal(c, () async {
                  final q = fixedInput(s, 3);
                  require(q != null, 'Enter a valid quantity.',
                      'مقدار معتبر وارد کنید.');
                  b.item(id).validateQty(q!);
                  setState(() => materials[id] = q!);
                }, notify: false);
              },
              icon: const Icon(Icons.add),
              label:
                  Text(c.t('Add or adjust material', 'افزودن یا تغییر ماده')))
        ],
        save: () => c.desk.edit(Ability.stock,
            (b) => b.saveFormula(output, number('yield', 3), materials, atSale),
            operation: operation));
  }
}

class BatchReceipt extends StatelessWidget {
  final String id;
  const BatchReceipt(this.id, {super.key});
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    final row = b.rows('batches').firstWhere((r) => r['id'] == id);
    final f = b.formulas.firstWhere((v) => v.id == row['formula']);
    final output = b.item(f.output);
    final expected = row['expected'] as int, actual = row['actual'] as int;
    final moves =
        b.moves.where((m) => m.ref == id && m.flow == StockFlow.consumption);
    return Detail(
        c.t('Batch record', 'سند تولید'),
        WorkPage(
            title: id,
            eyebrow: '${row['site']} / ${c.date(DateTime.parse(row['date']))}',
            description: output.name,
            actions: [
              OutlinedButton.icon(
                  icon: const Icon(Icons.layers_outlined, size: 18),
                  label: Text(c.t('Stock movements', 'گردش انبار')),
                  onPressed: () => openPage(c, MovementDetail(id)))
            ],
            children: [
              Surface(
                  child: Facts({
                c.t('Formula version', 'نسخهٔ فرمول'):
                    '${f.id} · ${digits('${f.version}', c.fa)}',
                c.t('Expected output', 'خروجی مورد انتظار'):
                    '${c.qty(expected)} ${output.unit}',
                c.t('Actual output', 'خروجی واقعی'):
                    '${c.qty(actual)} ${output.unit}',
                c.t('Yield', 'بازده'):
                    '${fixed(portion(actual, 1000, expected), 1, fa: c.fa)}%',
                if ((row['reason'] as String? ?? '').isNotEmpty)
                  c.t('Posting note', 'توضیح ثبت'): row['reason']
              })),
              const SizedBox(height: 20),
              SectionHead(c.t('Material consumption', 'مصرف مواد'),
                  note: c.t('Standard versus posted quantities for this batch.',
                      'مقایسهٔ مقدار استاندارد و ثبت‌شده در همین بچ.')),
              const SizedBox(height: 8),
              Surface(
                  child: Column(children: [
                for (final e in f.inputs.entries)
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(b.item(e.key).name),
                      subtitle: Text(
                          '${c.t('Expected', 'انتظار')}: ${c.qty((row['standardInputs'] as Json?)?[e.key] ?? portion(e.value, expected, f.yieldQty))} ${b.item(e.key).unit}'),
                      trailing: Text(
                          '${c.qty(-sum(moves.where((m) => m.item == e.key).map((m) => m.qty)))} ${b.item(e.key).unit}'))
              ]))
            ]));
  }
}

class BatchEditor extends StatefulWidget {
  final String formula, site;
  const BatchEditor(this.formula, this.site, {super.key});
  @override
  State<BatchEditor> createState() => _BatchState();
}

class _BatchState extends State<BatchEditor> with Inputs<BatchEditor> {
  DateTime? expiry;
  @override
  Widget build(BuildContext c) {
    final b = c.book,
        f = b.formulas.firstWhere((r) => r.id == widget.formula),
        p = b.item(f.output);
    final count = fixedInput(field('count', '1').text, 0) ?? 0;
    final expected = f.yieldQty * count;
    final actual =
        fixedInput(field('out', fixed(f.yieldQty, 3, trim: true)).text, 3) ?? 0;
    final materialVariance = f.inputs.entries.any((e) =>
        fixedInput(
            field('use/${e.key}', fixed(e.value * count, 3, trim: true)).text,
            3) !=
        e.value * count);
    return EditFrame(
        fingerprint: expiry,
        title: c.t('Plan & record batch', 'برنامه‌ریزی و ثبت بچ'),
        subtitle: '${p.name} · ${widget.site} · ${f.id}',
        children: [
          Input(c.t('Standard batches to run', 'تعداد بچ استاندارد'),
              field('count'),
              decimals: 0,
              numeric: true,
              changed: (_) => setState(() {
                    final batches = fixedInput(text('count'), 0) ?? 0;
                    field('out').text =
                        fixed(f.yieldQty * batches, 3, trim: true);
                    for (final e in f.inputs.entries) {
                      field('use/${e.key}').text =
                          fixed(e.value * batches, 3, trim: true);
                    }
                  })),
          SectionHead(c.t('Actual material use', 'مصرف واقعی مواد'),
              note: c.t(
                  'Standard quantities are filled in. Adjust them to what actually left this warehouse.',
                  'مقادیر استاندارد از قبل وارد شده‌اند. مقدارها را با مصرف واقعی این انبار تطبیق دهید.')),
          for (final e in f.inputs.entries)
            Input('${b.item(e.key).name} · ${b.item(e.key).unit}',
                field('use/${e.key}', fixed(e.value * count, 3, trim: true)),
                numeric: true,
                decimals: 3,
                hint:
                    '${c.t('Standard', 'استاندارد')}: ${c.qty(e.value * count)} · ${c.t('Available', 'موجود')}: ${c.qty(b.available(e.key, widget.site, c.desk.now))}',
                changed: (_) => setState(() {})),
          Facts({
            c.t('Expected output', 'خروجی مورد انتظار'):
                '${c.qty(expected)} ${p.unit}'
          }),
          Input('${c.t('Actual output', 'خروجی واقعی')} · ${p.unit}',
              field('out'),
              numeric: true, decimals: 3, changed: (_) => setState(() {})),
          StatusTag(
              '${c.t('Yield variance', 'اختلاف بازده')}: ${c.qty(actual - expected)} ${p.unit}',
              tone: actual == expected ? 0 : 3),
          Input(c.t('Variance reason / note', 'دلیل اختلاف / توضیح'),
              field('why'),
              requiredValue: actual != expected || materialVariance),
          if (p.tracked) ...[
            Input(c.t('Output lot', 'سری ساخت خروجی'), field('lot')),
            DateField(c.t('Expiry', 'انقضا'), expiry ?? c.desk.now,
                (v) => setState(() => expiry = v),
                future: true)
          ]
        ],
        saveLabel: c.t('Record batch', 'ثبت بچ'),
        save: () => c.desk.edit(
            Ability.stock,
            (b) => b.buildBatch(f.id, widget.site, number('count', 0),
                number('out', 3), text('why'), c.desk.now,
                actualInputs: {
                  for (final id in f.inputs.keys) id: number('use/$id', 3)
                },
                lot: text('lot'),
                expiry: expiry),
            operation: operation));
  }
}
