import 'package:flutter/material.dart';
import '../core/format.dart';
import '../domain/business.dart';
import 'controller.dart';

class DeskScope extends InheritedNotifier<DeskController> {
  const DeskScope({
    super.key,
    required DeskController desk,
    required super.child,
  }) : super(notifier: desk);
}

extension DeskContext on BuildContext {
  DeskController get desk =>
      dependOnInheritedWidgetOfExactType<DeskScope>()!.notifier!;
  Book get book => desk.book;
  bool get fa => desk.fa;
  String t(String en, String persian) => fa ? persian : en;
  String money(int? n) => moneyText(n, book.currency, fa);
  String qty(int n) => fixed(n, 3, fa: fa, group: true, trim: true);
  String date(DateTime date, {bool short = false}) => dateText(
        date,
        fa,
        short: short,
        numeric: desk.active.isNotEmpty && book.prefs['numericDate'] == true,
      );
  ColorScheme get colors => Theme.of(this).colorScheme;
  String roleName(Role r) => t(
        [
          'Owner',
          'Manager',
          'Accountant',
          'Inventory manager',
          'Salesperson',
        ][r.index],
        ['مالک', 'مدیر', 'حسابدار', 'مدیر انبار', 'فروشنده'][r.index],
      );
  String itemKind(ItemKind k) => t(
        ['Goods', 'Raw material', 'Finished product', 'Service'][k.index],
        ['کالا', 'مادهٔ اولیه', 'محصول نهایی', 'خدمت'][k.index],
      );
  String docName(DocKind k) => t(
        ['Sale', 'Purchase', 'Expense'][k.index],
        ['فروش', 'خرید', 'هزینه'][k.index],
      );
  String flowName(StockFlow f) => t(
        [
          'Opening stock',
          'Receipt',
          'Transfer',
          'Count adjustment',
          'Issue',
          'Sale',
          'Finished output',
          'Material use',
          'Return',
        ][f.index],
        [
          'موجودی اول دوره',
          'دریافت',
          'انتقال',
          'اصلاح شمارش',
          'خروج',
          'فروش',
          'تولید',
          'مصرف مواد',
          'مرجوعی',
        ][f.index],
      );
  String paymentStatus(Doc d) => d.voided
      ? t('Voided', 'باطل')
      : d.due < 0
          ? t('Credit balance', 'بستانکار')
          : d.due == 0
              ? t('Settled', 'تسویه‌شده')
              : d.paid > 0
                  ? t('Part-paid', 'پرداخت جزئی')
                  : t('Unpaid', 'پرداخت‌نشده');
  String deliveryName(Doc d) => switch (book.delivery(d)) {
        'received' => t('Received', 'دریافت‌شده'),
        'partial' => t('Part received', 'دریافت جزئی'),
        'waiting' => t('To receive', 'در انتظار دریافت'),
        'closed' => t('Closed with credit', 'بسته با برگشت'),
        _ => t('No stock receipt', 'بدون دریافت کالا'),
      };
}

Future<T?> openPage<T>(BuildContext c, Widget w) =>
    Navigator.of(c).push<T>(MaterialPageRoute<T>(builder: (_) => w));

/// Keep the current ledger visible behind a desktop editor; Android keeps a
/// native full-screen route with room for the keyboard. Both share one form.
Future<T?> openEditor<T>(BuildContext c, Widget editor,
    {bool withReview = false}) {
  if (Theme.of(c).platform != TargetPlatform.windows)
    return openPage<T>(c, editor);
  if (MediaQuery.sizeOf(c).width < 840 ||
      MediaQuery.textScalerOf(c).scale(16) > 24) {
    return Navigator.of(c, rootNavigator: true)
        .push<T>(MaterialPageRoute<T>(builder: (_) => editor));
  }
  final content = KeyedSubtree(key: GlobalKey(), child: editor);
  return showDialog<T>(
      context: c,
      barrierDismissible: false,
      builder: (d) {
        if (MediaQuery.sizeOf(d).width < 840 ||
            MediaQuery.textScalerOf(d).scale(16) > 24)
          return Material(child: content);
        return Dialog(
            clipBehavior: Clip.antiAlias,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxWidth: withReview ? 1080 : 744, maxHeight: 880),
                child: content));
      });
}

Future<bool> confirm(
  BuildContext c,
  String title,
  String detail, {
  String? action,
}) async =>
    await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: Text(detail),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(d, false),
            child: Text(c.t('Cancel', 'انصراف')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(action ?? c.t('Confirm', 'تأیید')),
          ),
        ],
      ),
    ) ??
    false;
String problem(BuildContext c, Object e) => e is RuleError
    ? c.t(e.en, e.fa)
    : c.t(
        'Could not complete the local operation. Your saved data is unchanged.',
        'عملیات محلی انجام نشد. داده‌های ذخیره‌شده تغییر نکردند.',
      );
Future<bool> runLocal(
  BuildContext c,
  Future<void> Function() fn, {
  bool notify = true,
}) async {
  try {
    await fn();
    if (c.mounted && notify)
      ScaffoldMessenger.of(c).showSnackBar(
        SnackBar(
          content: Text(c.t('Saved on this device', 'در این دستگاه ذخیره شد')),
        ),
      );
    return true;
  } catch (e) {
    if (c.mounted)
      await showDialog<void>(
        context: c,
        builder: (d) => AlertDialog(
          title: Text(c.t('Action not completed', 'عملیات انجام نشد')),
          content: Text(problem(c, e)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: Text(c.t('Go back', 'بازگشت')),
            ),
          ],
        ),
      );
    return false;
  }
}
