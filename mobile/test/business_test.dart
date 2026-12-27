import 'package:flutter_test/flutter_test.dart';
import 'package:daftar_workspace/domain/business.dart';

final today = DateTime(2026, 12, 27);
Book empty() => Book.empty(
    id: 'test',
    name: 'North workshop',
    owner: 'Owner',
    email: 'owner@example.test',
    currency: 'GBP',
    stock: true,
    recipes: true,
    type: 'Workshop');
String product(Book b,
    {String name = 'Cartridge',
    int price = 1000,
    int? cost = 600,
    ItemKind kind = ItemKind.goods,
    bool tracked = false,
    bool fractional = false}) {
  b.saveItem(
      name: name,
      sku: b.next('SKU'),
      barcode: '',
      kind: kind,
      unit: fractional ? 'kg' : 'pc',
      fractional: fractional,
      sellable: kind != ItemKind.raw,
      purchasable: true,
      tracked: tracked,
      price: price,
      cost: cost,
      category: '');
  return b.items.last.id;
}

void main() {
  test('discount, tax, later payment, expense and partial return reconcile',
      () {
    final b = empty(), id = product(b);
    b.receive(id, 'Main', 6000, today, reason: 'Opening', cost: 600);
    final d = b.post(
        kind: DocKind.sale,
        party: 'Customer',
        entry: [TradeLine(id, 4000, 1000, discount: 400, taxRate: 1000)],
        site: 'Main',
        paid: 2000,
        method: 'cash',
        date: today);
    b.expense('General', 'Utilities', 700, 0, '', today);
    expect([d.net, d.tax, d.total, d.due], [3600, 360, 3960, 1960]);
    expect(b.available(id, 'Main', today), 2000);
    expect(b.figures(Period(today, today)).profit, 500);
    b.credit(d, d.lines.first, 1000, 'restock', 'Unused', today);
    expect(d.due, 970);
    expect(b.available(id, 'Main', today), 3000);
    expect(b.figures(Period(today, today)).profit, 200);
    b.settle(d, 970, 'bank', today);
    expect(d.due, 0);
    expect(() => b.settle(d, 1, 'cash', today), throwsA(isA<RuleError>()));
  });
  test(
      'receipt before invoice, partial match and cancellation never receive twice',
      () {
    final b = empty(), id = product(b);
    final r =
        b.receive(id, 'Main', 5000, today, cost: 600, supplier: 'Supplier');
    final bill = b.post(
        kind: DocKind.purchase,
        party: 'Supplier',
        entry: [TradeLine(id, 8000, 600)],
        site: 'Main',
        paid: 0,
        method: '',
        date: today);
    final l = bill.lines.single;
    b.fulfill(bill, l, 'Main', 5000, today, existing: r.id);
    expect(b.available(id, 'Main', today), 5000);
    expect(b.delivery(bill), 'partial');
    b.credit(bill, l, 3000, 'cancel', 'Not delivered', today);
    expect(b.delivery(bill), 'closed');
    expect(b.unreceived(bill, l), 0);
    expect(b.unmatched(r), 0);
    expect(b.moves.length, 1);
    expect(() => b.fulfill(bill, l, 'Main', 1000, today),
        throwsA(isA<RuleError>()));
  });
  test('transfer is balanced and count records the difference', () {
    final b = empty(), id = product(b);
    b.addSite('Annex');
    b.receive(id, 'Main', 14000, today, cost: 600, reason: 'Opening');
    b.transfer(b.balances().single, 'Annex', 3000, 'Rebalance', today);
    expect(sum(b.balances().map((b) => b.qty)), 14000);
    b.countOrIssue(b.balances().firstWhere((b) => b.site == 'Main'), 9000, true,
        'Physical count', today);
    expect(b.moves.last.qty, -2000);
    expect(b.moves.last.j['before'], 11000);
  });
  for (final madeAtSale in [true, false]) {
    test('production consumes ingredients once (atSale=$madeAtSale)', () {
      final b = empty(),
          raw = product(b, name: 'Pack', kind: ItemKind.raw, fractional: true),
          out = product(b, name: 'Portion', kind: ItemKind.finished);
      b.receive(raw, 'Main', 2000, today, cost: 400, reason: 'Opening');
      final f = b.saveFormula(out, 4000, {raw: 1000}, madeAtSale);
      expect(b.batchesPossible(f, 'Main', today), 2);
      if (!madeAtSale) b.buildBatch(f.id, 'Main', 1, 4000, '', today);
      b.post(
          kind: DocKind.sale,
          party: 'Customer',
          entry: [TradeLine(out, 4000, 1000)],
          site: 'Main',
          paid: 4000,
          method: 'card',
          date: today);
      expect(b.available(raw, 'Main', today), 1000);
      expect(b.available(out, 'Main', today), 0);
      expect(b.figures(Period(today, today)).cost, 400);
    });
  }
  test('raw ingredients cannot be sold; expiry is not sellable stock', () {
    final b = empty();
    final id = product(b, kind: ItemKind.raw, tracked: true);
    b.receive(id, 'Main', 1000, today,
        cost: 2, lot: 'X', expiry: DateTime(2026, 12, 25), reason: 'Delivery');
    expect(b.available(id, 'Main', today), 0);
    expect(b.stockSignals(today).single.type, 'expired');
    expect(
        () => b.post(
            kind: DocKind.sale,
            party: '',
            entry: [TradeLine(id, 1000, 5)],
            site: 'Main',
            paid: 5,
            method: 'cash',
            date: today),
        throwsA(isA<RuleError>()));
  });
  test('ambiguous mixed costs are unknown, known zero is allowed', () {
    final b = empty(), id = product(b);
    b.receive(id, 'Main', 1000, today, cost: 400, reason: 'First');
    b.receive(id, 'Main', 1000, today, cost: 800, reason: 'Second');
    b.post(
        kind: DocKind.sale,
        party: '',
        entry: [TradeLine(id, 1000, 1000)],
        site: 'Main',
        paid: 1000,
        method: 'cash',
        date: today);
    expect(b.figures(Period(today, today)).profit, isNull);
  });
  test('credit can be refunded later without a second return', () {
    final b = empty(), id = product(b, kind: ItemKind.service, cost: 0);
    final d = b.post(
        kind: DocKind.sale,
        party: '',
        entry: [TradeLine(id, 1000, 1000)],
        site: '',
        paid: 1000,
        method: 'card',
        date: today);
    final next = today.add(const Duration(days: 1));
    b.credit(d, d.lines.single, 1000, 'discard', 'Service credit', next);
    expect(d.due, -1000);
    expect(b.figures(Period(next, next), itemId: id).sales, -1000);
    b.settle(d, 1000, 'card', next, refund: true);
    expect(d.due, 0);
    expect(d.credits.length, 1);
  });
  test('actual consumption is the posted quantity, not the formula estimate',
      () {
    final b = empty(),
        raw = product(b, name: 'Cotton', kind: ItemKind.raw, fractional: true),
        out = product(b, name: 'Folio', kind: ItemKind.finished);
    b.receive(raw, 'Main', 3000, today, cost: 400, reason: 'Opening');
    final f = b.saveFormula(out, 4000, {raw: 1000}, false);
    final batch = b.buildBatch(f.id, 'Main', 1, 3000, 'Trim loss', today,
        actualInputs: {raw: 1500});
    expect(b.available(raw, 'Main', today), 1500);
    expect(b.available(out, 'Main', today), 3000);
    final row = b.rows('batches').single;
    expect([
      row['standardInputs'][raw],
      row['actualInputs'][raw],
      row['expected'],
      row['actual']
    ], [
      1000,
      1500,
      4000,
      3000
    ]);
    b.saveFormula(out, 4000, {raw: 1200}, false);
    expect(row['formula'], f.id);
    expect(b.moves.where((m) => m.ref == batch && m.item == raw).single.qty,
        -1500);
  });
  test(
      'financial notice resolves and a later reversal creates a distinct episode',
      () {
    final b = empty();
    final d = b.expense('General', 'Utilities', 700, 0, '', today);
    b.refreshAlerts(today);
    final initial = b.rows('alerts').single;
    b.prefs['read'] = [initial['id']];
    expect(initial['resolved'], null);
    b.settle(d, 700, 'bank', today);
    b.refreshAlerts(today);
    expect(initial['resolved'], isNotNull);
    b.reversePayment(d, d.payments.first, 'Correction', today);
    b.refreshAlerts(today);
    final active = b.rows('alerts').where((r) => r['resolved'] == null).single;
    expect(active['ref'], d.id);
    expect(active['id'], isNot(initial['id']));
    expect((b.prefs['read'] as List).contains(active['id']), isFalse);
  });
  test(
      'return in a later period reconciles to its credit, not the whole invoice',
      () {
    final b = empty(), id = product(b, kind: ItemKind.service, cost: 0);
    final d = b.post(
        kind: DocKind.sale,
        party: 'Shop',
        entry: [TradeLine(id, 3000, 1000)],
        site: '',
        paid: 0,
        method: '',
        date: today);
    final next = DateTime(2027, 1, 2);
    b.credit(d, d.lines.single, 1000, 'discard', 'Partial credit', next);
    final p = Period(DateTime(2027, 1), next);
    final e = b.events(p, kind: DocKind.sale).single;
    expect(e.credit, isTrue);
    expect(e.doc.id, d.id);
    expect(e.ref, d.credits.single['id']);
    expect(e.net, b.figures(p).sales);
    expect(e.net, -1000);
  });
  test('workspace roundtrip retains documents and receipts', () {
    final b = sampleBook(today);
    final clone = Book(copyJson(b.data));
    expect(clone.name, b.name);
    expect(clone.figures(Period(DateTime(2026, 12), today)).sales,
        b.figures(Period(DateTime(2026, 12), today)).sales);
    expect(clone.moves.length, b.moves.length);
  });
}
