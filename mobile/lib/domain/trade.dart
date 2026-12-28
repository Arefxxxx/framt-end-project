part of 'business.dart';

extension TradeOperations on Book {
  List<Doc> visibleDocs(DocKind type) => docs
      .where(
        (d) =>
            d.kind == type &&
            (actor.role.financial ||
                (actor.role == Role.inventory &&
                    stock &&
                    type == DocKind.purchase &&
                    d.lines.any((l) => l.physical)) ||
                (actor.role == Role.sales &&
                    type == DocKind.sale &&
                    d.author == actor.id)),
      )
      .toList();
  int received(String line) => sum(
        rows('links')
            .where((l) => l['line'] == line)
            .map((l) => l['qty'] as int),
      );
  int unreceived(Doc d, DocLine l) => l.physical
      ? l.qty - received(l.id) - d.creditQty(l.id, mode: 'cancel')
      : 0;
  int unmatched(Move m) =>
      m.qty -
      sum(
        rows(
          'links',
        ).where((l) => l['move'] == m.id).map((l) => l['qty'] as int),
      );
  List<Move> matchable(Doc d, DocLine l) => moves
      .where(
        (m) =>
            m.flow == StockFlow.receive &&
            m.supplierId == d.partyId &&
            m.item == l.item &&
            unmatched(m) > 0,
      )
      .toList();
  void linkReceipt(Doc d, DocLine l, Move m, int qty) {
    check(Ability.stock);
    require(
      d.kind == DocKind.purchase &&
          l.physical &&
          m.flow == StockFlow.receive &&
          m.item == l.item &&
          m.supplierId == d.partyId &&
          qty > 0 &&
          qty <= unmatched(m) &&
          qty <= unreceived(d, l),
      'The receipt does not match the outstanding bill quantity.',
      'رسید با مقدار باقیماندهٔ فاکتور مطابقت ندارد.',
    );
    item(l.item).validateQty(qty);
    rows('links').add({'doc': d.id, 'line': l.id, 'move': m.id, 'qty': qty});
  }

  void fulfill(
    Doc d,
    DocLine l,
    String site,
    int qty,
    DateTime date, {
    String lot = '',
    DateTime? expiry,
    String? existing,
  }) {
    check(Ability.stock);
    require(
      qty > 0 && qty <= unreceived(d, l),
      'Quantity exceeds the amount still to receive.',
      'مقدار بیشتر از باقیماندهٔ دریافت است.',
    );
    if (existing != null) {
      linkReceipt(d, l, moves.firstWhere((m) => m.id == existing), qty);
      return;
    }
    final move = receive(
      l.item,
      site,
      qty,
      date,
      supplier: d.party,
      supplierId: d.partyId,
      reason: d.id,
      lot: lot,
      expiry: expiry,
      cost: portion(l.net, 1000, l.qty),
      line: l.id,
    );
    linkReceipt(d, l, move, qty);
  }

  String delivery(Doc d) {
    final lines = d.lines.where((l) => l.physical);
    if (lines.isEmpty) return 'na';
    final left = sum(lines.map((l) => unreceived(d, l)));
    final done = sum(lines.map((l) => received(l.id)));
    if (left == 0)
      return lines.any((l) => d.creditQty(l.id, mode: 'cancel') > 0)
          ? 'closed'
          : 'received';
    return done == 0 ? 'waiting' : 'partial';
  }

