import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../domain/business.dart';
import '../../shared/forms.dart';
import '../../shared/period.dart';
import '../../core/format.dart';
import '../../shared/layout.dart';
import '../inventory/warehouses.dart';
import 'team.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    final other = {
      for (final w in c.desk.books.where((w) => w.id != b.id))
        for (final m in w.members.where(
            (m) => m.active && normalize(m.email) == normalize(b.actor.email)))
          '${w.id}/${m.id}': '${w.name} · ${c.roleName(m.role)}'
    };
    Widget link(IconData icon, String label, String value, VoidCallback fn) =>
        ListTile(
            leading: Icon(icon),
            title: Text(label),
            subtitle: Text(value),
            trailing: const Icon(Icons.chevron_right),
            onTap: fn);
    return WorkPage(
        title: c.t('Settings', 'تنظیمات'),
        eyebrow: c.t('WORKSPACE / PREFERENCES', 'فضای کاری / ترجیحات'),
        description: c.t(
            'Personal preferences and business policy are kept separate.',
            'ترجیحات شخصی از تنظیمات کسب‌وکار جداست.'),
        children: [
          SectionHead(c.t('Personal', 'شخصی')),
          const SizedBox(height: 8),
          Surface(
              padding: EdgeInsets.zero,
              child: Column(children: [
                link(Icons.account_circle_outlined, c.t('Profile', 'نمایه'),
                    b.actor.name, () async {
                  final s = await askText(c, c.t('Display name', 'نام نمایشی'),
                      initial: b.actor.name);
                  if (s != null && c.mounted)
                    await runLocal(
                        c,
                        () => c.desk.edit(Ability.personal, (b) {
                              nameCheck(s);
                              b.actor.j['name'] = s;
                            }));
                }),
                link(Icons.translate, c.t('Display language', 'زبان نمایش'),
                    c.fa ? 'فارسی' : 'English', () async {
                  final s = await choose(c, c.t('Language', 'زبان'),
                      {false: 'English', true: 'فارسی'});
                  if (s != null && c.mounted)
                    await runLocal(c, () => c.desk.language(s));
                }),
                link(
                    Icons.contrast_outlined,
                    c.t('Appearance', 'ظاهر'),
                    {
                      'light': c.t('Light', 'روشن'),
                      'dark': c.t('Dark', 'تیره'),
                      'system': c.t('System', 'سیستم')
                    }[c.desk.theme]!, () async {
                  final s = await choose(c, c.t('Appearance', 'ظاهر'), {
                    'light': c.t('Light', 'روشن'),
                    'dark': c.t('Dark', 'تیره'),
                    'system': c.t('Follow system', 'مطابق دستگاه')
                  });
                  if (s != null && c.mounted)
                    await runLocal(c, () => c.desk.appearance(s));
                }),
                SwitchListTile(
                    secondary: const Icon(Icons.calendar_month_outlined),
                    title: Text(c.t('Numeric dates', 'تاریخ عددی')),
                    subtitle: Text(c.date(c.desk.now)),
                    value: b.prefs['numericDate'] == true,
                    onChanged: (v) => runLocal(
                        c,
                        () => c.desk.edit(Ability.personal,
                            (b) => b.prefs['numericDate'] = v))),
                link(
                    Icons.notifications_outlined,
                    c.t('Notification preferences', 'ترجیحات اعلان‌ها'),
                    c.t('In-app notices only', 'فقط اعلان درون برنامه'),
                    () => openPage(c, const NoticeSettings()))
              ])),
          const SizedBox(height: 22),
          SectionHead(c.t('Business workspace', 'فضای کاری کسب‌وکار')),
          const SizedBox(height: 8),
          Surface(
              padding: EdgeInsets.zero,
              child: Column(children: [
                link(
                    Icons.business_outlined,
                    c.t('Business profile & region', 'نمایه و منطقهٔ کسب‌وکار'),
                    '${b.name} · ${b.currency}',
                    () => b.actor.role == Role.owner
                        ? openEditor(c, const BusinessSettings())
                        : openPage(c, const BusinessSettings())),
                if (other.isNotEmpty)
                  link(
                      Icons.swap_horiz,
                      c.t('Switch workspace', 'تغییر فضای کاری'),
                      b.name, () async {
                    final id = await choose(
                        c, c.t('Choose workspace', 'انتخاب فضای کاری'), other);
                    if (id != null && c.mounted) {
                      final pair = id.split('/');
                      await runLocal(
                          c, () => c.desk.enter(pair.first, pair.last),
                          notify: false);
                    }
                  }),
                if (b.actor.role == Role.owner)
                  link(
                      Icons.add_business_outlined,
                      c.t('Create another workspace', 'ساخت فضای کاری دیگر'),
                      c.t('A separate ledger for this profile',
                          'دفتر جداگانه برای این نمایه'), () async {
                    if (await confirm(
                            c,
                            c.t('Set up a separate business?',
                                'کسب‌وکار جداگانه بسازید؟'),
                            c.t('This workspace stays on your device. Records and stock are not copied.',
                                'این فضای کاری در دستگاه می‌ماند. سند یا موجودی به فضای تازه کپی نمی‌شود.'),
                            action: c.t('Start setup', 'شروع راه‌اندازی')) &&
                        c.mounted)
                      await runLocal(c, c.desk.beginAnotherWorkspace,
                          notify: false);
                  }),
                if (b.stock && b.actor.role != Role.sales)
                  link(
                      Icons.warehouse_outlined,
                      c.t('Warehouse settings', 'تنظیمات انبار'),
                      b.sites.join(' · '),
                      () => openPage(c, const Warehouses())),
                if ([Role.owner, Role.manager].contains(b.actor.role))
                  link(
                      Icons.group_outlined,
                      c.t('Team members', 'اعضای تیم'),
                      c.roleName(b.actor.role),
                      () => openPage(
                          c, Detail(c.t('Team', 'تیم'), const TeamPage()))),
                link(
                    Icons.admin_panel_settings_outlined,
                    c.t('Role guide', 'راهنمای نقش'),
                    c.roleName(b.actor.role),
                    () => openPage(c, const RolesPage())),
                link(
                    Icons.storage_outlined,
                    c.t('Local changes', 'تغییرات محلی'),
                    c.t('Integration not connected', 'ارتباط سرور برقرار نیست'),
                    () => openPage(c, const LocalStatus()))
              ])),
          const SizedBox(height: 18),
          Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                  onPressed: () async {
                    if (await confirm(
                            c,
                            c.t('Leave this workspace?', 'خروج از فضای کاری؟'),
                            c.t('Local records and drafts will stay on this device.',
                                'سوابق و پیش‌نویس‌ها در دستگاه باقی می‌مانند.')) &&
                        c.mounted) {
                      Navigator.of(c).popUntil((r) => r.isFirst);
                      await runLocal(c, c.desk.signOut, notify: false);
                    }
                  },
                  icon: const Icon(Icons.logout),
                  label: Text(c.t('Sign out of demo', 'خروج از نمونه'))))
        ]);
  }
}

