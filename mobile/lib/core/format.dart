import 'package:shamsi_date/shamsi_date.dart';
import '../domain/business.dart';

String digits(String s, bool fa) => fa
    ? s.replaceAllMapped(RegExp('[0-9]'), (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)])
    : s;
int? fixedInput(String text, int places) {
  final s = normalize(text).replaceAll('٬', ',').replaceAll('٫', '.');
  if (!RegExp(r'^-?(?:\d+|\d{1,3}(?:,\d{3})+)(?:\.\d+)?$').hasMatch(s))
    return null;
  final parts = s.replaceAll(',', '').replaceAll('-', '').split('.');
  if (parts.length == 2 && parts[1].length > places) return null;
  final n = int.tryParse(
    parts.first + (parts.length == 2 ? parts.last : '').padRight(places, '0'),
  );
  return n == null || n < 0 || n > 9007199254740991
      ? null
      : s.startsWith('-')
          ? -n
          : n;
}

String fixed(
  int value,
  int places, {
  bool fa = false,
  bool group = false,
  bool trim = false,
}) {
  final raw = value.abs().toString().padLeft(places + 1, '0');
  var head = raw.substring(0, raw.length - places);
  if (group)
    head = head.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => fa ? '٬' : ',',
    );
  var frac = places == 0 ? '' : raw.substring(raw.length - places);
  if (trim) frac = frac.replaceFirst(RegExp(r'0+$'), '');
  return digits(
    '${value < 0 ? '-' : ''}$head${frac.isEmpty ? '' : '${fa ? '٫' : '.'}$frac'}',
    fa,
  );
}

String moneyText(int? n, String code, bool fa, {bool symbol = true}) {
  if (n == null) return fa ? 'نامشخص' : 'Unavailable';
  final v = fixed(n, code == 'JPY' ? 0 : 2, fa: fa, group: true);
  final sign = {'GBP': '£', 'USD': r'$', 'EUR': '€', 'JPY': '¥'}[code];
  return '\u2066${symbol && sign != null ? '$sign$v' : '$v $code'}\u2069';
}

const enMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const faMonths = [
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
];
String dateText(
  DateTime d,
  bool fa, {
  bool short = false,
  bool numeric = false,
}) {
  if (fa) {
    final j = Jalali.fromDateTime(d);
    return digits(
      numeric
          ? '${j.year}/${j.month}/${j.day}'
          : '${j.day} ${faMonths[j.month - 1]}${short ? '' : ' ${j.year}'}',
      true,
    );
  }
  return numeric
      ? '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}'
      : '${d.day} ${enMonths[d.month - 1]}${short ? '' : ' ${d.year}'}';
}

DateTime firstMonth(DateTime d, bool persian) {
  if (!persian) return DateTime(d.year, d.month);
  final j = Jalali.fromDateTime(d);
  return day(Jalali(j.year, j.month, 1).toDateTime());
}

Period monthPeriod(Book b, DateTime today) =>
    Period(firstMonth(today, b.data['calendar'] == 'jalali'), today);

/// Compact regional preview, using independent calendar and digit choices.
String calendarExample(DateTime d, String calendar, bool fa) {
  final j = calendar == 'jalali' ? Jalali.fromDateTime(d) : null;
  return digits(
      '${j?.year ?? d.year}/${j?.month ?? d.month}/${j?.day ?? d.day}', fa);
}
