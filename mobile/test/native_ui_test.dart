import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daftar_workspace/app/app.dart';
import 'package:daftar_workspace/app/controller.dart';
import 'package:daftar_workspace/data/repository.dart';

void main() {
  testWidgets('wide workspace navigates to a validated product editor',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c =
        DeskController(MemoryRepository(), clock: () => DateTime(2026, 12, 27));
    await c.load();
    await c.openSample();
    await tester.pumpWidget(DaftarApp(c));
    await tester.pumpAndSettle();
    expect(find.text('Business overview'), findsOneWidget);
    await tester.tap(find.text('Catalog').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add item'));
    await tester.pumpAndSettle();
    expect(find.text('New catalog item'), findsOneWidget);
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Save'));
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Review the highlighted fields.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
  testWidgets('sample entry opens the same catalog using workspace search',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c =
        DeskController(MemoryRepository(), clock: () => DateTime(2026, 12, 27));
    await c.load();
    await tester.pumpWidget(DaftarApp(c));
    await tester.pumpAndSettle();
    expect(c.books, isEmpty);
    await tester.tap(find.text('Explore sample workspace'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search Narin Paperworks'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'LN-014');
    await tester.pump();
    await tester.tap(find.text('Linen journal').last);
    await tester.pumpAndSettle();
    expect(find.text('Item details'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
  testWidgets(
      'compact Persian workspace has native bottom destinations and RTL',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c =
        DeskController(MemoryRepository(), clock: () => DateTime(2026, 12, 27));
    await c.load();
    await c.openSample();
    await c.language(true);
    await tester.pumpWidget(DaftarApp(c));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(Directionality.of(tester.element(find.byType(NavigationBar))),
        TextDirection.rtl);
    await tester.tap(find.text('بیشتر').last);
    await tester.pumpAndSettle();
    expect(find.text('همهٔ بخش‌ها'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
