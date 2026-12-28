import 'dart:convert';
import 'dart:math' as math;

part 'entities.dart';
part 'directory.dart';
part 'inventory.dart';
part 'trade.dart';
part 'analytics.dart';
part 'fixtures.dart';

typedef Json = Map<String, dynamic>;
Json copyJson(Json value) => jsonDecode(jsonEncode(value)) as Json;
DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);
int calendarDistance(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day)
        .difference(DateTime.utc(a.year, a.month, a.day))
        .inDays;
DateTime businessClock(DateTime instant, String zone) {
  if (zone == 'device') return instant;
  final wall =
      instant.toUtc().add(Duration(minutes: zone == 'tehran' ? 210 : 0));
  return DateTime(wall.year, wall.month, wall.day, wall.hour, wall.minute);
}

int reportingWeekStart(Object? value, String calendar) =>
    value is int && value >= 1 && value <= 7
        ? value
        : calendar == 'jalali'
            ? DateTime.saturday
            : DateTime.monday;
DateTime firstWeek(DateTime date, int weekday) => DateTime(
    date.year, date.month, date.day - (date.weekday - weekday + 7) % 7);
String stamp(DateTime d) => d.toIso8601String();
int portion(int value, int count, int whole) {
  if (whole <= 0) throw ArgumentError.value(whole, 'whole');
  final numerator = BigInt.from(value) * BigInt.from(count);
  final divisor = BigInt.from(whole);
  final magnitude = (numerator.abs() + (divisor >> 1)) ~/ divisor;
  if (!magnitude.isValidInt || magnitude > BigInt.from(9007199254740991)) {
    throw const RuleError('Amount is outside the supported range.',
        'مبلغ خارج از محدودهٔ مجاز است.');
  }
  return numerator.isNegative ? -magnitude.toInt() : magnitude.toInt();
}

int sum(Iterable<int> values) => values.fold(0, (a, b) => a + b);
String normalize(String s) => s
        .trim()
        .toLowerCase()
        .replaceAll('ي', 'ی')
        .replaceAll('ك', 'ک')
        .replaceAll('\u200c', '')
        .replaceAllMapped(RegExp('[۰-۹٠-٩]'), (m) {
      final n = m[0]!.codeUnitAt(0);
      return '${n >= 0x6f0 ? n - 0x6f0 : n - 0x660}';
    });

class RuleError implements Exception {
  final String en, fa;
  const RuleError(this.en, this.fa);
  @override
  String toString() => en;
}

void require(bool ok, String en, String fa) {
  if (!ok) throw RuleError(en, fa);
}

void nameCheck(String s) => require(
      s.trim().isNotEmpty && s.trim().length <= 100,
      'Use a name between 1 and 100 characters.',
      'نام باید بین ۱ تا ۱۰۰ نویسه باشد.',
    );

enum Role { owner, manager, accountant, inventory, sales }

enum Ability {
  catalog,
  stock,
  sale,
  purchase,
  expense,
  settle,
  returns,
  team,
  business,
  personal,
}

extension Access on Role {
  bool allows(Ability a) =>
      this == Role.owner ||
      a == Ability.personal ||
      switch (this) {
        Role.manager => a != Ability.team && a != Ability.business,
        Role.accountant => {Ability.expense, Ability.settle}.contains(a),
        Role.inventory => {Ability.catalog, Ability.stock}.contains(a),
        Role.sales => a == Ability.sale,
        _ => false,
      };
  bool get financial =>
      this == Role.owner || this == Role.manager || this == Role.accountant;
}

enum ItemKind { goods, raw, finished, service }

enum DocKind { sale, purchase, expense }

enum StockFlow {
  opening,
  receive,
  transfer,
  count,
  issue,
  sale,
  production,
  consumption,
  returned,
}

