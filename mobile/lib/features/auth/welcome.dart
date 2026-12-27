import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../core/format.dart';
import '../../domain/business.dart';
import '../../shared/layout.dart';
import 'windows_entry.dart';

/// The preview is the public fixture, not a view into a saved member's books.
/// Changing its period never creates a business or writes a transaction.
class Welcome extends StatefulWidget {
  final VoidCallback register, login, resume;
  const Welcome(
      {super.key,
      required this.register,
      required this.login,
      required this.resume});
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  late Book preview;
  late DateTime asOf;
  bool initialized = false;
  int days = 7;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!initialized && Theme.of(context).platform != TargetPlatform.windows) {
      asOf = day(context.desk.now);
      preview = sampleBook(asOf);
      initialized = true;
    }
  }

  @override
  Widget build(BuildContext c) {
    if (Theme.of(c).platform == TargetPlatform.windows)
      return WindowsWelcome(
          register: widget.register,
          login: widget.login,
          resume: widget.resume);
    final desk = c.desk;
    final actions = <Widget>[
      FilledButton.icon(
          onPressed: desk.busy
              ? null
              : () => runLocal(c, desk.openSample, notify: false),
          icon: const Icon(Icons.arrow_forward, size: 19),
          label:
              Text(c.t('Explore sample workspace', 'ورود به فضای کاری نمونه'))),
      OutlinedButton(
          onPressed: desk.busy ? null : widget.register,
          child: Text(c.t('Create a workspace', 'ساخت فضای کاری'))),
    ];
    final introduction =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _Kicker(c.t('BUSINESS WORKSPACE', 'فضای مدیریت کسب‌وکار')),
      const SizedBox(height: 18),
      Semantics(
          header: true,
          child: Text(
              c.t('Sales, stock and profit in one place.',
                  'فروش، موجودی و سود در یک نگاه.'),
              style: Theme.of(c).textTheme.displaySmall?.copyWith(
                  fontSize: MediaQuery.sizeOf(c).width < 600 ? 34 : 48,
                  height: 1.28,
                  fontWeight: FontWeight.w600,
                  color: c.colors.onSurface))),
      const SizedBox(height: 18),
      Text(
          c.t('Start with a sample paper workshop or build your own ledger. Follow a sale from the first line item to its effect on stock and profit.',
              'از کارگاه کاغذسازی نمونه شروع کنید یا دفتر خودتان را بسازید. هر فروش را از اولین ردیف فاکتور تا تغییر موجودی و سود دنبال کنید.'),
          style: Theme.of(c)
              .textTheme
              .bodyLarge
              ?.copyWith(height: 1.7, color: c.colors.onSurfaceVariant)),
      const SizedBox(height: 26),
      Wrap(spacing: 10, runSpacing: 10, children: actions),
      if (desk.books.isNotEmpty) ...[
        const SizedBox(height: 8),
        TextButton.icon(
            onPressed: desk.busy ? null : widget.resume,
            icon: const Icon(Icons.history, size: 18),
            label: Text(
                c.t('Resume a local workspace', 'ادامهٔ فضای کاری ذخیره‌شده'))),
      ],
      const SizedBox(height: 22),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.devices_outlined,
            size: 18, color: c.colors.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
            child: Text(
                c.t('Local demo · no account or connection required for the sample.',
                    'نمونهٔ محلی · برای دیدن نمونه به حساب یا اینترنت نیاز نیست.'),
                style:
                    TextStyle(fontSize: 13, color: c.colors.onSurfaceVariant)))
      ]),
    ]);
    final period =
        Period(DateTime(asOf.year, asOf.month, asOf.day - days + 1), asOf);
    final figures = preview.figures(period);
    final sales = preview
        .visibleDocs(DocKind.sale)
        .where((d) => period.has(d.date))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    String money(int? n) => moneyText(n, preview.currency, c.fa);
    final sample = Surface(
        padding: EdgeInsets.zero,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(22, 20, 18, 15),
              child: Row(children: [
                Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                        color: c.colors.primaryContainer,
                        borderRadius: BorderRadius.circular(10)),
                    child: Icon(Icons.storefront_outlined,
                        color: c.colors.primary)),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(preview.name,
                          style: Theme.of(c)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600)),
                      Text(c.t('Paper workshop · GBP', 'کارگاه کاغذسازی · GBP'),
                          style: TextStyle(
                              color: c.colors.onSurfaceVariant, fontSize: 13))
                    ])),
                StatusTag(c.t('Sample', 'نمونه'), tone: 1),
              ])),
          const Divider(),
          Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                        spacing: 18,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(c.t('Net sales', 'فروش خالص'),
                              style:
                                  TextStyle(color: c.colors.onSurfaceVariant)),
                          SegmentedButton<int>(
                              showSelectedIcon: false,
                              style: const ButtonStyle(
                                  visualDensity: VisualDensity.compact),
                              segments: [
                                for (final n in [7, 30])
                                  ButtonSegment(
                                      value: n,
                                      label: Text(c.t('$n days',
                                          '${digits('$n', true)} روز')))
                              ],
                              selected: {days},
                              onSelectionChanged: (v) =>
                                  setState(() => days = v.single)),
                        ]),
                    Text(money(figures.sales),
                        style: Theme.of(c).textTheme.headlineMedium),
                    Text(
                        '${c.date(period.from, short: true)} – ${c.date(asOf)}',
                        style: TextStyle(
                            color: c.colors.onSurfaceVariant, fontSize: 13)),
                    const SizedBox(height: 18),
                    _SalesBars(values: [
                      for (var i = 0; i < days; i++)
                        preview
                            .figures(Period(
                                DateTime(period.from.year, period.from.month,
                                    period.from.day + i),
                                DateTime(period.from.year, period.from.month,
                                    period.from.day + i)))
                            .sales
                    ]),
                  ])),
          const Divider(),
          Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(22, 14, 22, 6),
              child: Text(c.t('Recent sales', 'آخرین فروش‌ها'),
                  style: Theme.of(c)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600))),
          for (final d in sales.take(2))
            Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(22, 7, 22, 7),
                child: Row(children: [
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(d.party),
                        Text(d.id,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                                color: c.colors.onSurfaceVariant, fontSize: 12))
                      ])),
                  const SizedBox(width: 8),
                  Text(money(d.total),
                      style: const TextStyle(fontWeight: FontWeight.w600))
                ])),
          const SizedBox(height: 12),
        ]));
    return Scaffold(
        appBar: AppBar(title: const Brand(), actions: [
          TextButton(
              onPressed: desk.busy ? null : widget.login,
              child: Text(c.t('Sign in', 'ورود'))),
          TextButton.icon(
              onPressed: desk.busy
                  ? null
                  : () =>
                      runLocal(c, () => desk.language(!desk.fa), notify: false),
              icon: const Icon(Icons.language, size: 17),
              label: Text(c.fa ? 'English' : 'فارسی')),
          const SizedBox(width: 10)
        ]),
        body: SafeArea(child: LayoutBuilder(builder: (c, box) {
          final wide =
              box.maxWidth >= 920 && MediaQuery.textScalerOf(c).scale(16) < 25;
          final pad = box.maxWidth < 600 ? 20.0 : 40.0;
          return SingleChildScrollView(
              padding: EdgeInsets.all(pad),
              child: ConstrainedBox(
                  constraints: BoxConstraints(
                      minHeight: (box.maxHeight - pad * 2)
                          .clamp(0.0, double.infinity)
                          .toDouble()),
                  child: Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1100),
                          child: wide
                              ? Row(children: [
                                  Expanded(flex: 11, child: introduction),
                                  const SizedBox(width: 64),
                                  Expanded(flex: 10, child: sample)
                                ])
                              : ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 580),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        introduction,
                                        const SizedBox(height: 30),
                                        sample
                                      ]))))));
        })));
  }
}

class _Kicker extends StatelessWidget {
  final String label;
  const _Kicker(this.label);
  @override
  Widget build(BuildContext c) => Row(children: [
        Container(width: 22, height: 2, color: c.colors.primary),
        const SizedBox(width: 10),
        Flexible(
            child: Text(label,
                style: TextStyle(
                    color: c.colors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)))
      ]);
}

class _SalesBars extends StatelessWidget {
  final List<int> values;
  const _SalesBars({required this.values});
  @override
  Widget build(BuildContext c) {
    final high = values.fold<int>(1, (a, b) => a > b ? a : b);
    return Semantics(
        image: true,
        label: c.t('Daily net sales for the selected period',
            'فروش خالص روزانه در بازهٔ انتخابی'),
        child: SizedBox(
            height: 54,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < values.length; i++)
                Expanded(
                    child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1.5),
                        child: Container(
                            height:
                                values[i] <= 0 ? 1.5 : 54 * values[i] / high,
                            decoration: BoxDecoration(
                                color: i == values.length - 1
                                    ? c.colors.primary
                                    : c.colors.primary.withValues(alpha: .32),
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(2))))))
            ])));
  }
}
