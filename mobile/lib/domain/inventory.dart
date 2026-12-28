part of 'business.dart';

extension StockOperations on Book {
  /// Demo policy: retain identical known incoming unit costs. An ambiguous
  /// mixture is unknown, not an invented FIFO or weighted-average valuation.
  List<Balance> balances() {
    final map = <(String, String, String), Balance>{};
    for (final m in moves) {
      final b = map.putIfAbsent((
        m.item,
        m.site,
        m.lot,
      ), () => Balance(m.item, m.site, m.lot, m.expiry));
      if (m.qty > 0) {
        if (b.qty == 0) {
          b.cost = m.unitCost;
        } else if (b.cost != m.unitCost) {
          b.cost = null;
        }
      }
      b.qty += m.qty;
    }
    return map.values.where((b) => b.qty != 0).toList();
  }

  int available(String item, String site, DateTime date) => sum(
        balances()
            .where((b) => b.item == item && b.site == site && !b.expired(date))
            .map((b) => b.qty),
      );
  // Availability for a sale, never a synthetic finished-stock movement.
  int offerable(String product, String site, DateTime date) {
    final f = recipeFor(product);
    return f != null && f.atSale
        ? batchesPossible(f, site, date) * f.yieldQty
        : available(product, site, date);
  }

  List<Balance> eligible(
    String product,
    String site,
    DateTime date, {
    bool expired = false,
  }) {
    final list = balances()
        .where(
          (b) =>
              b.item == product &&
              b.site == site &&
              b.qty > 0 &&
              (expired || !b.expired(date)),
        )
        .toList();
    list.sort((a, b) {
      final r = (a.expiry ?? DateTime(9999)).compareTo(
        b.expiry ?? DateTime(9999),
      );
      return r != 0 ? r : a.lot.compareTo(b.lot);
    });
    return list;
  }

  Move _move(
    String product,
    String site,
    String lot,
    int qty,
    int? cost,
    DateTime? expiry,
    StockFlow flow,
    String ref,
    String reason,
    DateTime date, {
    String supplier = '',
    String? supplierId,
    String line = '',
  }) {
    require(
      stock && sites.contains(site),
      'Select an active warehouse.',
      'یک انبار فعال انتخاب کنید.',
    );
    final p = item(product);
    require(
      p.active && p.physical,
      'This item cannot hold stock.',
      'این کالا امکان ثبت موجودی ندارد.',
    );
    require(
      !p.tracked || (lot.trim().isNotEmpty && expiry != null),
      'Enter the lot and expiry date.',
      'سری ساخت و تاریخ انقضا را وارد کنید.',
    );
    final key = p.tracked ? lot.trim() : '';
    final same = moves
        .where((m) => m.item == product && m.site == site && m.lot == key)
        .toList();
    final before = sum(same.map((m) => m.qty));
    require(
      before + qty >= 0,
      'Not enough stock in this lot.',
      'موجودی این سری ساخت کافی نیست.',
    );
    require(
      same.isEmpty || !p.tracked || same.last.expiry == expiry,
      'That lot has a different expiry date.',
      'تاریخ انقضای این سری ساخت متفاوت است.',
    );
    final row = <String, dynamic>{
      'id': next('MV'),
      'item': product,
      'qty': qty,
      'site': site,
      'siteName': siteLabel(site),
      'lot': key,
      'expiry': p.tracked ? expiry?.toIso8601String() : null,
      'cost': cost,
      'flow': flow.name,
      'ref': ref,
      'line': line,
      'reason': reason,
      'supplier': supplier,
      'supplierId': supplierId ?? '',
      'actor': actor.name,
      'date': stamp(date),
      'before': before,
      'after': before + qty,
    };
    rows('moves').add(row);
    return Move(row);
  }