class Book {
  final Json data;
  Book(this.data);
  factory Book.empty({
    required String id,
    required String name,
    required String owner,
    required String email,
    required String currency,
    required bool stock,
    required bool recipes,
    required String type,
    String warehouse = 'Main',
  }) {
    return Book({
      'id': id,
      'name': name,
      'type': type,
      'currency': currency,
      'stock': stock,
      'recipes': stock && recipes,
      'seq': 0,
      'ops': <String>[],
      'sites': <String>[if (stock) warehouse],
      'categories': <String>[],
      'expenseCategories': <String>['General'],
      'items': <Json>[],
      'moves': <Json>[],
      'docs': <Json>[],
      'links': <Json>[],
      'formulas': <Json>[],
      'batches': <Json>[],
      'contacts': <Json>[],
      'members': <Json>[
        {
          'id': 'm0',
          'name': owner,
          'email': email,
          'role': 'owner',
          'active': true,
        },
      ],
      'member': 'm0',
      'prefs': <String, dynamic>{},
      'drafts': <String, dynamic>{},
    });
  }
  Json get drafts => data['drafts'] as Json;
  String _taskKey(String task) => '${actor.id}/$task';
  Json? taskDraft(String task) => drafts[_taskKey(task)] as Json?;
  void saveTaskDraft(String task, Json draft) => drafts[_taskKey(task)] = draft;
  void clearTaskDraft(String task) => drafts.remove(_taskKey(task));
  String get id => data['id'];
  String get name => data['name'];
  String get currency => data['currency'];
  int get weekStart =>
      reportingWeekStart(data['weekStart'], data['calendar'] ?? 'gregorian');
  int get precision => currency == 'JPY' ? 0 : 2;
  bool get stock => data['stock'];
  bool get recipes => data['recipes'];
  bool get sample => id == 'sample';
  List<String> strings(String key) => List<String>.from(data[key] as List);
  List<Json> rows(String key) => (data[key] as List).cast<Json>();
  List<String> get sites {
    final active = warehouses.where((w) => w.active).map((w) => w.key).toList();
    final preferred = data['defaultSite'];
    if (preferred is String && active.remove(preferred)) active.insert(0, preferred);
    return active;
  }
  List<Item> get items => rows('items').map(Item.new).toList();
  List<Move> get moves => rows('moves').map(Move.new).toList();
  List<Doc> get docs => rows('docs').map(Doc.new).toList();
  List<Formula> get formulas => rows('formulas').map(Formula.new).toList();
  List<Member> get members => rows('members').map(Member.new).toList();
  Member get actor =>
      members.firstWhere((m) => m.id == data['member'] && m.active);
  Json get prefs =>
      (data['prefs'] as Json).putIfAbsent(actor.id, () => <String, dynamic>{})
          as Json;
  Item item(String id) => items.firstWhere((p) => p.id == id);
  Doc doc(String id) => docs.firstWhere((p) => p.id == id);
  Formula? recipeFor(String id) =>
      formulas.where((r) => r.output == id && r.active).firstOrNull;
  String next(String prefix) {
    final i = (data['seq'] as int) + 1;
    data['seq'] = i;
    return '$prefix-${i.toString().padLeft(4, '0')}';
  }

  void check(Ability a) => require(
        actor.role.allows(a),
        'Your demo role cannot perform this action.',
        'نقش فعلی اجازهٔ این کار را ندارد.',
      );
  void addSite(String name) { saveWarehouse(name: name); }

  String saveItem({
    String? id,
    required String name,
    required String sku,
    required String barcode,
    required ItemKind kind,
    required String unit,
    required bool fractional,
    required bool sellable,
    required bool purchasable,
    required bool tracked,
    required int price,
    int? cost,
    required String category,
    String? image,
  }) {
    check(Ability.catalog);
    nameCheck(name);
    nameCheck(unit);
    require(
      price >= 0 && (cost == null || cost >= 0),
      'Prices cannot be negative.',
      'قیمت نمی‌تواند منفی باشد.',
    );
    require(
      !items.any(
        (p) =>
            p.id != id &&
            ((sku.isNotEmpty && normalize(p.sku) == normalize(sku)) ||
                (barcode.isNotEmpty &&
                    normalize(p.barcode) == normalize(barcode))),
      ),
      'SKU or barcode is already in use.',
      'شناسه یا بارکد تکراری است.',
    );
    final old = id == null ? null : item(id);
    final used = id != null && referenced(id);
    require(
      !used ||
          (kind == old!.kind &&
              unit == old.unit &&
              tracked == old.tracked &&
              fractional == old.fractional),
      'Type, unit and lot policy are locked after use.',
      'نوع، واحد و سیاست سری ساخت پس از استفاده ثابت است.',
    );
    final row = <String, dynamic>{
      'id': id ?? next('IT'),
      'name': name.trim(),
      'sku': sku.trim(),
      'barcode': barcode.trim(),
      'kind': kind.name,
      'unit': unit.trim(),
      'fractional': fractional,
      'sellable': sellable,
      'purchasable': purchasable,
      'tracked': kind != ItemKind.service && tracked,
      'price': price,
      'cost': cost,
      'category': category,
      'image': image,
      'active': old?.active ?? true,
      'thresholds': old?.j['thresholds'] ?? <String, dynamic>{},
    };
    if (old == null) {
      rows('items').add(row);
    } else {
      old.j.addAll(row);
    }
    return row['id'] as String;
  }

  bool referenced(String id) =>
      moves.any((m) => m.item == id) ||
      docs.any((d) => d.lines.any((l) => l.item == id)) ||
      formulas.any((f) => f.output == id || f.inputs.containsKey(id)) ||
      ((data['alerts'] ?? []) as List).any((r) => r['item'] == id) ||
      (data['drafts'] as Json)
          .values
          .any((draft) => ((draft['lines'] as List?) ?? const []).any((l) => l['item'] == id));
  void retire(String id) {
    check(Ability.catalog);
    final p = item(id);
    if (!p.active) {
      p.j['active'] = true;
      return;
    }
    if (!referenced(id)) {
      rows('items').removeWhere((r) => r['id'] == id);
      return;
    }
    require(
      !balances().any((b) => b.item == id && b.qty != 0) &&
          !formulas.any(
            (f) => f.active && (f.output == id || f.inputs.containsKey(id)),
          ),
      'Clear stock and active formulas before archiving.',
      'پیش از بایگانی موجودی و فرمول فعال را بررسی کنید.',
    );
    p.j['active'] = false;
  }
}