  Doc post({
    required DocKind kind,
    required String party,
    String? contactId,
    required List<TradeLine> entry,
    required String site,
    required int paid,
    required String method,
    required DateTime date,
    String note = '',
    String external = '',
    bool receiveNow = false,
  }) {
    require(
      kind != DocKind.expense,
      'Use expense entry.',
      'از فرم هزینه استفاده کنید.',
    );
    final sale = kind == DocKind.sale;
    check(sale ? Ability.sale : Ability.purchase);
    final partyId = resolveParty(party, !sale, id: contactId);
    final snapshot = contact(partyId)?.name ?? party.trim();
    require(
      entry.isNotEmpty,
      'Add at least one line.',
      'حداقل یک ردیف وارد کنید.',
    );
    require(
      sale || snapshot.isNotEmpty,
      'Choose a supplier.',
      'تأمین‌کننده را انتخاب کنید.',
    );
    require(
      sale ||
          external.trim().isEmpty ||
          !docs.any(
            (d) =>
                d.kind == kind &&
                d.partyId == partyId &&
                normalize(d.external) == normalize(external),
          ),
      'Supplier invoice reference already exists.',
      'شمارهٔ فاکتور تأمین‌کننده تکراری است.',
    );
    final ref = next(sale ? 'SL' : 'BL');
    final draft = <Json>[];
    final doc = Doc({
      'id': ref,
      'kind': kind.name,
      'party': snapshot,
      'partyId': partyId,
      'siteName': siteLabel(site),
      'site': site,
      'author': actor.id,
      'note': note,
      'external': external.trim(),
      'category': '',
      'date': stamp(date),
      'lines': draft,
      'credits': <Json>[],
      'payments': <Json>[],
    });
    for (final e in entry) {
      final p = item(e.item);
      p.validateQty(e.qty);
      require(
        p.active && (sale ? p.sellable : p.purchasable),
        'Item is not eligible for this document.',
        'کالا برای این سند مجاز نیست.',
      );
      final formula = recipeFor(p.id);
      final atSale = formula?.atSale ?? false;
      require(
        sale || !atSale,
        'Made-to-order output cannot be purchased.',
        'محصول سفارشی قابل خرید نیست.',
      );
      final line = DocLine({
        'id': next('LN'),
        'item': p.id,
        'name': p.name,
        'unit': p.unit,
        'qty': e.qty,
        'price': e.price,
        'discount': e.discount,
        'taxRate': e.taxRate,
        'physical': p.physical,
        'atSale': atSale,
        'cost': null,
        'recipe': formula?.id,
      });
      require(
        e.price >= 0 &&
            e.discount >= 0 &&
            e.discount <= line.base &&
            e.taxRate >= 0 &&
            e.taxRate <= 10000,
        'Check price, discount and tax.',
        'قیمت، تخفیف و مالیات را بررسی کنید.',
      );
      if (sale) {
        int? cost;
        if (!p.physical) {
          cost = p.cost == null ? null : portion(p.cost!, e.qty, 1000);
        } else if (atSale) {
          require(recipes, 'Production is not active.', 'تولید فعال نیست.');
          cost = 0;
          for (final component in formula!.inputs.entries) {
            final scaled = component.value * e.qty;
            require(
              scaled % formula.yieldQty == 0,
              'This portion cannot be expressed in material units.',
              'این مقدار با دقت واحد مواد سازگار نیست.',
            );
            final v = _consume(
              component.key,
              site,
              scaled ~/ formula.yieldQty,
              date,
              StockFlow.consumption,
              ref,
              formula.id,
              line.id,
            );
            cost = cost == null || v == null ? null : cost + v;
          }
        } else {
          cost = _consume(
            p.id,
            site,
            e.qty,
            date,
            StockFlow.sale,
            ref,
            '',
            line.id,
            specific: e.lot.isEmpty ? null : e.lot,
          );
        }
        line.j['cost'] = cost;
      }
      draft.add(line.j);
      if (!sale && receiveNow && p.physical)
        fulfill(doc, line, site, e.qty, date, lot: e.lot, expiry: e.expiry);
    }
    require(
      paid >= 0 && paid <= doc.total,
      'Payment cannot exceed the total.',
      'پرداخت نباید بیشتر از جمع باشد.',
    );
    require(
      !sale || paid == doc.total || snapshot.isNotEmpty,
      'Choose a customer for a sale on credit.',
      'برای فروش نسیه مشتری انتخاب کنید.',
    );
    if (paid > 0) _payment(doc, paid, method, date);
    rows('docs').add(doc.j);
    return doc;
  }

  Doc expense(
    String category,
    String note,
    int amount,
    int paid,
    String method,
    DateTime date,
  ) {
    check(Ability.expense);
    require(
      amount > 0 && paid >= 0 && paid <= amount,
      'Check expense and paid amounts.',
      'مبلغ هزینه و پرداخت را بررسی کنید.',
    );
    require(
      strings('expenseCategories').contains(category),
      'Select an expense category.',
      'گروه هزینه انتخاب کنید.',
    );
    nameCheck(note);
    final d = Doc({
      'id': next('EX'),
      'kind': 'expense',
      'date': stamp(date),
      'party': '',
      'category': category,
      'site': '',
      'external': '',
      'author': actor.id,
      'note': note,
      'lines': [
        {
          'id': next('LN'),
          'item': '',
          'name': note,
          'unit': '',
          'qty': 1000,
          'price': amount,
          'discount': 0,
          'taxRate': 0,
          'physical': false,
          'atSale': false,
          'cost': null,
        },
      ],
      'credits': <Json>[],
      'payments': <Json>[],
    });
    if (paid > 0) _payment(d, paid, method, date);
    rows('docs').add(d.j);
    return d;
  }

  void _payment(
    Doc d,
    int amount,
    String method,
    DateTime date, {
    String reversal = '',
  }) {
    require(
      method.trim().isNotEmpty,
      'Select a payment method.',
      'روش پرداخت را انتخاب کنید.',
    );
    d.payments.add({
      'id': next('PM'),
      'amount': amount,
      'method': method,
      'date': stamp(date),
      'actor': actor.name,
      'reversal': reversal,
    });
  }

  void settle(
    Doc d,
    int amount,
    String method,
    DateTime date, {
    bool refund = false,
  }) {
    check(Ability.settle);
    require(
      !d.voided && amount > 0 && amount <= (refund ? -d.due : d.due),
      'Amount exceeds the open balance.',
      'مبلغ از مانده بیشتر است.',
    );
    _payment(d, refund ? -amount : amount, method, date);
  }

