import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../core/format.dart';
import '../../domain/business.dart';
import '../../shared/forms.dart';
import '../../shared/layout.dart';
import '../../shared/period.dart';
import '../inventory/inventory.dart';
import 'entry.dart';
import 'document_lines.dart';

class DocDetails extends StatelessWidget {
  final String id;
  final bool embedded;
  const DocDetails(this.id, {super.key, this.embedded = false});
  @override
  Widget build(BuildContext c) {
    final b = c.book, d = b.docs.where((e) => e.id == id).firstOrNull;
    if (d == null || !b.visibleDocs(d.kind).any((e) => e.id == id))
      return Detail(c.t('Record', 'سند'),
          Empty(c.t('Restricted record', 'سند محدودشده'), ''));
    final money = b.actor.role != Role.inventory,
        sale = d.kind == DocKind.sale,
        bill = d.kind == DocKind.purchase,
        expense = d.kind == DocKind.expense;
    final recv = bill &&
        b.actor.role.allows(Ability.stock) &&
        d.lines.any((l) => b.unreceived(d, l) > 0);
    final body = WorkPage(
        eyebrow: '${c.docName(d.kind)} / ${c.date(d.date)}',
        title: d.id,
        description: expense
            ? d.note
            : d.party.isEmpty
                ? c.t('Walk-in customer', 'مشتری حضوری')
                : d.party,
        actions: [
          if (recv)
            addAction(c.t('Receive / match', 'دریافت / تطبیق'),
                () => openEditor(c, ReceiptEditor(id)),
                icon: Icons.move_to_inbox_outlined),
          if (!d.voided && d.due != 0 && b.actor.role.allows(Ability.settle))
            OutlinedButton(
                onPressed: () => openEditor(c, PaymentEditor(id)),
                child: Text(d.due < 0
                    ? c.t('Record refund', 'ثبت استرداد وجه')
                    : c.t('Record payment', 'ثبت پرداخت'))),
          if (!expense &&
              b.actor.role.allows(Ability.returns) &&
              d.lines.any((l) => l.qty > d.creditQty(l.id)))
            OutlinedButton(
                onPressed: () => openEditor(c, ReturnEditor(id)),
                child: Text(sale
                    ? c.t('Return items', 'مرجوعی فروش')
                    : c.t('Supplier credit', 'برگشت خرید'))),
          if (expense && !d.voided && b.actor.role.allows(Ability.expense))
            OutlinedButton(
                onPressed: () => openEditor(c, ExpenseEditor(id: id)),
                child: Text(c.t('Correct expense', 'اصلاح هزینه')))
        ],
        children: [
          Wrap(spacing: 8, runSpacing: 6, children: [
            if (money) StatusTag(c.paymentStatus(d), tone: d.due == 0 ? 2 : 3),
            if (bill) StatusTag(c.deliveryName(d), tone: 1),
            StatusTag(c.t('On this device', 'در این دستگاه'),
                icon: Icons.devices_outlined)
          ]),
          const SizedBox(height: 16),
          DocumentLines(d),
          if (sale &&
              b.actor.role.financial &&
              b.moves.any((m) => m.ref == d.id))
            Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                    onPressed: () => openPage(c, MovementDetail(d.id)),
                    icon: const Icon(Icons.layers_outlined, size: 16),
                    label: Text(c.t(
                        'Related stock movements', 'گردش‌های انبار مرتبط')))),
          if (money) ...[
            const SizedBox(height: 18),
            SectionHead(c.t('Payment history', 'سوابق پرداخت'),
                note: c.t('Local records only. No money is transferred.',
                    'فقط ثبت محلی؛ انتقال پول انجام نمی‌شود.')),
            const SizedBox(height: 8),
            Surface(
                child: Column(children: [
              if (d.payments.isEmpty)
                Text(c.t('No payments recorded.', 'پرداختی ثبت نشده است.')),
              for (final p in d.payments)
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                        '${c.money(p['amount'])} · ${methods(c)[p['method']] ?? p['method']}'),
                    subtitle: Text(
                        '${p['id']} · ${c.date(DateTime.parse(p['date']))}${(p['reversal'] ?? '') == '' ? '' : ' · ${p['reversal']}'}'),
                    trailing: !d.voided &&
                            b.actor.role.allows(Ability.settle) &&
                            (p['reversal'] ?? '') == '' &&
                            !d.payments.any((x) => x['reversal'] == p['id'])
                        ? IconButton(
                            tooltip: c.t('Reverse recorded payment',
                                'اصلاح پرداخت ثبت‌شده'),
                            icon: const Icon(Icons.undo),
                            onPressed: () async {
                              final reason = await askText(
                                  c,
                                  c.t('Reason for reversing this payment',
                                      'دلیل برگشت پرداخت'));
                              if (reason == null || !c.mounted) return;
                              if (!await confirm(
                                      c,
                                      c.t('Reverse this payment?',
                                          'این پرداخت برگشت داده شود؟'),
                                      c.money(p['amount'])) ||
                                  !c.mounted) return;
                              await runLocal(
                                  c,
                                  () => c.desk.edit(
                                      Ability.settle,
                                      (b) => b.reversePayment(
                                          b.doc(id), p, reason, c.desk.now)));
                            })
                        : null)
            ])),
            if (d.credits.isNotEmpty) ...[
              const SizedBox(height: 16),
              SectionHead(c.t('Returns & credits', 'اسناد برگشتی')),
              Surface(
                  child: Column(children: [
                for (final r in d.credits)
                  ListTile(
                      title: Text('${r['id']} · ${r['reason']}'),
                      subtitle: Text(c.date(DateTime.parse(r['date']))),
                      trailing:
                          Text(c.money((r['net'] as int) + (r['tax'] as int))))
              ]))
            ]
          ],
          if (bill) ...[
            const SizedBox(height: 16),
            SectionHead(c.t('Linked receipts', 'رسیدهای مرتبط')),
            Surface(
                child: Column(children: [
              for (final l in b.rows('links').where((r) => r['doc'] == id))
                ListTile(
                    title: Text(l['move']),
                    subtitle:
                        Text(c.t('Quantity matched', 'مقدار تطبیق‌یافته')),
                    trailing: Text(c.qty(l['qty'])),
                    onTap: () => openPage(
                        c,
                        MovementDetail(
                            b.moves.firstWhere((m) => m.id == l['move']).ref))),
              if (!b.rows('links').any((r) => r['doc'] == id))
                Text(c.t('No linked receipts.', 'رسید مرتبطی نیست.'))
            ]))
          ],
          if (expense) ...[
            if (d.voided)
              Surface(
                  child: Facts({
                c.t('Reason for void', 'دلیل ابطال'): d.j['voidReason'] ?? '—',
                if (d.j['voidDate'] != null)
                  c.t('Voided on', 'تاریخ ابطال'):
                      c.date(DateTime.parse(d.j['voidDate']))
              })),
            if ((d.j['revisions'] as List?)?.isNotEmpty == true)
              Surface(
                  child: Column(children: [
                for (final r in d.j['revisions'])
                  ListTile(
                      title: Text(r['reason']),
                      subtitle: Text(
                          '${c.t('Prior amount', 'مبلغ قبلی')}: ${c.money(r['amount'])}'))
              ])),
            if (!d.voided && b.actor.role.allows(Ability.expense))
              TextButton(
                  onPressed: () async {
                    final why = await askText(
                        c,
                        c.t('Reason for voiding this expense',
                            'دلیل ابطال هزینه'));
                    if (why == null || !c.mounted) return;
                    if (!await confirm(
                            c,
                            c.t('Void ${d.id}?', 'ابطال ${d.id}؟'),
                            c.t('The expense will be excluded from reports.',
                                'این هزینه از گزارش‌ها کنار گذاشته می‌شود.')) ||
                        !c.mounted) return;
                    await runLocal(
                        c,
                        () => c.desk.edit(Ability.expense, (b) {
                              final old = b.doc(id);
                              require(
                                  old.paid == 0,
                                  'Reverse the recorded payments first.',
                                  'ابتدا پرداخت‌ها را برگشت دهید.');
                              old.j.addAll({
                                'voided': true,
                                'voidReason': why,
                                'voidDate': stamp(c.desk.now)
                              });
                            }));
                  },
                  child: Text(c.t('Void expense', 'ابطال هزینه')))
          ]
        ]);
    return embedded ? body : Detail(c.docName(d.kind), body);
  }
}