  Move receive(
    String product,
    String site,
    int qty,
    DateTime date, {
    String lot = '',
    DateTime? expiry,
    int? cost,
    String supplier = '',
    String? supplierId,
    String reason = '',
    String? ref,
    String line = '',
  }) {
    check(Ability.stock);
    item(product).validateQty(qty);
    require(
        cost == null || cost >= 0,
        'Enter a nonnegative cost, or leave it unknown.',
        'بهای غیرمنفی وارد کنید یا آن را نامشخص بگذارید.');
    require(
      reason.trim().isNotEmpty || supplier.isNotEmpty,
      'Give a source or reason.',
      'منبع یا دلیل را وارد کنید.',
    );
    require(
      recipeFor(product)?.atSale != true,
      'Made-to-order items do not hold finished stock.',
      'محصول سفارشی موجودی آماده ندارد.',
    );
    return _move(
      product,
      site,
      lot,
      qty,
      cost,
      expiry,
      StockFlow.receive,
      ref ?? next('RC'),
      reason,
      date,
      supplier: supplier,
      supplierId: supplierId ?? resolveParty(supplier, true),
      line: line,
    );
  }

  int? _consume(
    String product,
    String site,
    int qty,
    DateTime date,
    StockFlow flow,
    String ref,
    String reason,
    String line, {
    String? specific,
    bool allowExpired = false,
  }) {
    item(product).validateQty(qty);
    final lots = eligible(
      product,
      site,
      date,
      expired: allowExpired,
    ).where((b) => specific == null || b.lot == specific).toList();
    require(
      sum(lots.map((b) => b.qty)) >= qty,
      'Insufficient stock: ${item(product).name} · $site',
      'موجودی کافی نیست: ${item(product).name} · $site',
    );
    var left = qty;
    int? value = 0;
    for (final b in lots) {
      if (left == 0) break;
      final take = math.min(left, b.qty);
      _move(
        product,
        site,
        b.lot,
        -take,
        b.cost,
        b.expiry,
        flow,
        ref,
        reason,
        date,
        line: line,
      );
      value = value == null || b.cost == null
          ? null
          : value + portion(b.cost!, take, 1000);
      left -= take;
    }
    return value;
  }

  String transfer(Balance src, String to, int qty, String reason, DateTime date) {
    check(Ability.stock);
    nameCheck(reason);
    require(
      to != src.site,
      'Choose a different destination.',
      'انبار مقصد باید متفاوت باشد.',
    );
    final ref = next('TR');
    _consume(
      src.item,
      src.site,
      qty,
      date,
      StockFlow.transfer,
      ref,
      reason,
      '',
      specific: src.lot,
      allowExpired: true,
    );
    _move(
      src.item,
      to,
      src.lot,
      qty,
      src.cost,
      src.expiry,
      StockFlow.transfer,
      ref,
      reason,
      date,
    );
    return ref;
  }

  String countOrIssue(
    Balance src,
    int entered,
    bool count,
    String reason,
    DateTime date,
  ) {
    check(Ability.stock);
    nameCheck(reason);
    item(src.item).validateQty(entered, zero: count);
    final current = balances()
        .where(
          (b) => b.item == src.item && b.site == src.site && b.lot == src.lot,
        )
        .firstOrNull;
    require(
      (current?.qty ?? 0) == src.qty,
      'Stock changed. Review the current balance.',
      'موجودی تغییر کرده است. مقدار فعلی را بررسی کنید.',
    );
    final change = count ? entered - src.qty : -entered;
    require(
      change != 0,
      'There is no difference to record.',
      'اختلافی برای ثبت وجود ندارد.',
    );
    return _move(
      src.item,
      src.site,
      src.lot,
      change,
      src.cost,
      src.expiry,
      count ? StockFlow.count : StockFlow.issue,
      next(count ? 'CT' : 'IS'),
      reason,
      date,
    ).ref;
  }

  void setThreshold(String product, String site, int? qty) {
    check(Ability.stock);
    require(sites.contains(site), 'Choose a warehouse.', 'انبار انتخاب کنید.');
    if (qty != null) item(product).validateQty(qty, zero: true);
    (item(product).j['thresholds'] as Json)[site] = qty;
  }

