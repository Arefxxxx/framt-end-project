part of 'business.dart';

class Period {
  final DateTime from, to;
  Period(DateTime from, DateTime to)
      : from = day(from),
        to = day(to);
  bool has(DateTime date) =>
      !day(date).isBefore(from) && !day(date).isAfter(to);
  int get days =>
      DateTime.utc(
        to.year,
        to.month,
        to.day,
      ).difference(DateTime.utc(from.year, from.month, from.day)).inDays +
      1;
  Period get previous => Period(
        DateTime(from.year, from.month, from.day - days),
        DateTime(from.year, from.month, from.day - 1),
      );
}

class Figures {
  int sales = 0, purchases = 0, expenses = 0, cost = 0, units = 0;
  bool complete = true;
  int? get profit => complete ? sales - cost - expenses : null;
}

class Signal {
  final String id, type, item, site, lot;
  final int quantity, limit;
  final DateTime? expiry;
  const Signal(
    this.id,
    this.type,
    this.item,
    this.site,
    this.lot,
    this.quantity,
    this.limit,
    this.expiry,
  );
  Json toJson() => {
        'id': id,
        'type': type,
        'item': item,
        'site': site,
        'lot': lot,
        'qty': quantity,
        'limit': limit,
        'expiry': expiry?.toIso8601String(),
      };
  factory Signal.fromJson(Json j) => Signal(
        j['id'],
        j['type'],
        j['item'],
        j['site'],
        j['lot'],
        j['qty'],
        j['limit'],
        j['expiry'] == null ? null : DateTime.parse(j['expiry']),
      );
}

class ReportEvent {
  final Doc doc;
  final DocLine line;
  final String ref;
  final DateTime date;
  final int net, qty;
  final int? cost;
  final bool credit;
  const ReportEvent(
      this.doc, this.line, this.ref, this.date, this.net, this.qty, this.cost,
      {this.credit = false});
}

extension Analysis on Book {
  Iterable<ReportEvent> events(Period period,
      {DocKind? kind, String? itemId}) sync* {
    final role = actor.role;
    if (!role.financial && role != Role.sales) return;
    for (final d in docs) {
      if (d.voided ||
          (kind != null && d.kind != kind) ||
          (!role.financial && (d.kind != DocKind.sale || d.author != actor.id)))
        continue;
      for (final l in d.lines) {
        if (itemId != null && l.item != itemId) continue;
        if (period.has(d.date))
          yield ReportEvent(d, l, d.id, d.date, l.net, l.qty, l.cost);
        for (final r in d.credits.where((r) => r['line'] == l.id)) {
          final when = DateTime.parse(r['date']);
          if (!period.has(when)) continue;
          final restored = r['cost'] as int?;
          yield ReportEvent(d, l, r['id'], when, -(r['net'] as int),
              -(r['qty'] as int), restored == null ? null : -restored,
              credit: true);
        }
      }
    }
  }

  Figures figures(Period period, {String? itemId}) {
    final f = Figures();
    for (final e in events(period, itemId: itemId)) {
      switch (e.doc.kind) {
        case DocKind.sale:
          f.sales += e.net;
          f.units += e.qty;
          if (e.cost == null) {
            f.complete = false;
          } else {
            f.cost += e.cost!;
          }
        case DocKind.purchase:
          f.purchases += e.net;
        case DocKind.expense:
          f.expenses += e.net;
      }
    }
    return f;
  }

  List<Signal> stockSignals(DateTime today) {
    final all = <Signal>[];
    if (!stock) return all;
    final lots = balances();
    for (final p in items.where((p) => p.physical && p.active)) {
      for (final site in sites) {
        final threshold = p.threshold(site);
        final qty = sum(
          lots
              .where(
                (b) => b.item == p.id && b.site == site && !b.expired(today),
              )
              .map((b) => b.qty),
        );
        if (threshold != null && qty <= threshold)
          all.add(
            Signal(
              'low:${p.id}:$site',
              'low',
              p.id,
              site,
              '',
              qty,
              threshold,
              null,
            ),
          );
      }
    }
    for (final b in lots.where((b) => b.expiry != null && b.qty > 0)) {
      final diff = calendarDistance(today, b.expiry!);
      if (diff <= 30) {
        final kind = diff < 0 ? 'expired' : 'expiring';
        all.add(
          Signal(
            '$kind:${b.item}:${b.site}:${b.lot}',
            kind,
            b.item,
            b.site,
            b.lot,
            b.qty,
            0,
            b.expiry,
          ),
        );
      }
    }
    all.sort(
      (a, b) => ['expired', 'low', 'expiring']
          .indexOf(a.type)
          .compareTo(['expired', 'low', 'expiring'].indexOf(b.type)),
    );
    return all;
  }

  void refreshAlerts(DateTime now) {
    final history =
        (data.putIfAbsent('alerts', () => <Json>[]) as List).cast<Json>();
    // Conditions have independent episodes. Reading one never settles a bill
    // or clears stock; recurrence after resolution gets a fresh unread ID.
    final active = <String, Json>{
      for (final s in stockSignals(now)) s.id: s.toJson()..remove('id'),
      for (final d in docs.where((d) => !d.voided && d.due > 0))
        'due:${d.id}': {'type': 'payment', 'ref': d.id, 'amount': d.due},
    };
    for (final row in history.where((r) => r['resolved'] == null)) {
      if (!active.containsKey(row['key'])) row['resolved'] = stamp(now);
    }
    for (final e in active.entries) {
      final row = history
          .where((r) => r['key'] == e.key && r['resolved'] == null)
          .firstOrNull;
      if (row != null) {
        row.addAll(e.value);
      } else {
        history.add({
          ...e.value,
          'key': e.key,
          'id': next('AL'),
          'date': stamp(now),
          'resolved': null
        });
      }
    }
  }
}