  void reversePayment(Doc d, Json p, String reason, DateTime date) {
    check(Ability.settle);
    nameCheck(reason);
    require(
      !d.voided &&
          (p['reversal'] ?? '') == '' &&
          !d.payments.any((x) => x['reversal'] == p['id']),
      'This payment has already been corrected.',
      'این پرداخت قبلاً اصلاح شده است.',
    );
    _payment(d, -(p['amount'] as int), p['method'], date, reversal: p['id']);
    d.payments.last['reason'] = reason;
  }

  void credit(
    Doc d,
    DocLine l,
    int qty,
    String mode,
    String reason,
    DateTime date, {
    String? lot,
    String? warehouse,
  }) {
    check(Ability.returns);
    nameCheck(reason);
    final p = item(l.item);
    p.validateQty(qty);
    final old = d.creditQty(l.id);
    require(
      qty <= l.qty - old,
      'Return exceeds the remaining original quantity.',
      'مقدار مرجوعی بیش از مقدار مجاز است.',
    );
    final ref = next('CR');
    int? restored = 0;
    if (d.kind == DocKind.purchase) {
      if (mode == 'cancel') {
        require(
          !l.physical || qty <= unreceived(d, l),
          'Only unreceived units can be credited without a movement.',
          'فقط مقدار دریافت‌نشده بدون گردش قابل برگشت است.',
        );
      } else {
        require(
          mode == 'supplier' &&
              l.physical &&
              qty <= received(l.id) - d.creditQty(l.id, mode: 'supplier'),
          'Only received goods can leave stock.',
          'فقط کالای دریافت‌شده قابل برگشت است.',
        );
        // Only lots evidenced by receipts matched to this invoice line may leave.
        final entitlement = <String, int>{};
        for (final link in rows('links').where((x) => x['line'] == l.id)) {
          final original = moves.firstWhere((m) => m.id == link['move']);
          entitlement.update(original.lot, (q) => q + (link['qty'] as int),
              ifAbsent: () => link['qty'] as int);
        }
        for (final m in moves.where((m) =>
            m.line == l.id && m.flow == StockFlow.returned && m.qty < 0)) {
          entitlement.update(m.lot, (q) => q + m.qty, ifAbsent: () => 0);
        }
        final site = warehouse ?? d.site;
        var left = qty;
        for (final balance in eligible(l.item, site, date, expired: true)) {
          if (lot != null && balance.lot != lot) continue;
          final take = math.min(
              left, math.min(balance.qty, entitlement[balance.lot] ?? 0));
          if (take <= 0) continue;
          _consume(
              l.item, site, take, date, StockFlow.returned, ref, reason, l.id,
              specific: balance.lot, allowExpired: true);
          left -= take;
          if (left == 0) break;
        }
        require(
            left == 0,
            'The original received lots are not available at this location.',
            'سری‌های دریافت‌شدهٔ این فاکتور در این انبار موجود نیستند.');
      }
    } else {
      require(
        d.kind == DocKind.sale && (mode == 'restock' || mode == 'discard'),
        'Choose a return disposition.',
        'نوع مرجوعی را انتخاب کنید.',
      );
      if (mode == 'restock') {
        require(
          l.physical && !l.atSale,
          'This line cannot be restocked.',
          'این ردیف قابل بازگشت به انبار نیست.',
        );
        var skip = old;
        var left = qty;
        for (final m in moves.where(
          (m) => m.ref == d.id && m.line == l.id && m.flow == StockFlow.sale,
        )) {
          final size = -m.qty;
          if (skip >= size) {
            skip -= size;
            continue;
          }
          final start = skip;
          final take = math.min(left, size - start);
          skip = 0;
          require(
            m.expiry == null || !day(m.expiry!).isBefore(day(date)),
            'Expired goods cannot be returned to sellable stock.',
            'کالای منقضی قابل بازگشت به موجودی فروش نیست.',
          );
          _move(
            p.id,
            m.site,
            m.lot,
            take,
            m.unitCost,
            m.expiry,
            StockFlow.returned,
            ref,
            reason,
            date,
            line: l.id,
          );
          restored = restored == null || m.unitCost == null
              ? null
              : restored +
                  portion(m.unitCost!, start + take, 1000) -
                  portion(m.unitCost!, start, 1000);
          left -= take;
          if (left == 0) break;
        }
        require(
          left == 0,
          'Original movement not available.',
          'گردش اصلی در دسترس نیست.',
        );
      }
    }
    int slice(int value) =>
        portion(value, old + qty, l.qty) - portion(value, old, l.qty);
    d.credits.add({
      'id': ref,
      'date': stamp(date),
      'line': l.id,
      'qty': qty,
      'mode': mode,
      'reason': reason,
      'net': slice(l.net),
      'tax': slice(l.tax),
      'cost': restored,
    });
  }
}
