import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../domain/business.dart';
import '../../shared/layout.dart';
import '../../shared/ledger.dart';
import '../inventory/inventory.dart';
import '../transactions/details.dart';
import '../transactions/entry.dart';
import 'reports.dart';

List<Json> notifications(Book b) {
  final role = b.actor.role;
  final rows = ((b.data['alerts'] ?? []) as List).cast<Json>().where((a) {
    if (a['type'] == 'payment') {
      final d = b.doc(a['ref']);
      return b.prefs['moneyNotices'] != false &&
          (role.financial ||
              (role == Role.sales &&
                  d.kind == DocKind.sale &&
                  d.author == b.actor.id));
    }
    return b.stock &&
        (b.prefs['stockNotices'] != false || a['type'] == 'expired') &&
        (role != Role.sales ||
            (b.item(a['item']).sellable && b.item(a['item']).active));
  }).toList();
  rows.sort((a, c) {
    if ((a['resolved'] == null) != (c['resolved'] == null))
      return a['resolved'] == null ? -1 : 1;
    if ((a['type'] == 'expired') != (c['type'] == 'expired'))
      return a['type'] == 'expired' ? -1 : 1;
    return (c['date'] as String).compareTo(a['date']);
  });
  return rows;
}

bool isRead(Book b, String id) =>
    ((b.prefs['read'] ?? []) as List).contains(id);
String alertTitle(BuildContext c, Json a) {
  if (a['type'] == 'payment')
    return c.t('Open payment balance', 'ماندهٔ پرداخت');
  final today = a['type'] == 'expiring' &&
      calendarDistance(c.desk.now, DateTime.parse(a['expiry'])) == 0;
  return '${today ? c.t('Expires today', 'امروز منقضی می‌شود') : signalType(c, a['type'])} · ${c.book.item(a['item']).name}';
}

String alertEvidence(BuildContext c, Json a) {
  if (a['type'] == 'payment') {
    final d = c.book.doc(a['ref']);
    return '${d.id} · ${a['resolved'] == null ? c.t('Open', 'مانده') : c.t('Last open amount', 'آخرین مانده')}: ${c.money(a['amount'])}';
  }
  final p = c.book.item(a['item']);
  return '${a['site']} · ${c.qty(a['qty'])} ${p.unit}${a['type'] == 'low' ? ' / ${c.qty(a['limit'])}' : ' · ${a['lot']} · ${c.date(DateTime.parse(a['expiry']))}'}';
}

Future<void> openAlert(BuildContext c, Json a) async {
  if (!isRead(c.book, a['id'])) {
    final ok = await runLocal(
        c,
        () => c.desk.edit(
            Ability.personal,
            (b) => (b.prefs.putIfAbsent('read', () => <String>[]) as List)
                .add(a['id'])),
        notify: false);
    if (!ok || !c.mounted) return;
  }
  await openPage(c, AlertDetail(a));
}

class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key});
  @override
  State<AlertsPage> createState() => _AlertsState();
}

class _AlertsState extends State<AlertsPage> {
  String filter = 'active';
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    final list = notifications(b)
        .where((a) => switch (filter) {
              'unread' => !isRead(b, a['id']),
              'resolved' => a['resolved'] != null,
              'active' => a['resolved'] == null,
              _ => true
            })
        .toList();
    return WorkPage(
        title: c.t('Notifications', 'اعلان‌ها'),
        eyebrow: c.t('WORKSPACE / INBOX', 'فضای کاری / پیام‌ها'),
        description: c.t(
            'Reading a notice does not resolve its underlying condition.',
            'خواندن اعلان، علت آن را برطرف نمی‌کند.'),
        actions: [
          if (list.any((r) => !isRead(b, r['id'])))
            OutlinedButton(
                onPressed: () => runLocal(
                    c,
                    () => c.desk.edit(Ability.personal, (b) {
                          b.prefs['read'] = {
                            ...((b.prefs['read'] ?? []) as List).cast<String>(),
                            ...list.map((r) => r['id'] as String)
                          }.toList();
                        })),
                child: Text(c.t(
                    'Mark filtered as read', 'خوانده‌شده برای موارد فیلتر')))
        ],
        children: [
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final e in {
              'active': c.t('Active', 'فعال'),
              'unread': c.t('Unread', 'خوانده‌نشده'),
              'resolved': c.t('Resolved', 'رفع‌شده'),
              'all': c.t('All', 'همه')
            }.entries)
              ChoiceChip(
                  label: Text(e.value),
                  selected: filter == e.key,
                  onSelected: (_) => setState(() => filter = e.key))
          ]),
          const SizedBox(height: 14),
          LedgerList(
              rows: [
                for (final a in list)
                  LedgerRow(
                      title: alertTitle(c, a),
                      meta: alertEvidence(c, a),
                      value: c.date(DateTime.parse(a['date']), short: true),
                      extra: a['resolved'] != null
                          ? c.t('Resolved', 'رفع‌شده')
                          : c.t('Active', 'فعال'),
                      status: isRead(b, a['id'])
                          ? c.t('Read', 'خوانده‌شده')
                          : c.t('Unread', 'خوانده‌نشده'),
                      tone: isRead(b, a['id']) ? 0 : 1,
                      icon: a['type'] == 'expired'
                          ? Icons.warning_amber_outlined
                          : Icons.notifications_outlined,
                      open: () => openAlert(c, a))
              ],
              label: c.t('Notification', 'اعلان'),
              valueLabel: c.t('Date', 'تاریخ'),
              empty:
                  c.t('Nothing in this view.', 'اعلانی برای این فیلتر نیست.'))
        ]);
  }
}