  Formula saveFormula(
    String output,
    int yieldQty,
    Map<String, int> inputs,
    bool atSale,
  ) {
    check(Ability.stock);
    require(
      recipes,
      'Enable production in settings first.',
      'ابتدا تولید را در تنظیمات فعال کنید.',
    );
    final p = item(output);
    p.validateQty(yieldQty);
    require(
      p.active &&
          p.physical &&
          inputs.isNotEmpty &&
          !inputs.containsKey(output),
      'Choose an output and different raw materials.',
      'محصول و مواد اولیهٔ متفاوت انتخاب کنید.',
    );
    bool reaches(String id, Set<String> seen) {
      if (id == output) return true;
      if (!seen.add(id)) return false;
      return recipeFor(id)?.inputs.keys.any((k) => reaches(k, seen)) ?? false;
    }

    for (final e in inputs.entries) {
      final raw = item(e.key);
      raw.validateQty(e.value);
      require(
        raw.active &&
            raw.physical &&
            recipeFor(raw.id)?.atSale != true &&
            !reaches(raw.id, {}),
        'Invalid or circular ingredient.',
        'مادهٔ اولیه نامعتبر یا وابستگی چرخه‌ای است.',
      );
    }
    final old = recipeFor(output);
    require(
      !atSale || !balances().any((b) => b.item == output),
      'Clear finished stock before switching to made-to-order.',
      'ابتدا موجودی کالای آماده را تعیین تکلیف کنید.',
    );
    if (old != null) old.j['active'] = false;
    final row = <String, dynamic>{
      'id': next('RF'),
      'output': output,
      'yield': yieldQty,
      'inputs': Map<String, int>.of(inputs),
      'atSale': atSale,
      'active': true,
      'version': (old?.version ?? 0) + 1,
    };
    rows('formulas').add(row);
    return Formula(row);
  }

  int batchesPossible(Formula f, String site, DateTime date) => f.inputs.entries
      .map((e) => available(e.key, site, date) ~/ e.value)
      .reduce(math.min);
  String buildBatch(
    String formulaId,
    String site,
    int batches,
    int actual,
    String reason,
    DateTime date, {
    Map<String, int>? actualInputs,
    String lot = '',
    DateTime? expiry,
  }) {
    check(Ability.stock);
    final f = formulas.firstWhere((r) => r.id == formulaId);
    require(
      f.active && !f.atSale && recipes,
      'Select an active build-to-stock formula.',
      'فرمول تولید فعال انتخاب کنید.',
    );
    require(
      batches > 0,
      'Enter a positive batch count.',
      'تعداد بچ باید مثبت باشد.',
    );
    item(f.output).validateQty(actual);
    final expected = f.yieldQty * batches;
    require(
      actual == expected || reason.trim().isNotEmpty,
      'Explain the yield variance.',
      'دلیل اختلاف بازده را وارد کنید.',
    );
    final standard = {
      for (final e in f.inputs.entries) e.key: e.value * batches
    };
    final used = actualInputs ?? standard;
    require(
        used.length == standard.length && standard.keys.every(used.containsKey),
        'Enter actual consumption for each material.',
        'مصرف واقعی هر ماده را وارد کنید.');
    final varied = standard.entries.any((e) => used[e.key] != e.value);
    require(
        !varied || reason.trim().isNotEmpty,
        'Explain the material variance.',
        'دلیل اختلاف مصرف مواد را وارد کنید.');
    for (final e in used.entries) {
      item(e.key).validateQty(e.value);
      require(
          available(e.key, site, date) >= e.value,
          'Insufficient material: ${item(e.key).name}',
          'مادهٔ کافی نیست: ${item(e.key).name}');
    }
    final ref = next('BT');
    int? cost = 0;
    for (final e in used.entries) {
      final v = _consume(e.key, site, e.value, date, StockFlow.consumption, ref,
          '', formulaId);
      cost = cost == null || v == null ? null : cost + v;
    }
    _move(
      f.output,
      site,
      lot,
      actual,
      cost == null ? null : portion(cost, 1000, actual),
      expiry,
      StockFlow.production,
      ref,
      reason,
      date,
    );
    rows('batches').add({
      'id': ref,
      'formula': formulaId,
      'standardInputs': standard,
      'actualInputs': Map<String, int>.of(used),
      'expected': expected,
      'actual': actual,
      'site': site,
      'date': stamp(date),
      'reason': reason,
    });
    return ref;
  }
}