class PaymentEditor extends StatefulWidget {
  final String id;
  const PaymentEditor(this.id, {super.key});
  @override
  State<PaymentEditor> createState() => _PaymentState();
}

class _PaymentState extends State<PaymentEditor> with Inputs<PaymentEditor> {
  String method = 'bank';
  @override
  Widget build(BuildContext c) {
    final d = c.book.doc(widget.id);
    final refund = d.due < 0;
    return EditFrame(
        title: refund
            ? c.t('Record local refund', 'ثبت استرداد محلی')
            : c.t('Record local payment', 'ثبت پرداخت محلی'),
        subtitle: '${d.id} · ${d.party}',
        children: [
          Facts({c.t('Available balance', 'مانده'): c.money(d.due.abs())}),
          Input(c.t('Amount', 'مبلغ'),
              field('v', fixed(d.due.abs(), c.book.precision)),
              decimals: c.book.precision, numeric: true),
          Pick(c.t('Payment method', 'روش پرداخت'), method, methods(c),
              (v) => setState(() => method = v))
        ],
        save: () => c.desk.edit(
            Ability.settle,
            (b) => b.settle(
                b.doc(d.id), number('v', b.precision), method, c.desk.now,
                refund: refund),
            operation: operation));
  }
}

class ReceiptEditor extends StatefulWidget {
  final String id;
  const ReceiptEditor(this.id, {super.key});
  @override
  State<ReceiptEditor> createState() => _ReceiptState();
}

