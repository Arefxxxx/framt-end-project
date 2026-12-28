import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../core/format.dart';
import '../../domain/business.dart';
import '../../shared/ledger.dart';
import 'details.dart';
import 'entry.dart';

Set<String> paidMethods(Doc d) => d.payments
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
      ? paidMethods(d).map((m) => methods(c)[m] ?? m).join(' / ')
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
          ? (money ? c.deliveryName(d) : d.postedSite)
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