class NoticeSettings extends StatelessWidget {
  const NoticeSettings({super.key});
  @override
  Widget build(BuildContext c) => Detail(
      c.t('Notifications', 'اعلان‌ها'),
      WorkPage(
          title: c.t('Notification preferences', 'ترجیحات اعلان'),
          eyebrow: c.t('PERSONAL / PREFERENCES', 'شخصی / ترجیحات'),
          children: [
            Surface(
                child: Column(children: [
              for (final e in {
                if (c.book.stock)
                  'stockNotices': c.t('Stock warnings', 'هشدار موجودی'),
                if (c.book.actor.role != Role.inventory)
                  'moneyNotices':
                      c.t('Outstanding payment notices', 'اعلان ماندهٔ پرداخت'),
                if (c.book.sample)
                  'suggestions':
                      c.t('Sample recommendations', 'پیشنهادهای نمونه')
              }.entries)
                SwitchListTile(
                    title: Text(e.value),
                    value: c.book.prefs[e.key] != false,
                    onChanged: (v) => runLocal(
                        c,
                        () => c.desk.edit(
                            Ability.personal, (b) => b.prefs[e.key] = v))),
              Text(c.t(
                  'Critical expired-lot notices remain visible. No push or email delivery.',
                  'هشدار انقضای بحرانی همیشه نمایش داده می‌شود. پیام یا ایمیلی ارسال نمی‌شود.'))
            ]))
          ]));
}

