import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../domain/business.dart';
import '../../shared/forms.dart';
import '../../shared/layout.dart';

Future<String?> editContact(BuildContext context, bool supplier,
    {String? id, String initialName = ''}) async {
  final result = await openEditor<Object>(context,
      ContactEditor(supplier: supplier, id: id, initialName: initialName));
  return result is String ? result : null;
}

class ContactEditor extends StatefulWidget {
  final bool supplier;
  final String? id;
  final String initialName;
  const ContactEditor({super.key, required this.supplier, this.id, this.initialName = ''});
  @override
  State<ContactEditor> createState() => _ContactEditorState();
}

class _ContactEditorState extends State<ContactEditor> with Inputs<ContactEditor> {
  String? result;
  @override
  Widget build(BuildContext c) {
    final b = c.book, old = widget.id == null ? null : b.contact(widget.id!);
    final ability = widget.supplier ? Ability.purchase : Ability.sale;
    if (!b.actor.role.allows(ability) || (widget.id != null && old?.active != true)) {
      return Detail(c.t('Contact', 'مخاطب'), Empty(c.t('Contact unavailable', 'مخاطب در دسترس نیست'), ''));
    }
    final name = field('name', old?.name ?? widget.initialName);
    final similar = b.contacts.where((p) => p.id != widget.id && p.active &&
        p.supplier == widget.supplier && normalize(p.name) == normalize(name.text));
    return EditFrame(
      title: old != null ? c.t('Edit contact', 'ویرایش مخاطب') : widget.supplier
          ? c.t('New supplier', 'تأمین‌کننده جدید') : c.t('New customer', 'مشتری جدید'),
      subtitle: c.t('Contact details stay in this workspace. Posted invoices retain their original name.',
          'مشخصات مخاطب در همین فضای کاری می‌ماند. نام روی فاکتور ثبت‌شده تغییر نمی‌کند.'),
      saveLabel: c.t('Save contact', 'ذخیرهٔ مخاطب'),
      result: () => result,
      children: [
        Input(c.t('Display name', 'نام نمایشی'), name, autofocus: old == null,
            changed: (_) => setState(() {})),
        if (similar.isNotEmpty) ...[
          Text(c.t('A contact has the same name. Check their details or create a separate contact.',
              'مخاطبی همنام وجود دارد. مشخصات او را بررسی کنید یا مخاطبی جداگانه بسازید.')),
          for (final p in similar.take(3)) ListTile(contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.person_search_outlined), title: Text(p.name),
            subtitle: Text(p.identifier),
            trailing: old == null ? TextButton(onPressed: () => Navigator.pop(c, p.id),
                child: Text(c.t('Use existing', 'انتخاب مخاطب موجود'))) : null),
        ],
        Pair(Input(c.t('Phone (optional)', 'تلفن (اختیاری)'), field('phone', old?.phone ?? ''),
              requiredValue: false, keyboard: TextInputType.phone, direction: TextDirection.ltr),
            Input(c.t('Email (optional)', 'ایمیل (اختیاری)'), field('email', old?.email ?? ''),
              requiredValue: false, keyboard: TextInputType.emailAddress, direction: TextDirection.ltr,
              validate: (v) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v!.trim())
                  ? null : c.t('Check the email address.', 'ایمیل را بررسی کنید.'))),
        Input(c.t('Relationship note (optional)', 'یادداشت همکاری (اختیاری)'),
            field('note', old?.note ?? ''), lines: 3, requiredValue: false),
      ],
      save: () => c.desk.edit(ability, (book) {
        result = book.saveContact(id: widget.id, supplier: widget.supplier,
            name: name.text, phone: text('phone'), email: text('email'), note: text('note'));
      }, operation: operation),
    );
  }
}