class _ReceiptState extends State<ReceiptEditor> with Inputs<ReceiptEditor> {
  String? line, site;
  String existing = '';
  DateTime? expiry;
  bool expiredOk = false;
  @override
  Widget build(BuildContext c) {
    final b = c.book, d = b.doc(widget.id);
    final eligible = d.lines.where((l) => b.unreceived(d, l) > 0).toList();
    final l =
        eligible.where((l) => l.id == line).firstOrNull ?? eligible.firstOrNull;
    final s =
        site ?? (b.sites.contains(d.site) ? d.site : b.sites.firstOrNull ?? '');
    final matches = l == null ? <Move>[] : b.matchable(d, l);
    return EditFrame(
        fingerprint: (line, site, existing, expiry, expiredOk),
        title: c.t('Receive or match goods', 'دریافت یا تطبیق کالا'),
        subtitle: c.t(
            'Already received the delivery? Match its receipt. Matching changes the bill status without adding stock.',
            'کالا را قبلاً دریافت کرده‌اید؟ رسید آن را تطبیق دهید. تطبیق فقط وضعیت فاکتور را تغییر می‌دهد.'),
        saveLabel: existing == ''
            ? c.t('Receive quantity', 'ثبت دریافت')
            : c.t('Match without moving stock', 'تطبیق بدون گردش موجودی'),
        children: [
          Pick(
              c.t('Outstanding line', 'ردیف باقیمانده'),
              l?.id,
              {
                for (final l in eligible)
                  l.id: '${l.name} · ${c.qty(b.unreceived(d, l))} ${l.unit}'
              },
              (v) => setState(() {
                    line = v;
                    existing = '';
                    field('qty').clear();
                  })),
          Pick(
              c.t('Receipt source', 'منبع رسید'),
              existing,
              {
                '': c.t('New physical delivery', 'تحویل فیزیکی جدید'),
                for (final m in matches)
                  m.id: '${m.id} · ${m.site} · ${c.qty(b.unmatched(m))}'
              },
              (v) => setState(() => existing = v)),
          if (existing == '')
            Pick(
                c.t('Receiving warehouse', 'انبار دریافت'),
                s,
                {for (final w in b.sites) w: w},
                (v) => setState(() => site = v)),
          Input(
              c.t('Quantity', 'مقدار'),
              field('qty',
                  l == null ? '' : fixed(b.unreceived(d, l), 3, trim: true)),
              numeric: true,
              decimals: 3),
          if (existing == '' && l != null && b.item(l.item).tracked) ...[
            Input(c.t('Lot', 'سری ساخت'), field('lot')),
            DateField(c.t('Expiry', 'انقضا'), expiry ?? c.desk.now,
                (v) => setState(() => expiry = v),
                future: true),
            if (expiry != null && day(expiry!).isBefore(day(c.desk.now)))
              CheckboxListTile(
                  value: expiredOk,
                  title: Text(c.t(
                      'Receive as expired stock', 'تأیید دریافت کالای منقضی')),
                  onChanged: (v) => setState(() => expiredOk = v ?? false))
          ],
          StatusTag(
              existing == ''
                  ? c.t('Stock increases · no new bill',
                      'افزایش موجودی · بدون فاکتور جدید')
                  : c.t('No stock change', 'بدون تغییر موجودی'),
              tone: 1)
        ],
        save: () => c.desk.edit(Ability.stock, (b) {
              require(l != null, 'Nothing remains to receive.',
                  'مقداری برای دریافت باقی نمانده است.');
              require(
                  existing != '' ||
                      expiry == null ||
                      !day(expiry!).isBefore(day(c.desk.now)) ||
                      expiredOk,
                  'Confirm the expired lot first.',
                  'ابتدا دریافت سری منقضی را تأیید کنید.');
              final doc = b.doc(d.id);
              b.fulfill(doc, doc.lines.firstWhere((x) => x.id == l!.id), s,
                  number('qty', 3), c.desk.now,
                  lot: text('lot'),
                  expiry: expiry,
                  existing: existing == '' ? null : existing);
            }, operation: operation));
  }
}

