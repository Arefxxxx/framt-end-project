import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../domain/business.dart';
import '../../shared/layout.dart';

/// Read-only review of the open form. No repository write happens here.
class TradeReview extends StatelessWidget {
  final List<TradeLine> lines;
  final bool sale, receive;
  final String site, method;
  final int net, tax;
  final int? paid;
  const TradeReview(
      {super.key,
      required this.lines,
      required this.sale,
      required this.receive,
      required this.site,
      required this.method,
      required this.net,
      required this.tax,
      required this.paid});
  @override
  Widget build(BuildContext c) {
    final b = c.book,
        total = net + tax,
        discount = sum(lines.map((l) => l.discount));
    final changes = <String, int>{};
    final madeToOrder = <String, int>{};
    bool unitProblem = false;
    void add(Map<String, int> group, String id, int q) =>
        group.update(id, (v) => v + q, ifAbsent: () => q);
    for (final l in lines) {
      final p = b.item(l.item);
      if (!p.physical) continue;
      if (!sale) {
        if (receive) add(changes, p.id, l.qty);
        continue;
      }
      final f = b.recipeFor(p.id);
      if (f == null || !f.atSale) {
        add(changes, p.id, -l.qty);
        continue;
      }
      if (b.actor.role == Role.sales) {
        add(madeToOrder, p.id, l.qty);
        continue;
      }
      for (final e in f.inputs.entries) {
        final scaled = e.value * l.qty;
        if (scaled % f.yieldQty == 0) {
          add(changes, e.key, -(scaled ~/ f.yieldQty));
        } else {
          unitProblem = true;
        }
      }
    }
    final physical = lines.any((l) => b.item(l.item).physical);
    return Surface(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Icon(Icons.receipt_long_outlined, size: 18, color: c.colors.primary),
        const SizedBox(width: 8),
        Expanded(
            child: Text(c.t('Posting review', 'مرور پیش از ثبت'),
                style: Theme.of(c)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)))
      ]),
      const SizedBox(height: 16),
      Text(c.t('Document total', 'جمع سند'),
          style: TextStyle(color: c.colors.onSurfaceVariant)),
      Text(c.money(total), style: Theme.of(c).textTheme.headlineMedium),
      const SizedBox(height: 8),
      const Divider(),
      const SizedBox(height: 8),
      Facts({
        c.t('Subtotal', 'جمع ردیف‌ها'): c.money(net + discount),
        if (discount > 0) c.t('Discount', 'تخفیف'): c.money(-discount),
        c.t('Tax', 'مالیات'): c.money(tax),
        c.t('Paid now', 'پرداخت فعلی'): c.money(paid),
        if ((paid ?? 0) > 0) c.t('Method', 'روش'): method,
        c.t('Remaining balance', 'مانده پس از ثبت'):
            paid == null ? '—' : c.money(total - paid!)
      }),
      if (paid == null || paid! < 0 || paid! > total)
        Text(c.t('Check the payment amount.', 'مبلغ پرداخت را بررسی کنید.'),
            style: TextStyle(color: c.colors.error)),
      const SizedBox(height: 12),
      const Divider(),
      const SizedBox(height: 12),
      Text(c.t('Effect on stock', 'اثر بر موجودی'),
          style: const TextStyle(fontWeight: FontWeight.w600)),
      if (physical && (sale || receive))
        Text(site, style: TextStyle(color: c.colors.onSurfaceVariant)),
      if (!physical || (!sale && !receive))
        Text(!sale && physical
            ? c.t('Receive later · recording this bill does not add stock.',
                'دریافت در آینده · ثبت این فاکتور موجودی را زیاد نمی‌کند.')
            : c.t('No physical movement.', 'گردش فیزیکی ندارد.')),
      for (final e in changes.entries)
        Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Facts({
              b.item(e.key).name:
                  '${e.value > 0 ? '+' : ''}${c.qty(e.value)} ${b.item(e.key).unit}'
            })),
      if (!sale && receive)
        for (final l in lines.where((l) => b.item(l.item).tracked))
          Text(
              '${b.item(l.item).name} · ${l.lot.isEmpty ? c.t('Lot required', 'سری ساخت لازم است') : l.lot} · ${l.expiry == null ? c.t('Expiry not set', 'انقضا مشخص نیست') : c.date(l.expiry!)}',
              style: TextStyle(color: c.colors.onSurfaceVariant, fontSize: 12)),
      for (final e in madeToOrder.entries)
        Text(c.t('${b.item(e.key).name} · prepare ${c.qty(e.value)} on sale',
            '${b.item(e.key).name} · تولید ${c.qty(e.value)} هنگام فروش')),
      if (unitProblem)
        Text(
            c.t('A material quantity cannot be expressed in its unit. Review the sale quantity.',
                'مصرف یک ماده با دقت واحدش سازگار نیست. مقدار فروش را بررسی کنید.'),
            style: TextStyle(color: c.colors.error)),
      const SizedBox(height: 12),
      Text(
          c.t('Changes apply only when you record the document.',
              'فقط با ثبت نهایی سند این تغییرات اعمال می‌شوند.'),
          style: TextStyle(fontSize: 12, color: c.colors.onSurfaceVariant)),
    ]));
  }
}

