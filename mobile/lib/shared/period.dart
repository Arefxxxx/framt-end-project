import 'package:flutter/material.dart';
import '../app/context.dart';
import '../core/format.dart';
import '../domain/business.dart';
import 'forms.dart';

Map<int, String> weekDays(BuildContext c) => {
      for (var i = 0; i < 7; i++)
        i + 1: c.t(
            [
              'Monday',
              'Tuesday',
              'Wednesday',
              'Thursday',
              'Friday',
              'Saturday',
              'Sunday'
            ][i],
            [
              'دوشنبه',
              'سه‌شنبه',
              'چهارشنبه',
              'پنجشنبه',
              'جمعه',
              'شنبه',
              'یکشنبه'
            ][i])
    };

Future<DateTime?> pickDay(
  BuildContext c,
  DateTime value, {
  bool future = false,
}) =>
    showDialog<DateTime>(context: c, builder: (_) => _Calendar(value, future));

class _Calendar extends StatefulWidget {
  final DateTime value;
  final bool future;
  const _Calendar(this.value, this.future);
  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  late DateTime shown = widget.value;
  @override
  Widget build(BuildContext c) {
    final start = firstMonth(shown, c.fa);
    final end = firstMonth(start.add(const Duration(days: 35)), c.fa);
    final n = DateTime.utc(
      end.year,
      end.month,
      end.day,
    ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    final offset = (start.weekday - (c.fa ? 6 : 1) + 7) % 7;
    final week = c.fa
        ? ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج']
        : ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return AlertDialog(
      title: Text(c.t('Choose a date', 'انتخاب تاریخ')),
      content: SizedBox(
        width: 362,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: c.t('Previous month', 'ماه قبل'),
                    onPressed: () => setState(
                      () => shown = start.subtract(const Duration(days: 1)),
                    ),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      dateText(start, c.fa),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    tooltip: c.t('Next month', 'ماه بعد'),
                    onPressed: () => setState(() => shown = end),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              Row(
                children: week
                    .map(
                      (s) =>
                          Expanded(child: Text(s, textAlign: TextAlign.center)),
                    )
                    .toList(),
              ),
              for (var r = 0; r < (n + offset + 6) ~/ 7; r++)
                Row(
                  children: [
                    for (var k = 0; k < 7; k++)
                      Expanded(
                        child: Builder(
                          builder: (c) {
                            final d = r * 7 + k - offset + 1;
                            if (d < 1 || d > n)
                              return const SizedBox(height: 48);
                            final v = DateTime(
                              start.year,
                              start.month,
                              start.day + d - 1,
                            );
                            return Semantics(
                              label: dateText(v, c.fa),
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(0, 48),
                                  backgroundColor: day(v) == day(widget.value)
                                      ? c.colors.primaryContainer
                                      : null,
                                ),
                                onPressed:
                                    !widget.future && v.isAfter(day(c.desk.now))
                                        ? null
                                        : () => Navigator.pop(c, v),
                                child: Text(digits('$d', c.fa)),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: Text(c.t('Cancel', 'انصراف')),
        ),
      ],
    );
  }
}

class DateField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChange;
  final bool future;
  const DateField(
    this.label,
    this.value,
    this.onChange, {
    super.key,
    this.future = false,
  });
  @override
  Widget build(BuildContext c) => OutlinedButton.icon(
        onPressed: () async {
          final d = await pickDay(c, value ?? c.desk.now, future: future);
          if (d != null && c.mounted) onChange(d);
        },
        icon: const Icon(Icons.calendar_today_outlined, size: 17),
        label: Text('$label · ${value == null ? c.t('Choose date','انتخاب تاریخ') : c.date(value!)}'),
      );
}

class PeriodButton extends StatelessWidget {
  final Period period;
  final ValueChanged<Period> change;
  const PeriodButton(this.period, this.change, {super.key});
  @override
  Widget build(BuildContext c) => OutlinedButton.icon(
        icon: const Icon(Icons.date_range_outlined, size: 18),
        label: Text(
          '${c.date(period.from, short: true)} – ${c.date(period.to, short: true)}',
        ),
        onPressed: () async {
          final today = day(c.desk.now);
          final choice =
              await choose(c, c.t('Reporting period', 'بازهٔ گزارش'), {
            0: c.t('Today', 'امروز'),
            1: c.t('This week', 'این هفته'),
            2: c.t('This month', 'این ماه'),
            3: c.t('Last month', 'ماه قبل'),
            4: c.t('Custom dates', 'بازهٔ دلخواه'),
          });
          if (!c.mounted || choice == null) return;
          final month = monthPeriod(c.book, today);
          switch (choice) {
            case 0:
              change(Period(today, today));
            case 1:
              change(Period(firstWeek(today, c.book.weekStart), today));
            case 2:
              change(month);
            case 3:
              final prev = DateTime(
                  month.from.year, month.from.month, month.from.day - 1);
              change(
                Period(firstMonth(prev, c.book.data['calendar'] == 'jalali'),
                    prev),
              );
            case 4:
              final from = await pickDay(c, period.from);
              if (!c.mounted || from == null) return;
              final to = await pickDay(c, period.to);
              if (to == null || !c.mounted) return;
              if (to.isBefore(from)) {
                ScaffoldMessenger.of(c).showSnackBar(
                  SnackBar(
                    content: Text(
                      c.t(
                        'End date must follow the start.',
                        'پایان باید پس از شروع باشد.',
                      ),
                    ),
                  ),
                );
                return;
              }
              change(Period(from, to));
          }
        },
      );
}
