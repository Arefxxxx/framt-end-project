import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../domain/business.dart';

bool showOnOverview(Book b, String section) =>
    (b.prefs['overview'] as Json?)?[section] != false;
DocKind overviewMetric(Book b) => b.actor.role.financial
    ? (DocKind.values
            .where((k) => k.name == (b.prefs['overview'] as Json?)?['metric'])
            .firstOrNull ??
        DocKind.sale)
    : DocKind.sale;

Future<void> customizeOverview(BuildContext c) async {
  final b = c.book;
  final draft = <String, dynamic>{...?b.prefs['overview'] as Json?};
  final sections = {
    if (b.actor.role != Role.inventory)
      'trend': c.t('Period trend', 'روند بازه'),
    'activity': c.t('Recent activity', 'فعالیت‌های اخیر'),
    'attention': c.t('Needs attention', 'نیازمند بررسی'),
    if (b.sample) 'advice': c.t('Sample recommendation', 'پیشنهاد نمونه'),
  };
  final result = await showDialog<Json>(
      context: c,
      builder: (ctx) => StatefulBuilder(
          builder: (ctx, update) => AlertDialog(
                  title: Text(c.t('Customize overview', 'شخصی‌سازی نمای کلی')),
                  content: SizedBox(
                      width: 380,
                      child: SingleChildScrollView(
                          child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                            Text(c.t(
                                'Choose what appears on your overview. Critical expiry alerts stay visible.',
                                'بخش‌های نمای کلی خود را انتخاب کنید. هشدار انقضای بحرانی همیشه نمایش داده می‌شود.')),
                            const SizedBox(height: 10),
                            for (final s in sections.entries)
                              SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(s.value),
                                  value: draft[s.key] != false,
                                  onChanged: (v) =>
                                      update(() => draft[s.key] = v)),
                            if (b.actor.role.financial &&
                                draft['trend'] != false) ...[
                              const Divider(),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<DocKind>(
                                  isExpanded: true,
                                  value: DocKind.values
                                          .where(
                                              (k) => k.name == draft['metric'])
                                          .firstOrNull ??
                                      DocKind.sale,
                                  decoration: InputDecoration(
                                      labelText:
                                          c.t('Trend measure', 'معیار نمودار')),
                                  items: [
                                    for (final k in DocKind.values)
                                      DropdownMenuItem(
                                          value: k, child: Text(c.docName(k)))
                                  ],
                                  onChanged: (v) {
                                    if (v != null)
                                      update(() => draft['metric'] = v.name);
                                  })
                            ]
                          ]))),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(c.t('Cancel', 'انصراف'))),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, draft),
                        child: Text(c.t('Apply', 'اعمال')))
                  ])));
  if (result != null && c.mounted)
    await runLocal(
        c,
        () =>
            c.desk.edit(Ability.personal, (b) => b.prefs['overview'] = result));
}
