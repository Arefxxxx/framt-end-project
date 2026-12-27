import 'package:flutter/material.dart';
import '../domain/business.dart';
import '../features/catalog/catalog.dart';
import '../features/dashboard/overview.dart';
import '../features/insights/attention.dart';
import '../features/insights/reports.dart';
import '../features/inventory/inventory.dart';
import '../features/production/production.dart';
import '../features/settings/settings.dart';
import '../features/settings/team.dart';
import '../features/transactions/details.dart';
import '../features/transactions/history.dart';
import '../shared/layout.dart';
import 'context.dart';
import 'controller.dart';

enum Destination {
  overview,
  sales,
  purchases,
  expenses,
  catalog,
  inventory,
  production,
  reports,
  advice,
  alerts,
  team,
  settings,
  more
}

extension DestinationInfo on Destination {
  String label(BuildContext c) => c.t(
      [
        'Overview',
        'Sales',
        'Purchases',
        'Expenses',
        'Catalog',
        'Inventory',
        'Production',
        'Reports',
        'Recommendations',
        'Notifications',
        'Team',
        'Settings',
        'More'
      ][index],
      [
        'نمای کلی',
        'فروش',
        'خرید',
        'هزینه‌ها',
        'فهرست اقلام',
        'موجودی',
        'تولید',
        'گزارش‌ها',
        'پیشنهادها',
        'اعلان‌ها',
        'تیم',
        'تنظیمات',
        'بیشتر'
      ][index]);
  IconData get icon => [
        Icons.space_dashboard_outlined,
        Icons.sell_outlined,
        Icons.shopping_bag_outlined,
        Icons.receipt_long_outlined,
        Icons.category_outlined,
        Icons.layers_outlined,
        Icons.account_tree_outlined,
        Icons.analytics_outlined,
        Icons.lightbulb_outline,
        Icons.notifications_outlined,
        Icons.group_outlined,
        Icons.tune,
        Icons.more_horiz
      ][index];
  bool allowed(Book b) => switch (this) {
        Destination.sales =>
          b.actor.role.financial || b.actor.role == Role.sales,
        Destination.purchases =>
          b.actor.role.financial || (b.stock && b.actor.role == Role.inventory),
        Destination.expenses || Destination.reports => b.actor.role.financial,
        Destination.inventory => b.stock && b.actor.role != Role.sales,
        Destination.production =>
          (b.recipes || b.formulas.isNotEmpty) && b.actor.role != Role.sales,
        Destination.team => [Role.owner, Role.manager].contains(b.actor.role),
        _ => true
      };
  Widget page() => switch (this) {
        Destination.overview => const Overview(),
        Destination.sales => const HistoryPage(DocKind.sale),
        Destination.purchases => const HistoryPage(DocKind.purchase),
        Destination.expenses => const HistoryPage(DocKind.expense),
        Destination.catalog => const CatalogPage(),
        Destination.inventory => const InventoryPage(),
        Destination.production => const ProductionPage(),
        Destination.reports => const ReportsPage(),
        Destination.advice => const AdvicePage(),
        Destination.alerts => const AlertsPage(),
        Destination.team => const TeamPage(),
        Destination.settings => const SettingsPage(),
        Destination.more => const SizedBox.shrink()
      };
}

Route<dynamic> resolveRoute(RouteSettings settings, DeskController desk) {
  return MaterialPageRoute(
      settings: settings,
      builder: (c) {
        final uri = Uri.tryParse(settings.name ?? '');
        final s = uri?.pathSegments ?? [];
        if (desk.ready &&
            desk.active != '' &&
            s.length >= 3 &&
            s[0] == 'workspace' &&
            s[1] == desk.active) {
          final b = c.book,
              destination = Destination.values
                  .where((d) =>
                      d.name == s[2] && d != Destination.more && d.allowed(b))
                  .firstOrNull;
          if (destination != null) {
            if (s.length == 3)
              return Detail(destination.label(c), destination.page());
            if (s.length == 4) {
              if (destination == Destination.catalog &&
                  b.items.any((p) =>
                      p.id == s[3] &&
                      (b.actor.role != Role.sales || p.sellable)))
                return ItemDetails(s[3]);
              final k = {
                Destination.sales: DocKind.sale,
                Destination.expenses: DocKind.expense,
                Destination.purchases: DocKind.purchase
              }[destination];
              if (k != null && b.visibleDocs(k).any((d) => d.id == s[3]))
                return DocDetails(s[3]);
            }
          }
        }
        return Detail(
            c.t('Destination unavailable', 'مقصد در دسترس نیست'),
            Empty(
                c.t('This page is not available in this workspace.',
                    'صفحه در این فضای کاری در دسترس نیست.'),
                c.t('Return to a permitted section.',
                    'به یک بخش مجاز برگردید.'),
                action: TextButton(
                    onPressed: () => Navigator.popUntil(c, (r) => r.isFirst),
                    child: Text(c.t('Return', 'بازگشت')))));
      });
}