class LocalStatus extends StatelessWidget {
  const LocalStatus({super.key});
  @override
  Widget build(BuildContext c) => Detail(
      c.t('Device storage', 'ذخیره‌سازی دستگاه'),
      WorkPage(
          title: c.t('Local workspace status', 'وضعیت فضای کاری محلی'),
          eyebrow: c.t('WORKSPACE / DEVICE', 'فضای کاری / دستگاه'),
          description: c.t(
              'Business changes are written as complete local snapshots. No synchronization service is configured.',
              'تغییرات کسب‌وکار به صورت نسخهٔ کامل محلی ذخیره می‌شود. سرویس همگام‌سازی تنظیم نشده است.'),
          children: [
            Surface(
                child: Facts({
              c.t('Storage', 'ذخیره'): c.t('On this device', 'در این دستگاه'),
              c.t('Integration', 'اتصال'): c.t('Not connected', 'متصل نیست'),
              c.t('Profile', 'نمایه'): c.book.actor.name,
              c.t('My trade drafts', 'پیش‌نویس‌های معاملاتی من'): c.qty(
                  (c.book.data['drafts'] as Json)
                          .keys
                          .where((k) => k.startsWith('${c.book.actor.id}/'))
                          .length *
                      1000)
            }))
          ]));
}

class BusinessSettings extends StatefulWidget {
  const BusinessSettings({super.key});
  @override
  State<BusinessSettings> createState() => _BusinessState();
}

