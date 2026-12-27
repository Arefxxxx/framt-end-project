import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../core/format.dart';
import '../../shared/layout.dart';
import '../../shared/period.dart';
import '../../domain/business.dart';

/// A01: deliberately a 480 px workspace entry surface, not a marketing page.
class WindowsWelcome extends StatelessWidget {
  final VoidCallback register, login, resume;
  const WindowsWelcome(
      {super.key,
      required this.register,
      required this.login,
      required this.resume});
  @override
  Widget build(BuildContext c) {
    final desk = c.desk;
    return Scaffold(
        body: SafeArea(
            child: Center(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Surface(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 12,
                                      runSpacing: 6,
                                      children: [
                                        const Brand(),
                                        TextButton.icon(
                                            onPressed: desk.busy
                                                ? null
                                                : () => runLocal(
                                                    c,
                                                    () =>
                                                        desk.language(!desk.fa),
                                                    notify: false),
                                            icon: const Icon(Icons.language,
                                                size: 17),
                                            label: Text(
                                                c.fa ? 'English' : 'فارسی'))
                                      ]),
                                  const SizedBox(height: 28),
                                  Semantics(
                                      header: true,
                                      child: Text(
                                          c.t('Your business workspace',
                                              'فضای کاری کسب‌وکار شما'),
                                          style: Theme.of(c)
                                              .textTheme
                                              .headlineMedium)),
                                  const SizedBox(height: 6),
                                  Text(
                                      c.t('Manage sales, inventory and expenses in one local ledger.',
                                          'فروش، موجودی و هزینه‌ها را در یک دفتر محلی مدیریت کنید.'),
                                      style: TextStyle(
                                          color: c.colors.onSurfaceVariant)),
                                  const SizedBox(height: 24),
                                  FilledButton(
                                      onPressed: desk.busy ? null : register,
                                      child: Text(c.t('Create a demo account',
                                          'ساخت حساب نمونه'))),
                                  const SizedBox(height: 8),
                                  OutlinedButton(
                                      onPressed: desk.busy ? null : login,
                                      child: Text(c.t('Sign in to the demo',
                                          'ورود با حساب نمونه'))),
                                  const SizedBox(height: 22),
                                  const Divider(),
                                  const SizedBox(height: 8),
                                  ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(Icons.storefront_outlined,
                                          color: c.colors.primary),
                                      title: Text(c.t(
                                          'Explore sample workspace',
                                          'ورود به فضای کاری نمونه')),
                                      subtitle: Text(c.t(
                                          'Narin Paperworks · local sample',
                                          'کارگاه نارین · نمونهٔ محلی')),
                                      trailing: const Icon(Icons.chevron_right),
                                      onTap: desk.busy
                                          ? null
                                          : () => runLocal(c, desk.openSample,
                                              notify: false)),
                                  if (desk.books.isNotEmpty)
                                    TextButton.icon(
                                        onPressed: desk.busy ? null : resume,
                                        icon:
                                            const Icon(Icons.history, size: 18),
                                        label: Text(c.t(
                                            'Resume local workspace',
                                            'ادامهٔ فضای کاری ذخیره‌شده'))),
                                ])))))));
  }
}

/// B02/B03 share the existing form state; the live rail cannot submit or
/// create a second copy of the workspace. It disappears at narrower widths.
class SetupComposition extends StatelessWidget {
  final Widget form;
  final bool review;
  final String name, type, currency, calendar, zone, site, stage;
  final bool stock, recipes, busy;
  final int weekStart;
  final ValueChanged<String> edit;
  const SetupComposition(
      {super.key,
      required this.form,
      required this.review,
      required this.weekStart,
      required this.name,
      required this.type,
      required this.currency,
      required this.calendar,
      required this.zone,
      required this.site,
      required this.stage,
      required this.stock,
      required this.recipes,
      required this.busy,
      required this.edit});
  @override
  Widget build(BuildContext c) => LayoutBuilder(builder: (c, box) {
        final split = review &&
            Theme.of(c).platform == TargetPlatform.windows &&
            box.maxWidth >= 1000 &&
            MediaQuery.textScalerOf(c).scale(16) <= 22;
        final panel = ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 530), child: form);
        return Center(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: split
                    ? ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 874),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: panel),
                              const SizedBox(width: 24),
                              SizedBox(
                                  width: 320,
                                  child: Surface(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                        SectionHead(c.t('Workspace preview',
                                            'پیش‌نمایش فضای کاری')),
                                        const SizedBox(height: 14),
                                        Text(name,
                                            style: Theme.of(c)
                                                .textTheme
                                                .titleMedium),
                                        Text(type,
                                            style: TextStyle(
                                                color:
                                                    c.colors.onSurfaceVariant)),
                                        Align(
                                            alignment: AlignmentDirectional
                                                .centerStart,
                                            child: TextButton(
                                                onPressed: busy
                                                    ? null
                                                    : () => edit('business'),
                                                child: Text(c.t('Edit identity',
                                                    'ویرایش مشخصات')))),
                                        const Divider(),
                                        const SizedBox(height: 8),
                                        Facts({
                                          c.t('Currency', 'ارز'): currency,
                                          c.t('Example amount', 'نمونهٔ مبلغ'):
                                              moneyText(
                                                  currency == 'JPY'
                                                      ? 1250
                                                      : 125000,
                                                  currency,
                                                  c.fa),
                                          c.t('Business date',
                                                  'تاریخ کسب‌وکار'):
                                              calendarExample(
                                                  businessClock(
                                                      c.desk.clock(), zone),
                                                  calendar,
                                                  c.fa),
                                          c.t('Week starts', 'آغاز هفته'):
                                              weekDays(c)[weekStart]!,
                                          c.t('Clock', 'ساعت'): zone == 'device'
                                              ? c.t(
                                                  'Device time', 'زمان دستگاه')
                                              : zone == 'tehran'
                                                  ? 'UTC+03:30'
                                                  : 'UTC'
                                        }),
                                        if (stage == 'finish') ...[
                                          Align(
                                              alignment: AlignmentDirectional
                                                  .centerStart,
                                              child: TextButton(
                                                  onPressed: busy
                                                      ? null
                                                      : () => edit('region'),
                                                  child: Text(c.t('Edit region',
                                                      'ویرایش منطقه')))),
                                          const Divider(),
                                          const SizedBox(height: 8),
                                          Facts({
                                            c.t('Inventory', 'انبار'): stock
                                                ? site
                                                : c.t('Not enabled', 'غیرفعال'),
                                            c.t('Recipes', 'فرمول‌ها'): stock &&
                                                    recipes
                                                ? c.t('Enabled', 'فعال')
                                                : c.t('Not enabled', 'غیرفعال')
                                          })
                                        ],
                                      ])))
                            ]))
                    : panel));
      });
}