class AlertDetail extends StatelessWidget {
  final Json initial;
  const AlertDetail(this.initial, {super.key});
  @override
  Widget build(BuildContext c) {
    final a = notifications(c.book)
            .where((r) => r['id'] == initial['id'])
            .firstOrNull ??
        initial;
    final pay = a['type'] == 'payment';
    final resolved =
        a['resolved'] != null || (pay && c.book.doc(a['ref']).due <= 0);
    return Detail(
        c.t('Alert details', 'جزئیات هشدار'),
        WorkPage(
            title: alertTitle(c, a),
            eyebrow: c.t('INBOX / EVIDENCE', 'پیام‌ها / شواهد'),
            children: [
              Surface(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    StatusTag(
                        resolved
                            ? c.t('No longer active', 'رفع‌شده')
                            : a['type'] == 'expired'
                                ? c.t('Critical', 'بحرانی')
                                : c.t('Needs review', 'نیازمند بررسی'),
                        tone: resolved ? 0 : 3),
                    const SizedBox(height: 12),
                    Text(alertEvidence(c, a),
                        style: Theme.of(c).textTheme.titleLarge),
                    Facts({
                      c.t('Recorded', 'ثبت'): c.date(DateTime.parse(a['date'])),
                      if (a['resolved'] != null)
                        c.t('Resolved', 'رفع‌شده'):
                            c.date(DateTime.parse(a['resolved']))
                    }),
                    addAction(
                        pay
                            ? c.t('Review document', 'بررسی سند')
                            : c.t('Inspect stock at location',
                                'بررسی موجودی انبار'),
                        () => openPage(
                            c,
                            pay
                                ? DocDetails(a['ref'])
                                : StockDetail(a['item'], a['site'])),
                        icon: Icons.arrow_forward)
                  ])),
              TextButton(
                  onPressed: () async {
                    await runLocal(
                        c,
                        () => c.desk.edit(Ability.personal,
                            (b) => (b.prefs['read'] as List?)?.remove(a['id'])),
                        notify: false);
                    if (c.mounted) Navigator.pop(c);
                  },
                  child: Text(
                      c.t('Mark unread and return', 'خوانده‌نشده و بازگشت')))
            ]));
  }
}

class Advice {
  final String id, title, evidence, benefit, item, site;
  final int priority, quantity;
  final Report? report;
  const Advice(this.id, this.title, this.evidence, this.benefit,
      {this.item = '',
      this.site = '',
      this.priority = 1,
      this.quantity = 0,
      this.report});
}