class _BusinessState extends State<BusinessSettings>
    with Inputs<BusinessSettings> {
  String currency = '', zone = '', calendar = '';
  int weekStart = DateTime.monday;
  bool stock = false, recipes = false, init = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (init) return;
    init = true;
    final b = context.book;
    currency = b.currency;
    zone = b.data['zone'] ?? 'device';
    calendar = b.data['calendar'] ?? 'gregorian';
    weekStart = b.weekStart;
    stock = b.stock;
    recipes = b.recipes;
  }

  @override
  Widget build(BuildContext c) {
    final b = c.book, owner = b.actor.role == Role.owner;
    final locked = b.items.isNotEmpty ||
        b.docs.isNotEmpty ||
        (b.data['drafts'] as Json).isNotEmpty;
    if (!owner)
      return Detail(
          c.t('Business profile', 'نمایهٔ کسب‌وکار'),
          WorkPage(
              title: b.name,
              eyebrow: c.t('WORKSPACE / READ ONLY', 'فضای کاری / فقط خواندنی'),
              children: [
                Surface(
                    child: Facts({
                  c.t('Type', 'نوع'): b.data['type'],
                  c.t('Currency', 'ارز'): b.currency,
                  c.t('Clock', 'ساعت'): zone
                }))
              ]));
    final oldDay = c.desk.now, preview = businessClock(c.desk.clock(), zone);
    String range(DateTime d, int weekday) =>
        '${c.date(firstWeek(d, weekday), short: true)} – ${c.date(d, short: true)}';
    final changedRegion = calendar != (b.data['calendar'] ?? 'gregorian') ||
        zone != (b.data['zone'] ?? 'device') ||
        weekStart != b.weekStart;
    final disable = (b.stock && !stock) || (b.recipes && !recipes);
    return EditFrame(
        confirmSave: !changedRegion && !disable
            ? null
            : () => confirm(
                c,
                c.t('Review business changes', 'مرور تغییرات کسب‌وکار'),
                [
                  if (changedRegion)
                    c.t('This week: ${range(oldDay, b.weekStart)} → ${range(preview, weekStart)}. Posted dates and amounts are retained.',
                        'این هفته: ${range(oldDay, b.weekStart)} ← ${range(preview, weekStart)}. تاریخ و مبلغ اسناد قبلی حفظ می‌شوند.'),
                  if (disable)
                    c.t('Disabled features leave navigation; existing records are retained.',
                        'بخش غیرفعال از منو کنار می‌رود؛ سوابق آن باقی می‌ماند.')
                ].join('\n'),
                action: c.t('Apply changes', 'اعمال تغییرات')),
        fingerprint: (stock, recipes, calendar, zone, currency, weekStart),
        title: c.t('Business settings', 'تنظیمات کسب‌وکار'),
        subtitle: c.t(
            'Regional changes affect reporting boundaries, not stored amounts.',
            'تغییر منطقه روی مرزبندی گزارش اثر می‌گذارد نه مبالغ ذخیره‌شده.'),
        children: [
          Input(c.t('Business name', 'نام کسب‌وکار'), field('name', b.name)),
          Input(c.t('Business type', 'نوع کسب‌وکار'),
              field('type', b.data['type'])),
          if (locked)
            Facts({
              c.t('Base currency (locked after monetary entry)',
                  'ارز پایه (پس از ثبت مالی ثابت)'): currency
            })
          else
            Pick(
                c.t('Base currency', 'ارز پایه'),
                currency,
                {
                  for (final s in ['GBP', 'USD', 'EUR', 'IRR', 'JPY']) s: s
                },
                (v) => setState(() => currency = v)),
          Pick(
              c.t('Business clock', 'ساعت کسب‌وکار'),
              zone,
              {
                'device': c.t('Device time', 'زمان دستگاه'),
                'utc': 'UTC',
                'tehran': 'Asia/Tehran · UTC+03:30'
              },
              (v) => setState(() => zone = v)),
          Pick(
              c.t('Reporting calendar', 'تقویم گزارش'),
              calendar,
              {
                'gregorian': c.t('Gregorian', 'میلادی'),
                'jalali': c.t('Jalali', 'شمسی')
              },
              (v) => setState(() => calendar = v)),
          Pick(c.t('Week starts on', 'آغاز هفته'), weekStart, weekDays(c),
              (v) => setState(() => weekStart = v)),
          Facts({
            c.t('Regional example', 'نمونهٔ منطقه‌ای'):
                '${moneyText(currency == 'JPY' ? 1250 : 125000, currency, c.fa)} · ${calendarExample(preview, calendar, c.fa)}',
            c.t('This week', 'این هفته'): range(preview, weekStart)
          }),
          SwitchListTile(
              title: Text(c.t('Inventory tracking', 'پایش موجودی')),
              value: stock,
              onChanged: (v) => setState(() => stock = v)),
          if (stock && b.sites.isEmpty)
            Input(c.t('First warehouse', 'انبار اول'),
                field('site', c.t('Main', 'مرکزی'))),
          if (stock)
            SwitchListTile(
                title: Text(c.t('Production & recipes', 'تولید و فرمول‌ها')),
                value: recipes,
                onChanged: (v) => setState(() => recipes = v))
        ],
        save: () => c.desk.edit(Ability.business, (b) {
              nameCheck(text('name'));
              nameCheck(text('type'));
              require(
                  stock ||
                      b.moves.isEmpty &&
                          b.formulas.isEmpty &&
                          !b.docs.any((d) => d.lines.any((l) => l.physical)),
                  'Keep inventory enabled for existing stock records.',
                  'برای سوابق موجود، انبار باید فعال بماند.');
              require(
                  recipes || !b.formulas.any((f) => f.active && f.atSale),
                  'Made-to-order formulas still depend on production.',
                  'فرمول‌های تولید سفارشی هنوز به تولید نیاز دارند.');
              require(!locked || b.currency == currency, 'Currency is locked.',
                  'ارز پایه ثابت است.');
              b.data.addAll({
                'name': text('name'),
                'type': text('type'),
                'stock': stock,
                'recipes': stock && recipes,
                'zone': zone,
                'calendar': calendar,
                'weekStart': weekStart,
                'currency': currency
              });
              if (stock && b.sites.isEmpty) b.addSite(text('site'));
            }));
  }
}
