import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../core/format.dart';
import '../../domain/business.dart';
import '../../shared/forms.dart';
import '../../shared/layout.dart';
import '../../shared/period.dart';
import 'welcome.dart';
import 'windows_entry.dart';

/// Public fixture credentials live in memory only. This is not authentication.
final _demoCredentials = <String, String>{'owner@example.test': 'Daftar123'};

class AccessPage extends StatefulWidget {
  const AccessPage({super.key});
  @override
  State<AccessPage> createState() => _AccessPageState();
}

class _AccessPageState extends State<AccessPage> with Inputs<AccessPage> {
  String stage = 'welcome',
      type = 'Retail',
      currency = 'GBP',
      zone = 'device',
      calendar = 'gregorian',
      code = '421706';
  bool stock = true, recipes = false, recovery = false, busy = false;
  String? error;
  bool initialized = false;
  int weekStart = DateTime.monday;
  final form = GlobalKey<FormState>();
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (initialized) return;
    initialized = true;
    final s = context.desk.setup;
    if (s.isNotEmpty) {
      stage = s['stage'] ?? 'business';
      type = s['type'] ?? type;
      currency = s['currency'] ?? currency;
      zone = s['zone'] ?? zone;
      calendar = s['calendar'] ?? calendar;
      weekStart = reportingWeekStart(s['weekStart'], calendar);
      stock = s['stock'] ?? true;
      recipes = s['recipes'] ?? false;
      for (final k in ['name', 'email', 'business', 'site'])
        field(k, s[k] ?? '');
    }
  }

  void go(String s) {
    if (!mounted) return;
    setState(() {
      stage = s;
      error = null;
    });
  }

  Future<void> step(String s) async {
    await context.desk.saveSetup({
      'stage': s,
      'type': type,
      'currency': currency,
      'zone': zone,
      'calendar': calendar,
      'weekStart': weekStart,
      'stock': stock,
      'recipes': recipes,
      for (final k in ['name', 'email', 'business', 'site']) k: text(k),
    });
    go(s);
  }

  Future<void> act() async {
    if (busy || !(form.currentState?.validate() ?? false)) return;
    final desk = context.desk;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final email = normalize(text('email'));
      switch (stage) {
        case 'login':
          require(
            _demoCredentials[email] == text('pass'),
            'Demo credentials do not match.',
            'اطلاعات ورود نمونه مطابقت ندارد.',
          );
          if (email == 'owner@example.test') {
            await desk.openSample();
          } else {
            final b = desk.books
                .where(
                  (b) => b.members.any((m) => m.email == email && m.active),
                )
                .firstOrNull;
            require(
              b != null,
              'Use Resume local workspace to continue.',
              'از ادامهٔ فضای کاری محلی استفاده کنید.',
            );
            await desk.enter(
              b!.id,
              b.members.firstWhere((m) => m.email == email).id,
            );
          }
        case 'register':
          nameCheck(text('name'));
          _email(email);
          require(
            !_demoCredentials.containsKey(email) &&
                !desk.books.any((b) => b.members.any((m) => m.email == email)),
            'This demo email is already registered.',
            'این ایمیل قبلاً ثبت شده است.',
          );
          _password();
          recovery = false;
          field('code').clear();
          go('verify');
        case 'recover':
          _email(email);
          field('code').clear();
          recovery = true;
          go('verify');
        case 'verify':
          require(
            normalize(text('code')) == code,
            'Incorrect demo code.',
            'کد نمونه نادرست است.',
          );
          if (recovery) {
            go('reset');
          } else {
            _demoCredentials[email] = text('pass');
            field('pass').clear();
            field('repeat').clear();
            calendar = desk.fa ? 'jalali' : 'gregorian';
            weekStart = reportingWeekStart(null, calendar);
            await step('business');
          }
        case 'reset':
          _password();
          require(
            _demoCredentials.containsKey(email),
            'Use a demo account from this session.',
            'از حساب نمونهٔ همین نشست استفاده کنید.',
          );
          _demoCredentials[email] = text('pass');
          field('pass').clear();
          field('repeat').clear();
          go('login');
        case 'business':
          nameCheck(text('business'));
          await step('region');
        case 'region':
          await step('finish');
        case 'finish':
          if (stock) nameCheck(text('site'));
          final b = Book.empty(
            id: 'local-${DateTime.now().microsecondsSinceEpoch}',
            name: text('business'),
            owner: text('name'),
            email: email,
            currency: currency,
            stock: stock,
            recipes: recipes,
            type: type,
            warehouse: text('site'),
          );
          b.data['zone'] = zone;
          b.data['calendar'] = calendar;
          b.data['weekStart'] = weekStart;
          await desk.createBook(b);
      }
    } catch (e) {
      if (mounted) setState(() => error = problem(context, e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _email(String s) => require(
        RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(s),
        'Enter a valid email address.',
        'ایمیل معتبر وارد کنید.',
      );
  void _password() => require(
        text('pass').length >= 8 && text('pass') == text('repeat'),
        'Use at least 8 characters and matching passwords.',
        'رمز حداقل ۸ نویسه باشد و با تکرار آن مطابقت داشته باشد.',
      );
  Future<void> resume() async {
    final desk = context.desk;
    final choices = {
      for (final b in desk.books)
        for (final m in b.members.where((m) => m.active))
          '${b.id}/${m.id}':
              '${b.name} · ${m.name} · ${context.roleName(m.role)}',
    };
    final selected = await choose(
      context,
      context.t('Resume a local demo profile', 'ادامه با نمایهٔ محلی'),
      choices,
    );
    if (selected != null && mounted) {
      final pair = selected.split('/');
      await runLocal(
        context,
        () => desk.enter(pair[0], pair[1]),
        notify: false,
      );
    }
  }

  void back() {
    if (busy) return;
    go(switch (stage) {
      'region' => 'business',
      'finish' => 'region',
      'verify' => recovery ? 'recover' : 'register',
      'reset' => 'recover',
      'recover' => 'login',
      _ => 'welcome',
    });
  }

  @override
  Widget build(BuildContext c) {
    final desk = c.desk;
    if (stage == 'welcome')
      return Welcome(
          register: () => go('register'),
          login: () => go('login'),
          resume: resume);
    final titles = {
      'login': c.t('Sign in to the demo', 'ورود به محیط نمونه'),
      'register': c.t('Create your demo profile', 'ساخت نمایهٔ نمونه'),
      'recover': c.t('Recover demo access', 'بازیابی دسترسی نمونه'),
      'verify': c.t('Verify your profile', 'تأیید نمایه'),
      'reset': c.t('Set a demo password', 'تنظیم رمز نمونه'),
      'business': c.t('Name your workspace', 'نام فضای کاری'),
      'region': c.t('Choose regional defaults', 'تنظیمات منطقه‌ای'),
      'finish': c.t('Review your workspace', 'بررسی فضای کاری'),
    };
    final setup = ['business', 'region', 'finish'].contains(stage);
    final langs = TextButton.icon(
      onPressed: busy
          ? null
          : () => runLocal(c, () => desk.language(!desk.fa), notify: false),
      icon: const Icon(Icons.language, size: 18),
      label: Text(desk.fa ? 'English' : 'فارسی'),
    );
    return PopScope(
      canPop: stage == 'welcome',
      onPopInvokedWithResult: (p, _) {
        if (!p) back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: stage == 'welcome' ? null : BackButton(onPressed: back),
          title: const Brand(),
          actions: [langs, const SizedBox(width: 12)],
        ),
        body: SetupComposition(
            review: stage == 'region' || stage == 'finish',
            form: Surface(
              padding: const EdgeInsets.all(28),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: StatusTag(
                        setup
                            ? c.t(
                                'Business setup · ${[
                                      'business',
                                      'region',
                                      'finish'
                                    ].indexOf(stage) + 1} / 3',
                                'راه‌اندازی · ${digits('${[
                                      'business',
                                      'region',
                                      'finish'
                                    ].indexOf(stage) + 1}', true)} از ۳',
                              )
                            : c.t('LOCAL WORKSPACE', 'فضای کاری محلی'),
                        icon: Icons.layers_outlined,
                        tone: 1,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      titles[stage]!,
                      style: Theme.of(c).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      c.t(
                        'Local demonstration. No email is sent and no server is connected.',
                        'محیط نمونهٔ محلی است. ایمیلی ارسال نمی‌شود و سروری متصل نیست.',
                      ),
                      style: TextStyle(color: c.colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 24),
                    ...<Widget>[
                      if (stage == 'register')
                        Input(c.t('Your name', 'نام شما'), field('name')),
                      if (['register', 'login', 'recover'].contains(stage))
                        Input(
                          c.t('Demo email', 'ایمیل نمونه'),
                          field('email'),
                        ),
                      if (['register', 'login', 'reset'].contains(stage))
                        Input(
                          c.t('Demo password', 'رمز نمونه'),
                          field('pass'),
                          secret: true,
                        ),
                      if (['register', 'reset'].contains(stage))
                        Input(
                          c.t('Confirm password', 'تکرار رمز'),
                          field('repeat'),
                          secret: true,
                        ),
                      if (stage == 'login') ...[
                        Text(
                          'owner@example.test · Daftar123',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(color: c.colors.onSurfaceVariant),
                        ),
                        TextButton(
                          onPressed: () => go('recover'),
                          child: Text(
                            c.t(
                              'Forgot demo password?',
                              'رمز نمونه را فراموش کرده‌اید؟',
                            ),
                          ),
                        ),
                      ],
                      if (stage == 'verify') ...[
                        Text(
                          c.t(
                            'Preview code: $code',
                            'کد نمایشی: ${digits(code, true)}',
                          ),
                        ),
                        Input(
                          c.t('Verification code', 'کد تأیید'),
                          field('code'),
                          numeric: true,
                        ),
                        TextButton(
                          onPressed: () => setState(
                            () => code =
                                '${100000 + DateTime.now().microsecond % 900000}',
                          ),
                          child: Text(
                            c.t(
                              'Generate another demo code',
                              'ساخت کد نمونهٔ جدید',
                            ),
                          ),
                        ),
                      ],
                      if (stage == 'business') ...[
                        Input(
                          c.t('Business name', 'نام کسب‌وکار'),
                          field('business'),
                        ),
                        Pick(
                          c.t('Business type', 'نوع کسب‌وکار'),
                          type,
                          _types(c),
                          (v) => setState(() {
                            type = v;
                            stock = v != 'Services';
                            if (!stock) recipes = false;
                          }),
                        ),
                      ],
                      if (stage == 'region') ...[
                        Pick(
                          c.t('Base currency', 'ارز پایه'),
                          currency,
                          {
                            for (final s in [
                              'GBP',
                              'USD',
                              'EUR',
                              'IRR',
                              'JPY',
                            ])
                              s: s,
                          },
                          (v) => setState(() => currency = v),
                        ),
                        Pick(
                          c.t('Business clock', 'ساعت کسب‌وکار'),
                          zone,
                          {
                            'device': c.t('Device local time', 'زمان دستگاه'),
                            'utc': 'UTC',
                            'tehran': 'Asia/Tehran · UTC+03:30',
                          },
                          (v) => setState(() => zone = v),
                        ),
                        Pick(
                          c.t('Reporting calendar', 'تقویم گزارش'),
                          calendar,
                          {
                            'gregorian': c.t('Gregorian', 'میلادی'),
                            'jalali': c.t('Jalali', 'شمسی'),
                          },
                          (v) => setState(() => calendar = v),
                        ),
                        Pick(c.t('Week starts on', 'آغاز هفته'), weekStart,
                            weekDays(c), (v) => setState(() => weekStart = v)),
                        if (Theme.of(c).platform != TargetPlatform.windows ||
                            MediaQuery.sizeOf(c).width < 1000 ||
                            MediaQuery.textScalerOf(c).scale(16) > 22)
                          Text(
                              '${moneyText(12000, currency, c.fa)} · ${calendarExample(businessClock(c.desk.clock(), zone), calendar, c.fa)}'),
                      ],
                      if (stage == 'finish') ...[
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            c.t('Track physical stock', 'مدیریت موجودی کالا'),
                          ),
                          value: stock,
                          onChanged: (v) => setState(() => stock = v),
                        ),
                        if (stock) ...[
                          Input(
                            c.t('First warehouse', 'انبار اول'),
                            field('site', c.t('Main', 'مرکزی')),
                            changed: (_) => setState(() {}),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              c.t(
                                'Enable production & recipes',
                                'فعال کردن تولید و فرمول‌ها',
                              ),
                            ),
                            value: recipes,
                            onChanged: (v) => setState(() => recipes = v),
                          ),
                        ],
                        Facts({
                          c.t('Business', 'کسب‌وکار'): text('business'),
                          c.t('Currency', 'ارز'): currency,
                        }),
                      ],
                      if (error != null)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            error!,
                            style: TextStyle(color: c.colors.error),
                          ),
                        ),
                      if (stage != 'welcome')
                        FilledButton(
                          onPressed: busy ? null : act,
                          child: Text(
                            busy
                                ? c.t('Saving…', 'در حال ذخیره…')
                                : stage == 'finish'
                                    ? c.t('Open workspace', 'ورود به فضای کاری')
                                    : c.t('Continue', 'ادامه'),
                          ),
                        ),
                    ].expand((w) => [w, const SizedBox(height: 12)]),
                  ],
                ),
              ),
            ),
            name: text('business'),
            type: _types(c)[type] ?? type,
            currency: currency,
            calendar: calendar,
            weekStart: weekStart,
            zone: zone,
            stage: stage,
            stock: stock,
            recipes: recipes,
            site: field('site', c.t('Main', 'مرکزی')).text,
            busy: busy,
            edit: go),
      ),
    );
  }

  Map<String, String> _types(BuildContext c) => {
        'Retail': c.t('Retail / supermarket', 'فروشگاه / سوپرمارکت'),
        'Food': c.t('Café / restaurant', 'کافه / رستوران'),
        'Bakery': c.t('Bakery', 'نانوایی و قنادی'),
        'Workshop': c.t('Workshop / manufacturing', 'کارگاه / تولید'),
        'Distribution': c.t('Distribution', 'توزیع'),
        'Services': c.t('Services', 'خدمات'),
        'Other': c.t('Other', 'سایر'),
      };
}
