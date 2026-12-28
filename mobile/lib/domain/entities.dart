part of 'business.dart';

abstract class LocalRecord {
  final Json j;
  LocalRecord(this.j);
  String get id => j['id'] as String;
}

class Member extends LocalRecord {
  Member(super.j);
  String get name => j['name'];
  String get email => j['email'];
  bool get active => j['active'];
  Role get role => Role.values.byName(j['role']);
}

class Item extends LocalRecord {
  Item(super.j);
  String get name => j['name'];
  String get sku => j['sku'];
  String get barcode => j['barcode'];
  String get unit => j['unit'];
  String get category => j['category'];
  int get price => j['price'];
  int? get cost => j['cost'];
  bool get active => j['active'];
  bool get sellable => j['sellable'];
  bool get purchasable => j['purchasable'];
  bool get fractional => j['fractional'];
  bool get tracked => j['tracked'];
  ItemKind get kind => ItemKind.values.byName(j['kind']);
  bool get physical => kind != ItemKind.service;
  String? get image => j['image'];
  int? threshold(String site) => (j['thresholds'] as Json)[site];
  void validateQty(int qty, {bool zero = false}) => require(
        (zero ? qty >= 0 : qty > 0) && (fractional || qty % 1000 == 0),
        'Check the quantity and unit for $name.',
        'مقدار و واحد $name را بررسی کنید.',
      );
}

class Move extends LocalRecord {
  Move(super.j);
  DateTime get date => DateTime.parse(j['date']);
  String get item => j['item'];
  String get site => j['site'];
  String get lot => j['lot'];
  int get qty => j['qty'];
  int? get unitCost => j['cost'];
  DateTime? get expiry =>
      j['expiry'] == null ? null : DateTime.parse(j['expiry']);
  String get ref => j['ref'];
  String get reason => j['reason'];
  String get actor => j['actor'];
  StockFlow get flow => StockFlow.values.byName(j['flow']);
  String get supplier => j['supplier'] ?? '';
  String get supplierId => j['supplierId'] ?? legacyPartyKey(supplier, true);
  String get postedSite => j['siteName'] ?? site;
  String get line => j['line'] ?? '';
}

class Balance {
  final String item, site, lot;
  final DateTime? expiry;
  int qty = 0;
  int? cost;
  Balance(this.item, this.site, this.lot, this.expiry);
  bool expired(DateTime now) =>
      expiry != null && day(expiry!).isBefore(day(now));
}

class Formula extends LocalRecord {
  Formula(super.j);
  String get output => j['output'];
  int get yieldQty => j['yield'];
  bool get atSale => j['atSale'];
  bool get active => j['active'];
  int get version => j['version'];
  Map<String, int> get inputs => Map<String, int>.from(j['inputs']);
}

class DocLine extends LocalRecord {
  DocLine(super.j);
  String get item => j['item'];
  String get name => j['name'];
  String get unit => j['unit'];
  int get qty => j['qty'];
  int get price => j['price'];
  int get discount => j['discount'];
  int get taxRate => j['taxRate'];
  int? get cost => j['cost'];
  bool get physical => j['physical'];
  bool get atSale => j['atSale'];
  int get base => portion(price, qty, 1000);
  int get net => base - discount;
  int get tax => portion(net, taxRate, 10000);
  int get total => net + tax;
}

class Doc extends LocalRecord {
  Doc(super.j);
  DocKind get kind => DocKind.values.byName(j['kind']);
  DateTime get date => DateTime.parse(j['date']);
  String get party => j['party'];
  String get partyId => j['partyId'] ?? legacyPartyKey(party, kind == DocKind.purchase);
  String get postedSite => j['siteName'] ?? site;
  String get site => j['site'];
  String get author => j['author'];
  String get note => j['note'];
  String get category => j['category'];
  String get external => j['external'];
  bool get voided => j['voided'] == true;
  List<DocLine> get lines =>
      (j['lines'] as List).cast<Json>().map(DocLine.new).toList();
  List<Json> get payments => (j['payments'] as List).cast<Json>();
  List<Json> get credits => (j['credits'] as List).cast<Json>();
  int get net => sum(lines.map((l) => l.net));
  int get tax => sum(lines.map((l) => l.tax));
  int get total => net + tax;
  int get credited =>
      sum(credits.map((c) => (c['net'] as int) + (c['tax'] as int)));
  int get paid => sum(payments.map((p) => p['amount'] as int));
  int get due => total - credited - paid;
  int creditQty(String line, {String? mode}) => sum(
        credits
            .where(
                (c) => c['line'] == line && (mode == null || c['mode'] == mode))
            .map((c) => c['qty'] as int),
      );
}

class TradeLine {
  final String item;
  final int qty, price, discount, taxRate;
  final String lot;
  final DateTime? expiry;
  const TradeLine(
    this.item,
    this.qty,
    this.price, {
    this.discount = 0,
    this.taxRate = 0,
    this.lot = '',
    this.expiry,
  });
  Json toJson() => {
        'item': item,
        'qty': qty,
        'price': price,
        'discount': discount,
        'taxRate': taxRate,
        'lot': lot,
        'expiry': expiry?.toIso8601String(),
      };
  factory TradeLine.fromJson(Json j) => TradeLine(
        j['item'],
        j['qty'],
        j['price'],
        discount: j['discount'],
        taxRate: j['taxRate'],
        lot: j['lot'] ?? '',
        expiry: j['expiry'] == null ? null : DateTime.parse(j['expiry']),
      );
}