/// Compact repeatable rows, using the existing line editor for all mutations.
class TradeLines extends StatelessWidget {
  final List<TradeLine> lines;
  final ValueChanged<int> edit, remove;
  const TradeLines(this.lines,
      {super.key, required this.edit, required this.remove});
  @override
  Widget build(BuildContext c) => LayoutBuilder(builder: (c, box) {
        final table = Theme.of(c).platform == TargetPlatform.windows &&
            box.maxWidth >= 500 &&
            MediaQuery.textScalerOf(c).scale(14) < 20;
        if (lines.isEmpty)
          return Text(
              c.t('Add an item to begin the document.',
                  'برای شروع سند یک قلم اضافه کنید.'),
              style: TextStyle(color: c.colors.onSurfaceVariant));
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (table)
                Container(
                    color: c.colors.surfaceContainerLow,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Row(children: [
                      Expanded(flex: 3, child: Text(c.t('Item', 'قلم'))),
                      Expanded(child: Text(c.t('Quantity', 'مقدار'))),
                      Expanded(
                          flex: 2,
                          child: Text(c.t('Unit price', 'قیمت واحد'),
                              textAlign: TextAlign.right)),
                      Expanded(
                          flex: 2,
                          child: Text(c.t('Net', 'خالص'),
                              textAlign: TextAlign.right)),
                      const SizedBox(width: 42)
                    ])),
              for (var i = 0; i < lines.length; i++) ...[
                if (table)
                  InkWell(
                      onTap: () => edit(i),
                      child: Padding(
                          padding:
                              const EdgeInsetsDirectional.fromSTEB(8, 6, 0, 6),
                          child: Row(children: [
                            Expanded(
                                flex: 3,
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(c.book.item(lines[i].item).name,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600)),
                                      Text(c.book.item(lines[i].item).sku,
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: c.colors.onSurfaceVariant))
                                    ])),
                            Expanded(
                                child: Text(
                                    '${c.qty(lines[i].qty)} ${c.book.item(lines[i].item).unit}')),
                            Expanded(
                                flex: 2,
                                child: Text(c.money(lines[i].price),
                                    textAlign: TextAlign.right)),
                            Expanded(
                                flex: 2,
                                child: Text(
                                    c.money(portion(lines[i].price,
                                            lines[i].qty, 1000) -
                                        lines[i].discount),
                                    textAlign: TextAlign.right)),
                            IconButton(
                                tooltip: c.t('Remove line', 'حذف ردیف'),
                                onPressed: () => remove(i),
                                icon: const Icon(Icons.remove_circle_outline,
                                    size: 17))
                          ])))
                else
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: () => edit(i),
                      title: Text(c.book.item(lines[i].item).name),
                      subtitle: Text(
                          '${c.qty(lines[i].qty)} ${c.book.item(lines[i].item).unit} × ${c.money(lines[i].price)}'),
                      trailing: IconButton(
                          tooltip: c.t('Remove line', 'حذف ردیف'),
                          onPressed: () => remove(i),
                          icon: const Icon(Icons.remove_circle_outline))),
                const Divider(),
              ]
            ]);
      });
}
