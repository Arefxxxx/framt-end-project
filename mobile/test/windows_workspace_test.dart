import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daftar_workspace/app/app.dart';
import 'package:daftar_workspace/app/controller.dart';
import 'package:daftar_workspace/app/windows/sidebar.dart';
import 'package:daftar_workspace/data/repository.dart';
import 'package:daftar_workspace/domain/business.dart';
import 'package:daftar_workspace/features/transactions/trade_review.dart';
import 'package:daftar_workspace/shared/desktop.dart';
import 'package:daftar_workspace/shared/windows_ledger.dart';

final windows = TargetPlatformVariant.only(TargetPlatform.windows);
final date = DateTime(2026, 12, 27, 12);
Finder keyed(String value) => find.byKey(ValueKey(value));
Finder get search => find
    .descendant(
        of: find.byType(WindowsLedger).first, matching: find.byType(TextField))
    .first;
Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> resize(WidgetTester t, double width, {double height = 900}) async {
  t.view.physicalSize = Size(width, height);
  await t.pumpAndSettle();
}

Future<void> sample(WidgetTester t, Future<void> Function(DeskController) use,
    {double width = 1480, Role role = Role.owner, bool fa = false}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = Size(width, 900);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final desk = DeskController(MemoryRepository(), clock: () => date);
  await desk.load();
  await desk.openSample();
  await desk.enter(
      desk.book.id, desk.book.members.firstWhere((m) => m.role == role).id);
  if (fa) await desk.language(true);
  try {
    await t.pumpWidget(DaftarApp(desk));
    await t.pumpAndSettle();
    await use(desk);
  } finally {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    desk.dispose();
  }
}