class ReturnEditor extends StatefulWidget {
  final String id;
  const ReturnEditor(this.id, {super.key});
  @override
  State<ReturnEditor> createState() => _ReturnState();
}

class _ReturnState extends State<ReturnEditor> with Inputs<ReturnEditor> {
  String? line, selected, site;
  @override
  Widget build(BuildContext c) {
    final b = c.book, d = b.doc(widget.id), sale = d.kind == DocKind.sale;
    final lines = d.lines.where((l) => l.qty > d.creditQty(l.id));
    final l = lines.where((l) => l.id == line).firstOrNull ?? lines.firstOrNull;
    final options = sale
        ? {
            'discard': c.t('Credit only · do not restock',
                'فقط برگشت وجه سند · بدون موجودی'),
            if (l?.physical == true && l?.atSale == false)
              'restock': c.t('Return sellable goods to original lots',
                  'بازگشت کالا به سری‌های اصلی')
          }
        : {
            if (l != null && (!l.physical || b.unreceived(d, l) > 0))
              'cancel': c.t('Credit unreceived units / service',
                  'بستانکاری برای کالای دریافت‌نشده / خدمت'),
            if (l != null &&
                l.physical &&
                b.received(l.id) > d.creditQty(l.id, mode: 'supplier'))
              'supplier':
                  c.t('Return received goods', 'مرجوعی کالای دریافت‌شده')
          };
    final mode =
        options.containsKey(selected) ? selected : options.keys.firstOrNull;
    return EditFrame(
        title: sale
            ? c.t('Record sale return', 'ثبت مرجوعی فروش')
            : c.t('Record supplier credit', 'ثبت برگشت خرید'),
        subtitle: c.t(
            'Credit uses the original line price, tax and discount. A refund is a separate payment event.',
            'برگشت با قیمت، مالیات و تخفیف اصلی محاسبه می‌شود. استرداد وجه جداگانه ثبت می‌شود.'),
        children: [
          Pick(
              c.t('Original line', 'ردیف اصلی'),
              l?.id,
              {
                for (final l in lines)
                  l.id:
                      '${l.name} · ${c.qty(l.qty - d.creditQty(l.id))} ${l.unit}'
              },
              (v) => setState(() {
                    line = v;
                    selected = null;
                  })),
          Pick(c.t('Disposition', 'نحوهٔ برگشت'), mode, options,
              (v) => setState(() => selected = v)),
          if (mode == 'supplier')
            Pick(
                c.t('Return from warehouse', 'انبار برگشت'),
                site ?? d.site,
                {for (final s in b.sites) s: s},
                (v) => setState(() => site = v)),
          Input(c.t('Return quantity', 'مقدار مرجوعی'), field('qty'),
              numeric: true, decimals: 3),
          Input(c.t('Return reason', 'دلیل برگشت'), field('reason'))
        ],
        save: () => c.desk.edit(Ability.returns, (b) {
              require(l != null && mode != null, 'No eligible original line.',
                  'ردیف واجد شرایط وجود ندارد.');
              final doc = b.doc(d.id);
              b.credit(doc, doc.lines.firstWhere((x) => x.id == l!.id),
                  number('qty', 3), mode!, text('reason'), c.desk.now,
                  warehouse: site);
            }, operation: operation));
  }
}