List<Advice> suggestions(BuildContext c) {
  final b = c.book;
  if (!b.sample || b.prefs['suggestions'] == false) return [];
  final now = c.desk.now;
  final results = <Advice>[];
  if (b.stock) {
    for (final s in b.stockSignals(now)) {
      final p = b.item(s.item);
      if (b.actor.role == Role.sales && !p.sellable) continue;
      if (s.type == 'low') {
        final gap = (s.limit - s.quantity).clamp(0, s.limit).toInt();
        results.add(Advice(
            'reorder:${s.item}:${s.site}',
            c.t('Review replenishment for ${p.name}', 'بررسی تأمین ${p.name}'),
            '${c.t('Available / threshold', 'موجودی / حد هشدار')}: ${c.qty(s.quantity)} / ${c.qty(s.limit)} ${p.unit} · ${s.site}',
            c.t('Review open bills before buying. Suggested quantity to reach the threshold: ${c.qty(gap)} ${p.unit}.',
                'ابتدا فاکتورهای باز را بررسی کنید. مقدار پیشنهادی تا حد هشدار: ${c.qty(gap)} ${p.unit}.'),
            item: p.id,
            site: s.site,
            priority: 0,
            quantity: gap));
      } else {
        results.add(Advice(
            'expiry:${s.id}',
            c.t('Review dated lot ${s.lot}', 'بررسی سری ${s.lot}'),
            '${p.name} · ${c.qty(s.quantity)} ${p.unit} · ${c.date(s.expiry!)}',
            c.t('Review usable material before its expiry; never sell expired units.',
                'مواد قابل مصرف را پیش از انقضا بررسی کنید؛ کالای منقضی فروخته نشود.'),
            item: p.id,
            site: s.site));
      }
    }
  }
  if (b.actor.role.financial) {
    final window = Period(DateTime(now.year, now.month, now.day - 29), now);
    final goods = b.items
        .where((i) => i.active && i.physical && i.sellable)
        .toList()
      ..sort((a, other) => b
          .figures(window, itemId: other.id)
          .units
          .compareTo(b.figures(window, itemId: a.id).units));
    if (goods.isNotEmpty) {
      final p = goods.first;
      final n = b.figures(window, itemId: p.id).units;
      if (n > 0)
        results.add(Advice(
            'demand:${p.id}',
            c.t('Review demand for ${p.name}', 'بررسی تقاضای ${p.name}'),
            '${c.qty(n)} ${p.unit} · ${c.date(window.from, short: true)} – ${c.date(window.to, short: true)}',
            c.t('Compare recent volume with current availability before committing stock.',
                'قبل از تعهد موجودی، حجم اخیر را با موجودی فعلی بسنجید.'),
            report: Report.products));
      for (final p in goods) {
        final n = b.figures(window, itemId: p.id).units;
        for (final site in b.sites) {
          final have = b.available(p.id, site, now);
          if (have > 0 && have > n * 2)
            results.add(Advice(
                'excess:${p.id}:$site',
                n == 0
                    ? c.t('Slow-moving ${p.name}', 'کالای کم‌گردش ${p.name}')
                    : c.t('Review surplus ${p.name}', 'بررسی مازاد ${p.name}'),
                '${c.qty(have)} ${p.unit} · $site / ${c.t('30-day sales', 'فروش ۳۰ روز')}: ${c.qty(n)}',
                c.t('Check stock before placing the next purchase.',
                    'موجودی را پیش از خرید بعدی بررسی کنید.'),
                item: p.id,
                site: site,
                priority: 2));
        }
      }
    }
    final spends = b
        .visibleDocs(DocKind.expense)
        .where((d) => !d.voided && window.has(d.date))
        .toList()
      ..sort((a, b) => b.net.compareTo(a.net));
    if (spends.isNotEmpty)
      results.add(Advice(
          'spend',
          c.t('Review the largest operating cost',
              'بررسی بزرگ‌ترین هزینهٔ عملیاتی'),
          '${spends.first.note} · ${c.money(spends.first.net)}',
          c.t('Review classification and compare expenses. No saving is guaranteed.',
              'طبقه‌بندی و هزینه‌ها را مقایسه کنید. کاهش هزینه تضمین نمی‌شود.'),
          priority: 2,
          report: Report.expenses));
    for (final p in b.items) {
      final quotes = <String, int>{};
      for (final d in b.visibleDocs(DocKind.purchase)) {
        for (final l in d.lines.where((l) => l.item == p.id)) {
          quotes[d.party] = portion(l.net, 1000, l.qty);
        }
      }
      if (quotes.length > 1 && quotes.values.toSet().length > 1)
        results.add(Advice(
            'supplier:${p.id}',
            c.t('Compare supplier prices: ${p.name}',
                'مقایسهٔ قیمت تأمین‌کنندگان: ${p.name}'),
            quotes.entries
                .map((e) => '${e.key}: ${c.money(e.value)} / ${p.unit}')
                .join(' · '),
            c.t('Compare recorded unit prices, not a live quote.',
                'قیمت‌های واحد ثبت‌شده را مقایسه کنید؛ نه استعلام زنده.'),
            report: Report.purchases));
    }
  }
  results.sort((a, b) {
    final order = a.priority.compareTo(b.priority);
    return order != 0 ? order : a.id.compareTo(b.id);
  });
  return results;
}

bool dismissed(Book b, String id) =>
    ((b.prefs['dismissed'] ?? []) as List).contains(id);

