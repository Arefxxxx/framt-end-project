part of 'business.dart';

/// Stable inputs relative to the explicitly supplied first-open date. No random
/// business records or live intelligence. Never applied to a user's new book.
Book sampleBook(DateTime now) {
  final b = Book.empty(
    id: 'sample',
    name: 'Narin Paperworks',
    owner: 'Mina Kiani',
    email: 'owner@example.test',
    currency: 'GBP',
    stock: true,
    recipes: true,
    type: 'Workshop',
    warehouse: 'Studio',
  );
  b.addSite('Dispatch');
  b.data['categories'] = ['Stationery', 'Materials', 'Services'];
  b.data['expenseCategories'] = ['General', 'Utilities', 'Rent', 'Supplies'];
  b.data['contacts'] = [
    for (final n in ['Aster & Co.', 'North Gallery', 'Common Ground'])
      {'name': n, 'supplier': false},
    for (final n in ['Atlas Paper', 'Indigo Works'])
      {'name': n, 'supplier': true},
  ];
  for (final role in Role.values.skip(1)) {
    b.rows('members').add({
      'id': 'm${role.index}',
      'name': [
        'Mina Kiani',
        'Sam Dara',
        'Nika Mehr',
        'Arman Sol',
        'Tara R.',
      ][role.index],
      'email': '${role.name}@example.test',
      'role': role.name,
      'active': true,
    });
  }
  String add(
    String name,
    String sku,
    ItemKind kind,
    String unit,
    int price,
    int? cost, {
    bool tracked = false,
    bool fraction = false,
  }) {
    b.saveItem(
      name: name,
      sku: sku,
      barcode: '',
      kind: kind,
      unit: unit,
      fractional: fraction,
      sellable: kind != ItemKind.raw,
      purchasable: true,
      tracked: tracked,
      price: price,
      cost: cost,
      category: kind == ItemKind.raw
          ? 'Materials'
          : kind == ItemKind.service
              ? 'Services'
              : 'Stationery',
    );
    return b.items.last.id;
  }

  final journal = add(
    'Linen journal',
    'LN-014',
    ItemKind.finished,
    'pc',
    2400,
    900,
  );
  final cards = add(
    'Studio card set',
    'CS-008',
    ItemKind.goods,
    'set',
    1600,
    450,
  );
  final paper = add('Cotton paper', 'CT-100', ItemKind.raw, 'sheet', 0, 25);
  final ink = add(
    'Botanical ink',
    'BI-020',
    ItemKind.raw,
    'ml',
    0,
    3,
    tracked: true,
  );
  final design = add(
    'Lettering session',
    'SV-001',
    ItemKind.service,
    'hour',
    6500,
    2200,
    fraction: true,
  );
  final folio = add(
    'Cotton folio',
    'CF-012',
    ItemKind.finished,
    'pc',
    3200,
    null,
  );
  DateTime ago(int n) => DateTime(now.year, now.month, now.day - n, 11);
  void opening(
    String id,
    int qty,
    int cost, {
    String site = 'Studio',
    String lot = '',
    DateTime? expiry,
  }) {
    b.receive(
      id,
      site,
      qty * 1000,
      ago(65),
      cost: cost,
      reason: 'Opening balance',
      lot: lot,
      expiry: expiry,
    );
  }

  opening(journal, 420, 900);
  opening(cards, 320, 450);
  opening(paper, 48, 25);
  opening(
    ink,
    900,
    3,
    lot: 'INK-24',
    expiry: day(now).add(const Duration(days: 12)),
  );
  opening(journal, 22, 900, site: 'Dispatch');
  b.setThreshold(paper, 'Studio', 60000);
  b.saveFormula(folio, 1000, {paper: 4000, ink: 1000}, false);
  for (var i = 58; i >= 0; i -= 2) {
    final q = 2 + (i * 7) % 9;
    final d = b.post(
      kind: DocKind.sale,
      party: ['Aster & Co.', 'North Gallery', 'Common Ground'][(i ~/ 2) % 3],
      entry: [
        TradeLine(journal, q * 1000, 2400),
        TradeLine(cards, (1 + i % 4) * 1000, 1600),
        if (i % 6 == 0) TradeLine(design, 1000, 6500),
      ],
      site: 'Studio',
      paid: 0,
      method: '',
      date: ago(i),
    );
    final paid = i % 8 == 0 ? d.total ~/ 2 : d.total;
    b.settle(d, paid, 'bank', ago(i));
  }
  final bill = b.post(
    kind: DocKind.purchase,
    party: 'Atlas Paper',
    entry: [TradeLine(paper, 100000, 25)],
    site: 'Studio',
    paid: 1200,
    method: 'bank',
    date: ago(4),
    external: 'AP-1048',
  );
  b.fulfill(bill, bill.lines.first, 'Studio', 10000, ago(3));
  b.receive(
    paper,
    'Dispatch',
    8000,
    ago(1),
    supplier: 'Atlas Paper',
    cost: 25,
    reason: 'Delivery note 42',
  );
  b.post(
      kind: DocKind.purchase,
      party: 'Indigo Works',
      entry: [TradeLine(paper, 20000, 31)],
      site: 'Studio',
      paid: 620,
      method: 'bank',
      date: ago(6),
      external: 'IW-208');
  final f = b.recipeFor(folio)!;
  b.buildBatch(f.id, 'Studio', 2, 2000, 'Workshop run', ago(2));
  b.expense('Rent', 'Studio rent', 64000, 64000, 'bank', ago(12));
  b.expense('Utilities', 'Workshop electricity', 8600, 0, '', ago(2));
  b.expense('Supplies', 'Packing materials', 4200, 4200, 'card', ago(5));
  b.refreshAlerts(now);
  return b;
}
