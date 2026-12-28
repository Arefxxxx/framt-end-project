part of 'business.dart';

// The first demo stored names on documents and receipts. Derive the same key
// on both sides when reading those records; never rewrite a posted snapshot.
String legacyPartyKey(String name, bool supplier) => name.isEmpty
    ? ''
    : '${supplier ? 'supplier' : 'customer'}:${normalize(name)}';

class Contact extends LocalRecord {
  Contact(super.j);
  @override
  String get id => j['id'] ?? legacyPartyKey(name, supplier);
  String get name => j['name'];
  bool get supplier => j['supplier'];
  bool get active => j['active'] != false;
  String get phone => j['phone'] ?? '';
  String get email => j['email'] ?? '';
  String get note => j['note'] ?? '';
  String get identifier => phone.isNotEmpty ? phone : email.isNotEmpty ? email : id;
}

class Warehouse {
  final String key, name, note;
  final bool active;
  const Warehouse(this.key, this.name, this.note, this.active);
}

extension Directories on Book {
  List<Contact> get contacts => rows('contacts').map(Contact.new).toList();
  Map<String, String> partyOptions(bool supplier) => {
        for (final p in contacts.where((p) => p.supplier == supplier && p.active))
          p.id: contacts.where((x) => x.supplier == supplier &&
              x.active && normalize(x.name) == normalize(p.name)).length > 1
              ? '${p.name} · ${p.identifier}' : p.name,
      };
  Contact? contact(String id) => contacts.where((p) => p.id == id).firstOrNull;
  String resolveParty(String name, bool supplier, {String? id}) {
    if (id != null && id.isNotEmpty) {
      final p = contact(id);
      require(p != null && p.active && p.supplier == supplier,
          'Select an active contact of the correct type.', 'یک مخاطب فعال از نوع درست انتخاب کنید.');
      return id;
    }
    if (name.isEmpty) return '';
    final matches = contacts.where((p) => p.supplier == supplier && normalize(p.name) == normalize(name));
    require(matches.length <= 1 && matches.firstOrNull?.active != false,
        'Select a specific active contact.', 'مخاطب فعال مشخصی انتخاب کنید.');
    return matches.firstOrNull?.id ?? legacyPartyKey(name, supplier);
  }
  String saveContact({String? id, required bool supplier, required String name,
      String phone = '', String email = '', String note = ''}) {
    check(supplier ? Ability.purchase : Ability.sale);
    nameCheck(name);
    require(email.trim().isEmpty || RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim()),
        'Check the email address.', 'نشانی ایمیل را بررسی کنید.');
    require(phone.trim().length <= 64 && note.trim().length <= 500,
        'Keep phone numbers under 65 characters and notes within 500.',
        'تلفن حداکثر ۶۴ نویسه و یادداشت حداکثر ۵۰۰ نویسه باشد.');
    final old = id == null ? null : contact(id);
    require(id == null || (old != null && old.supplier == supplier && old.active),
        'This contact is no longer editable.', 'این مخاطب دیگر قابل ویرایش نیست.');
    final key = old?.id ?? next('CP');
    final values = <String, dynamic>{'id': key, 'name': name.trim(), 'supplier': supplier,
      'phone': phone.trim(), 'email': email.trim(), 'note': note.trim(), 'active': true};
    if (old == null) { rows('contacts').add(values); } else { old.j.addAll(values); }
    return key;
  }
  bool contactUsed(Contact p) => docs.any((d) => d.partyId == p.id) ||
      moves.any((m) => m.supplierId == p.id);
  void changeContactStatus(String id) {
    final p = contact(id);
    require(p != null, 'Contact not found.', 'مخاطب یافت نشد.');
    check(p!.supplier ? Ability.purchase : Ability.sale);
    if (!p.active) { p.j['active'] = true; return; }
    final kind = p.supplier ? DocKind.purchase : DocKind.sale;
    final usedInDraft = (data['drafts'] as Json).entries.any((e) =>
        e.value['partyId'] == id || (e.key.endsWith('/${kind.name}') &&
            e.value['partyId'] == null && legacyPartyKey(e.value['party'] ?? '', p.supplier) == id));
    require(!usedInDraft && !docs.where((d) => d.partyId == id && !d.voided).any((d) =>
        d.due != 0 || (p.supplier && d.lines.any((l) => unreceived(d, l) > 0))) &&
        !moves.any((m) => m.supplierId == id && m.flow == StockFlow.receive && unmatched(m) > 0),
        'Resolve open balances, deliveries and drafts before removing this contact.',
        'ابتدا مانده‌ها، تحویل‌های باز و پیش‌نویس‌های مرتبط را تعیین تکلیف کنید.');
    if (contactUsed(p)) { p.j['active'] = false; } else { rows('contacts').remove(p.j); }
  }

  List<Warehouse> get warehouses {
    final meta = data['siteInfo'] as Json? ?? {};
    return [for (final key in strings('sites')) Warehouse(key,
        meta[key]?['name'] ?? key, meta[key]?['note'] ?? '', meta[key]?['active'] != false)];
  }
  String siteLabel(String key) => (data['siteInfo'] as Json?)?[key]?['name'] ?? key;
  Map<String, String> get siteOptions => {for (final s in sites) s: siteLabel(s)};
  String saveWarehouse({String? key, required String name, String note = '', bool makeDefault = false}) {
    check(Ability.stock);
    require(stock, 'Enable inventory first.', 'ابتدا مدیریت انبار را فعال کنید.');
    nameCheck(name);
    require(note.trim().length <= 300, 'Use a note of at most 300 characters.', 'یادداشت حداکثر ۳۰۰ نویسه باشد.');
    final all = warehouses;
    require(key == null || all.any((w) => w.key == key && w.active),
        'Select an active warehouse.', 'یک انبار فعال انتخاب کنید.');
    require(!all.any((w) => w.key != key && normalize(w.name) == normalize(name)),
        'A warehouse with this name already exists. Check archived locations too.',
        'این نام انبار موجود است. انبارهای بایگانی را نیز بررسی کنید.');
    final id = key ?? (all.any((w) => w.key == name.trim()) ? next('WH') : name.trim());
    if (key == null) (data['sites'] as List).add(id);
    (data.putIfAbsent('siteInfo', () => <String, dynamic>{}) as Json)[id] =
        {'name': name.trim(), 'note': note.trim(), 'active': true};
    if (makeDefault || all.isEmpty) data['defaultSite'] = id;
    return id;
  }
  void setWarehouseActive(String key, bool active) {
    check(Ability.stock);
    final place = warehouses.where((w) => w.key == key).firstOrNull;
    require(place != null, 'Warehouse not found.', 'انبار یافت نشد.');
    if (!active) {
      require(sites.firstOrNull != key, 'Choose another default warehouse first.', 'ابتدا انبار پیش‌فرض دیگری انتخاب کنید.');
      require(!balances().any((lot) => lot.site == key) &&
          !docs.any((d) => d.kind == DocKind.purchase && d.site == key && d.lines.any((l) => unreceived(d, l) > 0)) &&
          !(data['drafts'] as Json).values.any((v) => v['site'] == key || v['to'] == key),
          'This location still has stock, outstanding receipts or a draft.',
          'این انبار هنوز موجودی، رسید باز یا پیش‌نویس دارد.');
    }
    (data.putIfAbsent('siteInfo', () => <String, dynamic>{}) as Json)[key] =
        {'name': place!.name, 'note': place.note, 'active': active};
  }
}