class AdvicePage extends StatefulWidget {
  const AdvicePage({super.key});
  @override
  State<AdvicePage> createState() => _AdvicePageState();
}

class _AdvicePageState extends State<AdvicePage> {
  bool hidden = false;
  @override
  Widget build(BuildContext c) {
    final list = suggestions(c).where((s) => dismissed(c.book, s.id) == hidden);
    return WorkPage(
        title: c.t('Recommendations', 'پیشنهادها'),
        eyebrow: c.t('INSIGHTS / GUIDANCE', 'بینش / راهنما'),
        description: c.t(
            'Deterministic sample suggestions, supported by local records. No AI service is connected.',
            'پیشنهادهای نمونه مبتنی بر قواعد مشخص و سوابق محلی. سرویس هوش مصنوعی متصل نیست.'),
        children: [
          Wrap(spacing: 8, children: [
            ChoiceChip(
                label: Text(c.t('Active', 'فعال')),
                selected: !hidden,
                onSelected: (_) => setState(() => hidden = false)),
            ChoiceChip(
                label: Text(c.t('Dismissed', 'کنار گذاشته')),
                selected: hidden,
                onSelected: (_) => setState(() => hidden = true))
          ]),
          const SizedBox(height: 14),
          Surface(
              padding: EdgeInsets.zero,
              child: Column(children: [
                for (final a in list)
                  ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: Icon(Icons.lightbulb_outline,
                          color: c.colors.primary),
                      title: Text(a.title),
                      subtitle: Text(a.evidence),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => openPage(c, AdviceDetail(a))),
                if (list.isEmpty)
                  Empty(
                      c.t('No sample suggestions here',
                          'پیشنهاد نمونه‌ای نیست'),
                      c.t('Suggestions belong to the sample workspace.',
                          'پیشنهادها مربوط به فضای کاری نمونه‌اند.'))
              ]))
        ]);
  }
}

class AdviceDetail extends StatelessWidget {
  final Advice snapshot;
  const AdviceDetail(this.snapshot, {super.key});
  @override
  Widget build(BuildContext c) {
    final current =
        suggestions(c).where((a) => a.id == snapshot.id).firstOrNull;
    final a = current ?? snapshot;
    final hidden = dismissed(c.book, a.id);
    final stale = current == null ||
        current.quantity != snapshot.quantity ||
        current.evidence != snapshot.evidence;
    return Detail(
        c.t('Recommendation details', 'جزئیات پیشنهاد'),
        WorkPage(
            title: a.title,
            eyebrow: c.t('SAMPLE RECOMMENDATION', 'پیشنهاد نمونه'),
            children: [
              Surface(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    StatusTag(
                        stale
                            ? c.t('Evidence changed', 'شواهد تغییر کرده')
                            : a.priority == 0
                                ? c.t('High priority', 'اولویت بالا')
                                : c.t('For review', 'برای بررسی'),
                        tone: stale ? 0 : 1),
                    const SizedBox(height: 20),
                    SectionHead(c.t('Why this appeared', 'علت نمایش')),
                    Text(a.evidence),
                    const SizedBox(height: 18),
                    SectionHead(c.t('Potential benefit', 'مزیت احتمالی')),
                    Text(a.benefit),
                    const SizedBox(height: 20),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      if (current != null)
                        OutlinedButton(
                            onPressed: () => openPage(
                                c,
                                a.report == null
                                    ? StockDetail(a.item, a.site)
                                    : ReportView(a.report!)),
                            child:
                                Text(c.t('Inspect evidence', 'بررسی شواهد'))),
                      if (!stale &&
                          a.quantity > 0 &&
                          c.book.actor.role.allows(Ability.purchase))
                        addAction(
                            c.t('Review purchase draft', 'بررسی پیش‌نویس خرید'),
                            () => startDocument(c, DocKind.purchase,
                                product: a.item,
                                site: a.site,
                                quantity: a.quantity),
                            icon: Icons.edit_note),
                      TextButton(
                          onPressed: () async {
                            await runLocal(
                                c,
                                () => c.desk.edit(Ability.personal, (b) {
                                      final v = b.prefs.putIfAbsent(
                                              'dismissed', () => <String>[])
                                          as List;
                                      if (hidden) {
                                        v.remove(a.id);
                                      } else if (!v.contains(a.id)) {
                                        v.add(a.id);
                                      }
                                    }));
                            if (c.mounted) Navigator.pop(c);
                          },
                          child: Text(hidden
                              ? c.t('Restore', 'بازگردانی')
                              : c.t('Dismiss', 'کنار گذاشتن')))
                    ])
                  ]))
            ]));
  }
}