void main() {
  test('pin budgets safe-window chrome and gutters, not just the window class',
      () {
    expect(DesktopLayout.canPin(839), isFalse);
    expect(DesktopLayout.canPin(911), isFalse);
    expect(DesktopLayout.canPin(912), isTrue);
    expect(DesktopLayout.collapsed(1100, null), isTrue);
    expect(DesktopLayout.collapsed(1200, null), isFalse);
    expect(DesktopLayout.collapsed(880, false), isTrue);
    expect(DesktopLayout.collapsed(1440, true), isTrue);
    expect(DesktopLayout.split(999, 16), isFalse);
    expect(DesktopLayout.split(1000, 16), isTrue);
    expect(DesktopLayout.split(1400, 32), isFalse);
  });
  testWidgets(
      'small Windows uses a labeled menu, then overlay, optional pin and remembered rail',
      (t) => sample(t, (desk) async {
            expect(find.byType(NavigationBar), findsNothing);
            await tap(t, find.text('Menu'));
            expect(find.byType(Drawer), findsOneWidget);
            await tap(t, keyed('side-purchases'));
            expect(find.byType(Drawer), findsNothing);
            await resize(t, 880);
            expect(t.getSize(find.byType(WorkspaceSidebar)).width, 72);
            await tap(t, find.byTooltip('Open full menu'));
            expect(find.byType(Drawer), findsOneWidget);
            await tap(
                t,
                find.descendant(
                    of: find.byType(Drawer),
                    matching: keyed('side-purchases')));
            await resize(t, 1000);
            await tap(t, find.byTooltip('Expand sidebar'));
            expect(t.getSize(find.byType(WorkspaceSidebar)).width, 224);
            await resize(t, 880);
            expect(t.getSize(find.byType(WorkspaceSidebar)).width, 72);
            await resize(t, 1440);
            await tap(t, find.text('Collapse sidebar'));
            expect(t.getSize(find.byType(WorkspaceSidebar)).width, 72);
            final restored = DeskController(desk.repo, clock: () => date);
            await restored.load();
            expect(restored.book.prefs['compactNav'], true);
            restored.dispose();
          }, width: 550),
      variant: windows);
  testWidgets(
      'bill inspection and settlement preserve search, section, receipt balance and stock',
      (t) => sample(t, (desk) async {
            final bill =
                    desk.book.docs.singleWhere((d) => d.external == 'AP-1048'),
                ref = bill.id;
            final moves = desk.book.moves.length,
                delivery = desk.book.delivery(bill),
                received = desk.book.received(bill.lines.first.id);
            await tap(t, keyed('side-purchases'));
            expect(find.text('Payment status'), findsOneWidget);
            expect(find.text('Receipt status'), findsOneWidget);
            await tap(t, find.widgetWithText(ChoiceChip, 'To receive'));
            await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
            await t.sendKeyEvent(LogicalKeyboardKey.keyF);
            await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
            await t.pump();
            expect(t.widget<TextField>(search).focusNode!.hasFocus, isTrue);
            await t.enterText(search, 'AP-1048');
            await t.pumpAndSettle();
            expect(find.text('Indigo Works'), findsNothing);
            await tap(t, keyed('ledger-row-$ref'));
            final pane = keyed('inspector-$ref');
            expect(pane, findsOneWidget);
            expect(t.getRect(pane).left,
                greaterThan(t.getRect(keyed('ledger-row-$ref')).right));
            await tap(
                t,
                find.descendant(
                    of: pane, matching: find.text('Record payment')));
            expect(find.byType(Dialog), findsOneWidget);
            final repo = desk.repo as MemoryRepository;
            repo.fail = true;
            await tap(t, find.widgetWithText(FilledButton, 'Save'));
            expect(
                find.text(
                    'Could not complete the local operation. Your saved data is unchanged.'),
                findsOneWidget);
            expect(desk.book.doc(ref).due, bill.due);
            repo.fail = false;
            await tap(t, find.widgetWithText(FilledButton, 'Save'));
            expect(desk.book.doc(ref).due, 0);
            expect(desk.book.moves.length, moves);
            expect(desk.book.delivery(desk.book.doc(ref)), delivery);
            expect(desk.book.received(bill.lines.first.id), received);
            expect(pane, findsOneWidget);
            await tap(t, keyed('side-catalog'));
            await tap(t, keyed('side-purchases'));
            expect(t.widget<TextField>(search).controller!.text, 'AP-1048');
            expect(pane, findsOneWidget);
            await resize(t, 860);
            expect(pane, findsNothing);
            await tap(t, keyed('ledger-row-$ref'));
            expect(find.text('Document lines'), findsOneWidget);
            await tap(t, find.byTooltip('Back · Alt+Left'));
            expect(t.widget<TextField>(search).controller!.text, 'AP-1048');
            await resize(t, 1480);
            expect(pane, findsOneWidget);
          }),
      variant: windows);
  testWidgets(
      'receipt-only RTL inspection has quantities, mirrored panes and no financial columns or actions',
      (t) => sample(t, (desk) async {
            final handle = t.ensureSemantics();
            try {
              await tap(t, keyed('side-purchases'));
              expect(keyed('side-sales'), findsNothing);
              expect(keyed('side-expenses'), findsNothing);
              expect(find.text('باقیماندهٔ دریافت'), findsOneWidget);
              expect(find.text('وضعیت پرداخت'), findsNothing);
              final ref =
                  desk.book.docs.singleWhere((d) => d.external == 'AP-1048').id;
              await tap(t, keyed('ledger-row-$ref'));
              final pane = keyed('inspector-$ref');
              expect(t.getRect(pane).right,
                  lessThan(t.getRect(keyed('ledger-row-$ref')).left));
              expect(find.text('دریافت / تطبیق'), findsOneWidget);
              expect(find.text('ثبت پرداخت'), findsNothing);
              expect(find.textContaining('£'), findsNothing);
              expect(find.bySemanticsLabel(RegExp('£|GBP')), findsNothing);
              expect(
                  desk.book.received(desk.book.doc(ref).lines.first.id), 10000);
            } finally {
              handle.dispose();
            }
          }, role: Role.inventory, fa: true),
      variant: windows);
  testWidgets(
      'full detail stays in its Windows section stack when visiting another section',
      (t) => sample(t, (desk) async {
            await tap(t, keyed('side-purchases'));
            final ref =
                desk.book.docs.firstWhere((d) => d.external == 'IW-208').id;
            await tap(t, keyed('ledger-row-$ref'));
            await tap(t, find.byTooltip('Open full detail'));
            await tap(t, keyed('side-catalog'));
            await tap(t, keyed('side-purchases'));
            expect(find.text('Linked receipts'), findsOneWidget);
            expect(find.byType(WindowsLedger), findsNothing);
            await tap(t, find.byTooltip('Back · Alt+Left'));
            expect(keyed('inspector-$ref'), findsOneWidget);
          }),
      variant: windows);
  testWidgets(
      'wide trade review shows the unsaved form, saving a draft does not post a sale',
      (t) => sample(t, (desk) async {
            final documents = desk.book.docs.length,
                stock = desk.book.moves.length;
            await tap(t, keyed('side-sales'));
            await tap(t, find.text('New sale'));
            final review = find.byType(TradeReview);
            expect(t.getSize(review).width, 304);
            final payment =
                find.widgetWithText(TextFormField, 'Payment recorded · GBP');
            await t.ensureVisible(payment);
            await t.enterText(payment, '12.00');
            await t.pumpAndSettle();
            expect(find.text('Check the payment amount.'), findsOneWidget);
            await resize(t, 700);
            expect(find.byType(Dialog), findsNothing);
            expect(t.widget<TextFormField>(payment).controller!.text, '12.00');
            await resize(t, 1480);
            expect(t.getSize(review).width, 304);
            await tap(t, find.widgetWithText(OutlinedButton, 'Save draft'));
            expect(desk.book.docs.length, documents);
            expect(desk.book.moves.length, stock);
            await tap(t, find.widgetWithText(ChoiceChip, 'Drafts'));
            await tap(t, find.text('Resume draft'));
            expect(t.widget<TextFormField>(payment).controller!.text, '12.00');
            expect(review, findsOneWidget);
          }),
      variant: windows);
  testWidgets(
      'large type drops the detail pane and keeps a full-page editor reachable',
      (t) => sample(t, (desk) async {
            t.platformDispatcher.textScaleFactorTestValue = 2;
            addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
            await t.pumpAndSettle();
            await tap(t, keyed('side-purchases'));
            final ref =
                desk.book.docs.singleWhere((d) => d.external == 'AP-1048').id;
            await tap(t, keyed('ledger-row-$ref'));
            expect(keyed('inspector-$ref'), findsNothing);
            expect(find.text('Document lines'), findsOneWidget);
            await tap(t, find.text('Page actions'));
            await tap(t, find.text('Record payment'));
            expect(find.byType(Dialog), findsNothing);
            expect(find.text('Record local payment'), findsOneWidget);
            await t.ensureVisible(find.widgetWithText(FilledButton, 'Save'));
            expect(t.takeException(), isNull);
          }),
      variant: windows);
  testWidgets(
      'ledger breakpoints follow available content on both sides of a pin change',
      (t) => sample(t, (desk) async {
            await tap(t, keyed('side-purchases'));
            expect(find.text('Payment status'),
                findsNothing); // 879 - 72 - 48 = 759.
            await resize(t, 880);
            expect(find.text('Payment status'), findsOneWidget);
            expect(find.text('Date'), findsNothing);
            await resize(t, 1144);
            expect(find.text('Date'), findsOneWidget); // C = 1024.
            await resize(t, 1200);
            expect(find.text('Date'),
                findsNothing); // Wider W; default sidebar costs 224.
          }, width: 879),
      variant: windows);
  testWidgets(
      'value sort and real pagination keep a long sales ledger usable',
      (t) => sample(t, (desk) async {
            final ids = <String>[];
            await desk.edit(Ability.sale, (b) {
              final item =
                  b.items.firstWhere((i) => i.kind == ItemKind.service);
              for (var i = 1; i <= 30; i++)
                ids.add(b
                    .post(
                        kind: DocKind.sale,
                        party: 'Ledger fixture',
                        entry: [TradeLine(item.id, 1000, i * 100)],
                        site: '',
                        paid: i * 100,
                        method: 'cash',
                        date: date)
                    .id);
            });
            await t.pumpAndSettle();
            await tap(t, keyed('side-sales'));
            await t.enterText(search, 'Ledger fixture');
            await t.pumpAndSettle();
            await tap(t, find.text('Document total'));
            expect(find.text('1–25 of 30'), findsOneWidget);
            expect(keyed('ledger-row-${ids.last}'), findsOneWidget);
            await tap(t, find.byTooltip('Next page'));
            expect(find.text('26–30 of 30'), findsOneWidget);
            expect(keyed('ledger-row-${ids.last}'), findsNothing);
            expect(keyed('ledger-row-${ids.first}'), findsOneWidget);
            await tap(t, keyed('ledger-row-${ids.first}'));
            expect(keyed('inspector-${ids.first}'), findsOneWidget);
            await tap(t, find.byTooltip('Close details pane'));
            expect(find.text('26–30 of 30'), findsOneWidget);
          }),
      variant: windows);
  testWidgets(
      'an inspected bill can leave the unpaid filter without showing stale money',
      (t) => sample(t, (desk) async {
            final bill =
                desk.book.docs.singleWhere((d) => d.external == 'AP-1048');
            await tap(t, keyed('side-purchases'));
            await tap(t, find.widgetWithText(ChoiceChip, 'Unpaid balance'));
            await tap(t, keyed('ledger-row-${bill.id}'));
            await desk.edit(Ability.settle, (b) {
              final d = b.doc(bill.id);
              b.settle(d, d.due, 'bank', date);
            });
            await t.pumpAndSettle();
            expect(keyed('ledger-row-${bill.id}'), findsNothing);
            expect(keyed('inspector-${bill.id}'), findsOneWidget);
            expect(find.text('This record no longer matches the list filter.'),
                findsOneWidget);
            expect(find.text('Record payment'), findsNothing);
            await tap(t, find.byTooltip('Close details pane'));
            expect(keyed('inspector-${bill.id}'), findsNothing);
          }),
      variant: windows);
}
