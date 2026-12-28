import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../core/format.dart';
import '../../domain/business.dart';
import '../../shared/layout.dart';
import '../../shared/ledger.dart';
import '../transactions/entry.dart';
import '../transactions/rows.dart';
import 'editor.dart';

bool _visible(Book book, bool supplier) => book.actor.role.financial ||
    (supplier ? book.actor.role == Role.inventory && book.stock : book.actor.role == Role.sales);

class Contacts extends StatefulWidget {
  final bool supplier;
  const Contacts(this.supplier, {super.key});
  @override
  State<Contacts> createState() => _ContactsState();
}

class _ContactsState extends State<Contacts> {
  bool archived = false;
  @override
  Widget build(BuildContext c) {
    final b = c.book, supplier = widget.supplier;
    final kind = supplier ? DocKind.purchase : DocKind.sale;
    final title = supplier ? c.t('Suppliers', 'تأمین‌کنندگان') : c.t('Customers', 'مشتریان');
    if (!_visible(b, supplier)) return Detail(title, Empty(c.t('Directory unavailable', 'فهرست در دسترس نیست'), ''));
    final docs = b.visibleDocs(kind);
    return Detail(title, WorkPage(title: title, eyebrow: c.t('OPERATIONS / DIRECTORY', 'عملیات / مخاطبان'),
      description: c.t('Find a contact and follow the documents behind the relationship.',
          'مخاطب را پیدا کنید و اسناد مربوط به همکاری را ببینید.'),
      actions: [if (b.actor.role.allows(docAbility(kind))) addAction(c.t('Add contact', 'افزودن مخاطب'), () async {
        final id = await editContact(c, supplier);
        if (id != null && c.mounted) await openPage(c, ContactDetails(id));
      })],
      children: [Wrap(spacing: 8, children: [for (final a in [false, true])
        ChoiceChip(label: Text(a ? c.t('Archived', 'بایگانی') : c.t('Active', 'فعال')),
            selected: archived == a, onSelected: (_) => setState(() => archived = a))]), const SizedBox(height: 12)],
      workbench: (bounded) => LedgerList(bounded: bounded,view: archived, label: title,
        valueLabel: c.t('Documents', 'اسناد'), contextLabel: c.t('Email', 'ایمیل'),
        inspectorLabel: c.t('Contact details', 'مشخصات مخاطب'), inspector: (id) => ContactDetails(id, embedded: true),
        empty: c.t('No contacts in this view.', 'مخاطبی در این نما نیست.'),
        rows: [for (final p in b.contacts.where((p) => p.supplier == supplier && p.active != archived))
          LedgerRow(id: p.id, title: p.name, meta: p.phone.isEmpty ? p.id : p.phone, extra: p.email,
            value: digits('${docs.where((d) => d.partyId == p.id).length}', c.fa),
            order: docs.where((d) => d.partyId == p.id).length, icon: Icons.person_outline,
            open: () => openPage(c, ContactDetails(p.id))) ]),
    ));
  }
}

class ContactDetails extends StatelessWidget {
  final String id;
  final bool embedded;
  const ContactDetails(this.id, {super.key, this.embedded = false});
  @override
  Widget build(BuildContext c) {
    final b = c.book, p = b.contact(id);
    if (p == null || !_visible(b, p.supplier)) return Detail(c.t('Contacts', 'مخاطبان'),
        Empty(c.t('Contact unavailable', 'مخاطب در دسترس نیست'), ''));
    final kind = p.supplier ? DocKind.purchase : DocKind.sale;
    final docs = b.visibleDocs(kind).where((d) => d.partyId == id).toList()..sort((a,b) => b.date.compareTo(a.date));
    final can = b.actor.role.allows(docAbility(kind));
    final used = b.contactUsed(p), money = b.actor.role != Role.inventory;
    final statusAction = !p.active ? c.t('Restore contact', 'بازیابی مخاطب') : used
        ? c.t('Archive contact', 'بایگانی مخاطب') : c.t('Delete unused contact', 'حذف مخاطب بدون استفاده');
    final body = WorkPage(title: p.name, eyebrow: p.supplier ? c.t('DIRECTORY / SUPPLIER', 'مخاطبان / تأمین‌کننده') : c.t('DIRECTORY / CUSTOMER', 'مخاطبان / مشتری'),
      description: p.note, actions: [if (can && p.active) ...[
        OutlinedButton(onPressed: () => editContact(c, p.supplier, id: id),child: Text(c.t('Edit contact', 'ویرایش مخاطب'))),
        addAction(p.supplier ? c.t('New supplier bill', 'فاکتور خرید جدید') : c.t('New sale', 'فروش جدید'),
            () => startDocument(c, kind, contactId: id))]],
      children: [Surface(child: Facts({c.t('Status', 'وضعیت'): p.active ? c.t('Active','فعال') : c.t('Archived','بایگانی'),
        c.t('Phone','تلفن'): p.phone.isEmpty ? c.t('Not provided','وارد نشده') : '\u2066${p.phone}\u2069',
        c.t('Email','ایمیل'): p.email.isEmpty ? c.t('Not provided','وارد نشده') : '\u2066${p.email}\u2069',
        if (money) c.t('Net balance · visible documents','ماندهٔ خالص · اسناد قابل مشاهده'): c.money(sum(docs.where((d) => !d.voided).map((d) => d.due))) })),
        const SizedBox(height: 18),SectionHead(c.t('Related documents','اسناد مرتبط')),const SizedBox(height: 8),
        LedgerList(label: c.t('Document', 'سند'), valueLabel: money ? c.t('Total','جمع') : c.t('Still to receive','ماندهٔ دریافت'),
            rows:[for(final d in docs) documentRow(c,d)],empty: c.t('No linked transactions.','سند مرتبطی ثبت نشده است.')),
        if(can) Align(alignment: AlignmentDirectional.centerStart, child: TextButton(onPressed: () async {
          if (!await confirm(c, '$statusAction · ${p.name}', used
              ? c.t('Posted documents retain their original contact name.', 'نام مخاطب روی اسناد قبلی حفظ می‌شود.')
              : c.t('This changes only this local directory entry.', 'فقط این مخاطب محلی تغییر می‌کند.'), action: statusAction) || !c.mounted) return;
          final ok=await runLocal(c, () => c.desk.edit(docAbility(kind), (b) => b.changeContactStatus(id)));
          if(ok && c.mounted && !embedded && c.book.contact(id)==null) Navigator.pop(c);
        },child: Text(statusAction))) ]);
    return embedded ? body : Detail(c.t('Contact details','مشخصات مخاطب'),body);
  }
}
