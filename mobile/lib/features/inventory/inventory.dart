import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../core/format.dart';
import '../../domain/business.dart';
import '../../shared/forms.dart';
import '../../shared/desktop.dart';
import '../../shared/layout.dart';
import '../../shared/ledger.dart';
import '../../shared/period.dart';
import '../transactions/details.dart';

class InventoryPage extends StatefulWidget {
  final String? initialSite;
  const InventoryPage({super.key, this.initialSite});
  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  late String site = widget.initialSite ?? '';
  String state = 'all';
  final ledger = GlobalKey();
  @override
  Widget build(BuildContext c) {
    final b = c.book, now = c.desk.now;
    final can = b.actor.role.allows(Ability.stock);
    final alerts = b.stockSignals(now);
    final rows = <LedgerRow>[];
    final balances = b.balances();
    for (final s in b.sites.where((s) => site == '' || s == site)) {
      for (final p in b.items.where(
        (p) => p.active && p.physical && b.recipeFor(p.id)?.atSale != true,
      )) {
        final flags = alerts.where((x) => x.item == p.id && x.site == s);
        if (state != 'all' && !flags.any((f) => f.type == state)) continue;
        final n = b.available(p.id, s, now);
        final key = Uri(pathSegments: [p.id, s]).toString();
        final dates = balances
            .where((r) =>
                r.item == p.id && r.site == s && r.qty > 0 && r.expiry != null)
            .map((r) => r.expiry!)
            .toList()
          ..sort();
        rows.add(
          LedgerRow(
            id: key,
            supporting: dates.isEmpty ? '—' : c.date(dates.first, short: true),
            title: p.name,
            meta: p.sku,
            extra: s,
            status: flags.isEmpty
                ? p.threshold(s) == null
                    ? c.t('Not monitored', 'بدون حد هشدار')
                    : c.t('No stock alert', 'بدون هشدار')
                : flags.any((x) => x.type == 'expired')
                    ? signalType(c, 'expired')
                    : signalType(c, flags.first.type),
            tone: flags.isEmpty ? 0 : 3,
            value: '${c.qty(n)} ${p.unit}',
            order: n,
            icon: Icons.layers_outlined,
            open: () => openPage(c, StockDetail(p.id, s)),
          ),
        );
      }
    }
    final desktop = DesktopLayout.windows(c);
    Widget list(bool bounded) => LedgerList(
        key: ledger,
        bounded: bounded,
        view: (site, state),
        rows: rows,
        label: c.t('Stock item', 'قلم موجودی'),
        contextLabel: c.t('Warehouse', 'انبار'),
        supportLabel: c.t('Nearest expiry', 'نزدیک‌ترین انقضا'),
        statusLabel: c.t('Stock status', 'وضعیت موجودی'),
        valueLabel: c.t('Available', 'قابل استفاده'),
        inspectorLabel: c.t('Item at location', 'موجودی قلم در انبار'),
        inspector: (id) {
          final pos = Uri.parse(id).pathSegments;
          return StockDetail(pos.first, pos.last, embedded: true);
        },
        empty: c.t(
            'No physical items in this view.', 'کالایی با این شرایط نیست.'));
    return WorkPage(
      workbench: desktop ? list : null,
      title: c.t('Inventory', 'موجودی انبار'),
      eyebrow: c.t('CATALOG / STOCK', 'فهرست / موجودی'),
      description: c.t(
        'Sellable quantities, by location. Expired lots are excluded.',
        'مقدار قابل فروش هر انبار، بدون سری‌های منقضی.',
      ),
      actions: [
        OutlinedButton(
          onPressed: () => openPage(c, const Warehouses()),
          child: Text(c.t('Warehouses', 'انبارها')),
        ),
        if (can)
          addAction(
            c.t('Receive stock', 'دریافت کالا'),
            () => openEditor(c, StockEditor(site: site.isEmpty ? null : site)),
          ),
      ],
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              onPressed: () async {
                final s = await choose(c, c.t('Location', 'انبار'), {
                  '': c.t('All warehouses', 'همهٔ انبارها'),
                  for (final s in b.sites) s: s,
                });
                if (s != null) setState(() => site = s);
              },
              icon: const Icon(Icons.warehouse_outlined, size: 18),
              label: Text(
                site.isEmpty ? c.t('All warehouses', 'همهٔ انبارها') : site,
              ),
            ),
            for (final v in ['all', 'low', 'expiring', 'expired'])
              ChoiceChip(
                label: Text(
                  v == 'all'
                      ? c.t('All stock', 'همه')
                      : '${signalType(c, v)} · ${digits('${alerts.where((a) => a.type == v && (site == '' || a.site == site)).length}', c.fa)}',
                ),
                selected: state == v,
                onSelected: (_) => setState(() => state = v),
              ),
            TextButton(
              onPressed: () => openPage(c, MovementHistory(site: site)),
              child: Text(c.t('Movement history', 'گردش انبار')),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (!desktop) list(false),
      ],
    );
  }
}

String signalType(BuildContext c, String t) => switch (t) {
      'low' => c.t('Low stock', 'موجودی کم'),
      'expired' => c.t('Expired', 'منقضی'),
      _ => c.t('Expiring soon', 'نزدیک انقضا'),
    };

class Warehouses extends StatelessWidget {
  const Warehouses({super.key});
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    return Detail(
      c.t('Locations', 'مکان‌ها'),
      WorkPage(
        title: c.t('Warehouses', 'انبارها'),
        eyebrow: c.t('STOCK / LOCATIONS', 'موجودی / مکان‌ها'),
        actions: [
          if (b.actor.role.allows(Ability.stock))
            addAction(c.t('Add warehouse', 'افزودن انبار'), () async {
              final name = await askText(c, c.t('Warehouse name', 'نام انبار'));
              if (name != null && c.mounted)
                await runLocal(
                  c,
                  () => c.desk.edit(Ability.stock, (b) => b.addSite(name)),
                );
            }),
        ],
        children: [
          Surface(
            child: Column(
              children: [
                for (final s in b.sites)
                  ListTile(
                    leading: const Icon(Icons.warehouse_outlined),
                    title: Text(s),
                    subtitle: Text(
                      c.t(
                        '${b.balances().where((r) => r.site == s).length} stock lines',
                        '${c.qty(b.balances().where((r) => r.site == s).length * 1000)} ردیف موجودی',
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        openPage(c, Detail(s, InventoryPage(initialSite: s))),
                  ),
                if (b.sites.isEmpty)
                  Empty(
                    c.t('No locations', 'انبار ثبت نشده'),
                    c.t(
                      'Enable stock tracking in settings.',
                      'مدیریت موجودی را در تنظیمات فعال کنید.',
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StockDetail extends StatelessWidget {
  final String product, site;
  final bool embedded;
  const StockDetail(this.product, this.site,
      {super.key, this.embedded = false});
  @override
  Widget build(BuildContext c) {
    final b = c.book, p = b.items.where((i) => i.id == product).firstOrNull;
    if (p == null ||
        !b.stock ||
        !b.sites.contains(site) ||
        !p.physical ||
        (b.actor.role == Role.sales && (!p.active || !p.sellable)))
      return Detail(
          c.t('Inventory', 'موجودی'),
          Empty(
              c.t('Stock record unavailable', 'سابقهٔ موجودی در دسترس نیست'),
              c.t('Return to the permitted inventory or catalog view.',
                  'به بخش مجاز موجودی یا فهرست کالا بازگردید.')));
    final lots = b.balances().where((r) => r.item == product && r.site == site);
    final can = b.actor.role.allows(Ability.stock),
        qty = b.available(product, site, c.desk.now);
    final body = WorkPage(
      eyebrow: '${p.sku} / $site',
      title: p.name,
      actions: [
        if (can)
          addAction(
            c.t('Record movement', 'ثبت گردش'),
            () => openEditor(c, StockEditor(product: product, site: site)),
          ),
      ],
      children: [
        Surface(
          child: Facts({
            c.t('Warehouse', 'انبار'): site,
            c.t('On hand', 'موجودی فیزیکی'):
                '${c.qty(sum(lots.map((r) => r.qty)))} ${p.unit}',
            c.t('Available now', 'قابل فروش'): '${c.qty(qty)} ${p.unit}',
            c.t('Low-stock threshold', 'حد هشدار'): p.threshold(site) == null
                ? c.t('Not monitored', 'پایش نمی‌شود')
                : c.qty(p.threshold(site)!),
          }),
        ),
        if (can)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () async {
                final v = await askText(
                  c,
                  c.t(
                    'Minimum quantity · enter “off” to unmonitor',
                    'حداقل موجودی · برای لغو «off» بنویسید',
                  ),
                );
                if (v == null || !c.mounted) return;
                await runLocal(
                  c,
                  () => c.desk.edit(Ability.stock, (b) {
                    final n = fixedInputForStock(v);
                    require(
                      n != null || v == 'off',
                      'Enter a quantity.',
                      'یک مقدار وارد کنید.',
                    );
                    b.setThreshold(product, site, n);
                  }),
                );
              },
              child: Text(c.t('Edit threshold', 'تغییر حد هشدار')),
            ),
          ),
        if (p.tracked) ...[
          const SizedBox(height: 16),
          SectionHead(c.t('Lots & expiry', 'سری ساخت و انقضا')),
          Surface(
            child: Column(
              children: [
                for (final r in lots)
                  ListTile(
                    title: Text(r.lot),
                    subtitle: Text(
                      r.expiry == null ? '—' : c.date(r.expiry!),
                    ),
                    trailing: Text('${c.qty(r.qty)} ${p.unit}'),
                  ),
                if (lots.isEmpty)
                  Text(
                    c.t('No lots received.', 'سری ساختی دریافت نشده است.'),
                  ),
              ],
            ),
          ),
        ],
        if (b.actor.role != Role.sales) ...[
          const SizedBox(height: 16),
          SectionHead(c.t('History at this location', 'گردش در این انبار')),
          const SizedBox(height: 8),
          MovementList(product: product, site: site),
        ],
      ],
    );
    return embedded ? body : Detail(site, body);
  }
}

int? fixedInputForStock(String input) => fixedInput(input, 3);

class MovementHistory extends StatelessWidget {
  final String site;
  final Period? initial;
  const MovementHistory({super.key, this.site = '', this.initial});
  @override
  Widget build(BuildContext c) => Detail(
        c.t('Inventory', 'موجودی'),
        WorkPage(
          title: c.t('Stock movements', 'گردش کالا'),
          eyebrow: c.t('STOCK / HISTORY', 'موجودی / سوابق'),
          children: [MovementList(site: site, initial: initial)],
        ),
      );
}

class MovementList extends StatefulWidget {
  final String? product;
  final String site;
  final Period? initial;
  const MovementList({super.key, this.product, this.site = '', this.initial});
  @override
  State<MovementList> createState() => _MovementListState();
}

class _MovementListState extends State<MovementList> {
  bool counts = false;
  late Period? period = widget.initial;
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (period != null)
                PeriodButton(period!, (p) => setState(() => period = p)),
              TextButton.icon(
                  onPressed: () => setState(() => period =
                      period == null ? monthPeriod(b, c.desk.now) : null),
                  icon: const Icon(Icons.date_range_outlined, size: 17),
                  label: Text(period == null
                      ? c.t('Filter dates', 'فیلتر تاریخ')
                      : c.t('All dates', 'همهٔ تاریخ‌ها'))),
              FilterChip(
                label:
                    Text(c.t('Count discrepancies only', 'فقط اختلاف شمارش')),
                selected: counts,
                onSelected: (v) => setState(() => counts = v),
              ),
            ]),
        const SizedBox(height: 8),
        LedgerList(
          contextLabel: c.t('Location', 'انبار'),
          statusLabel: c.t('Event', 'رویداد'),
          supportLabel: c.t('Source / reason', 'منبع / دلیل'),
          label: c.t('Movement', 'گردش'),
          valueLabel: c.t('Change', 'تغییر'),
          empty: c.t(
            'Posted stock movements will appear here.',
            'گردش‌های ثبت‌شده اینجا نمایش داده می‌شوند.',
          ),
          rows: [
            for (final m in b.moves.reversed.where(
              (m) =>
                  (widget.product == null || m.item == widget.product) &&
                  (widget.site == '' || m.site == widget.site) &&
                  (!counts || m.flow == StockFlow.count) &&
                  (period == null || period!.has(m.date)),
            ))
              LedgerRow(
                date: m.date,
                dateLabel: c.date(m.date, short: true),
                reference: m.ref,
                supporting: m.reason,
                title: b.item(m.item).name,
                meta: '${m.ref} · ${c.date(m.date, short: true)}',
                extra: m.site,
                status: c.flowName(m.flow),
                value:
                    '${m.qty > 0 ? '+' : ''}${c.qty(m.qty)} ${b.item(m.item).unit}',
                order: m.qty,
                icon: m.qty > 0 ? Icons.south_west : Icons.north_east,
                open: () => openPage(c, MovementDetail(m.ref)),
              ),
          ],
        ),
      ],
    );
  }
}

class MovementDetail extends StatelessWidget {
  final String ref;
  const MovementDetail(this.ref, {super.key});
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    final ms = b.moves.where((m) => m.ref == ref).toList();
    final links = {
      for (final r
          in b.rows('links').where((r) => ms.any((m) => m.id == r['move'])))
        r['doc'] as String
    };
    final sources = [
      for (final k in DocKind.values)
        ...b.visibleDocs(k).where((d) =>
            d.id == ref ||
            links.contains(d.id) ||
            d.credits.any((r) => r['id'] == ref))
    ];
    return Detail(
      c.t('Movement detail', 'جزئیات گردش'),
      WorkPage(
        title: ref,
        eyebrow: c.t('POSTED / STOCK RECORD', 'ثبت‌شده / گردش کالا'),
        actions: [
          for (final d in sources)
            OutlinedButton.icon(
                onPressed: () => openPage(c, DocDetails(d.id)),
                icon: const Icon(Icons.receipt_long_outlined, size: 17),
                label: Text('${c.docName(d.kind)} · ${d.id}'))
        ],
        children: [
          for (final m in ms) ...[
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHead(
                    c.book.item(m.item).name,
                    note: c.flowName(m.flow),
                  ),
                  Facts({
                    c.t('Location', 'انبار'): m.site,
                    c.t('Quantity change', 'تغییر موجودی'):
                        '${c.qty(m.qty)} ${c.book.item(m.item).unit}',
                    c.t('Before → after', 'قبل ← بعد'):
                        '${c.qty(m.j['before'])} → ${c.qty(m.j['after'])}',
                    c.t('Date', 'تاریخ'): c.date(m.date),
                    c.t('Recorded by', 'ثبت‌کننده'): m.actor,
                    if (m.lot != '') c.t('Lot', 'سری ساخت'): m.lot,
                    c.t('Reason / source', 'دلیل / منبع'):
                        m.reason.isEmpty ? m.ref : m.reason,
                  }),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class StockEditor extends StatefulWidget {
  final String? product, site;
  const StockEditor({super.key, this.product, this.site});
  @override
  State<StockEditor> createState() => _StockEditorState();
}

class _StockEditorState extends State<StockEditor> with Inputs<StockEditor> {
  String mode = 'receive',
      product = '',
      site = '',
      to = '',
      lot = '',
      supplier = '';
  DateTime? expiry;
  bool init = false, expiredOk = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (init) return;
    init = true;
    final b = context.book;
    product = widget.product ??
        b.items
            .where(
              (p) =>
                  p.active && p.physical && b.recipeFor(p.id)?.atSale != true,
            )
            .firstOrNull
            ?.id ??
        '';
    site = widget.site ?? b.sites.firstOrNull ?? '';
  }

  @override
  Widget build(BuildContext c) {
    final b = c.book, now = c.desk.now;
    final products = b.items.where(
      (p) => p.active && p.physical && b.recipeFor(p.id)?.atSale != true,
    );
    final p = products.where((p) => p.id == product).firstOrNull;
    final incoming = mode == 'receive';
    final lots = b.eligible(product, site, now, expired: true);
    final source = lots.where((r) => r.lot == lot).firstOrNull;
    return EditFrame(
      fingerprint: (mode, product, site, to, lot, supplier, expiry, expiredOk),
      title: c.t('Record stock movement', 'ثبت گردش انبار'),
      subtitle: c.t(
        'A stock receipt changes quantities, not purchases or payments. Select the supplier to match a future invoice.',
        'رسید انبار مقدار کالا را تغییر می‌دهد، نه خرید و پرداخت. برای تطبیق با فاکتور بعدی تأمین‌کننده را انتخاب کنید.',
      ),
      children: [
        Pick(
            c.t('Operation', 'عملیات'),
            mode,
            {
              'receive': c.t('Receive goods', 'دریافت کالا'),
              'transfer': c.t('Transfer', 'انتقال'),
              'count': c.t('Physical count', 'شمارش فیزیکی'),
              'issue': c.t('Issue / write off', 'خروج / ضایعات'),
            },
            (v) => setState(() => mode = v)),
        Pick(
          c.t('Product', 'کالا'),
          product,
          {for (final p in products) p.id: p.name},
          (v) => setState(() {
            product = v;
            lot = '';
          }),
        ),
        Pick(
          c.t('Warehouse', 'انبار'),
          site,
          {for (final s in b.sites) s: s},
          (v) => setState(() {
            site = v;
            lot = '';
          }),
        ),
        if (mode == 'transfer')
          Pick(
              c.t('Destination', 'مقصد'),
              to,
              {
                for (final s in b.sites.where((s) => s != site)) s: s,
              },
              (v) => setState(() => to = v)),
        if (incoming)
          Pick(
            c.t('Supplier / delivery source', 'تأمین‌کننده / منبع'),
            supplier,
            {
              '': c.t('Standalone / opening stock', 'مستقل / اول دوره'),
              for (final s
                  in b.rows('contacts').where((r) => r['supplier'] == true))
                s['name'] as String: s['name'] as String,
            },
            (v) => setState(() => supplier = v),
          ),
        if (p?.tracked == true && incoming) ...[
          Input(c.t('Lot number', 'سری ساخت'), field('lot')),
          DateField(
            c.t('Expiry date', 'تاریخ انقضا'),
            expiry ?? now,
            (v) => setState(() => expiry = v),
            future: true,
          ),
          if (expiry != null && day(expiry!).isBefore(day(now)))
            CheckboxListTile(
              value: expiredOk,
              onChanged: (v) => setState(() => expiredOk = v ?? false),
              title: Text(
                c.t(
                  'Receive as non-sellable expired stock',
                  'دریافت به‌عنوان موجودی منقضی و غیرقابل فروش',
                ),
              ),
            ),
        ],
        if (p?.tracked == true && !incoming)
          Pick(
              c.t('Existing lot', 'سری موجود'),
              lot,
              {
                for (final r in lots) r.lot: '${r.lot} · ${c.qty(r.qty)}',
              },
              (v) => setState(() => lot = v)),
        Input(
          '${mode == 'count' ? c.t('Actual counted', 'شمارش واقعی') : c.t('Quantity', 'مقدار')} · ${p?.unit ?? ''}',
          field('qty'),
          numeric: true,
          decimals: 3,
        ),
        if (incoming)
          Input(
            '${c.t('Known unit cost (optional)', 'بهای واحد (اختیاری)')} · ${b.currency}',
            field('cost'),
            requiredValue: false,
            numeric: true,
            decimals: b.precision,
          ),
        Input(
          c.t('Reason / delivery reference', 'دلیل / شمارهٔ رسید'),
          field('why'),
        ),
        if (!incoming)
          StatusTag(
            '${c.t('Current lot balance', 'موجودی فعلی سری')}: ${c.qty(source?.qty ?? 0)}',
          ),
      ],
      saveLabel: c.t('Record movement', 'ثبت گردش'),
      save: () => c.desk.edit(Ability.stock, (b) {
        require(
          p != null,
          'Add a physical product first.',
          'ابتدا یک کالا ثبت کنید.',
        );
        final qty = number('qty', 3);
        if (incoming) {
          require(
            expiry == null || !day(expiry!).isBefore(day(now)) || expiredOk,
            'Confirm receipt of expired goods.',
            'دریافت کالای منقضی را تأیید کنید.',
          );
          final cost =
              text('cost').isEmpty ? null : number('cost', b.precision);
          require(cost == null || cost >= 0, 'Invalid cost.', 'بهای نامعتبر.');
          b.receive(
            product,
            site,
            qty,
            now,
            lot: text('lot'),
            expiry: p!.tracked ? expiry : null,
            cost: cost,
            supplier: supplier,
            reason: text('why'),
          );
        } else {
          final src = source ?? Balance(product, site, lot, null);
          if (mode == 'transfer') {
            b.transfer(src, to, qty, text('why'), now);
          } else {
            b.countOrIssue(src, qty, mode == 'count', text('why'), now);
          }
        }
      }, operation: operation),
    );
  }
}
