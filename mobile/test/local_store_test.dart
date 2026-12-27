import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:daftar_workspace/app/controller.dart';
import 'package:daftar_workspace/data/repository.dart';
import 'package:daftar_workspace/domain/business.dart';
import 'package:daftar_workspace/core/format.dart';

void main() {
  test('localized digits and date view do not reinterpret amounts', () {
    expect(fixedInput('۱٬۲۳۴٫۵۰', 2), 123450);
    expect(fixedInput('١٢٫٥', 2), 1250);
    expect(fixedInput('1,5', 2), isNull);
    expect(fixedInput('2.001', 2), isNull);
    expect(dateText(DateTime(2024, 3, 20), true), '۱ فروردین ۱۴۰۳');
    expect(fixed(123450, 2, fa: true, group: true), '۱٬۲۳۴٫۵۰');
  });
  test(
      'regional preview and week boundaries do not depend on interface language',
      () async {
    final instant = DateTime.utc(2026, 12, 26, 22, 45);
    final desk = DeskController(MemoryRepository(), clock: () => instant);
    await desk.load();
    await desk.openSample();
    await desk.edit(
        Ability.business,
        (b) => b.data.addAll({
              'calendar': 'gregorian',
              'zone': 'tehran',
              'weekStart': DateTime.sunday
            }));
    final b = desk.book;
    expect(day(desk.now), DateTime(2026, 12, 27));
    expect(firstWeek(desk.now, b.weekStart), DateTime(2026, 12, 27));
    final month = monthPeriod(b, desk.now);
    await desk.language(true);
    expect(desk.book.weekStart, DateTime.sunday);
    expect(monthPeriod(desk.book, desk.now).from, month.from);
    expect(firstWeek(desk.now, desk.book.weekStart), DateTime(2026, 12, 27));
    expect(calendarExample(DateTime(2024, 3, 20), 'jalali', false), '1403/1/1');
    expect(reportingWeekStart(null, 'jalali'), DateTime.saturday);
    desk.dispose();
  });
  test('atomic failures, repeated operation identity, restart and role guard',
      () async {
    final r = MemoryRepository();
    final c = DeskController(r, clock: () => DateTime(2026, 12, 27));
    await c.load();
    await c.openSample();
    final n = c.book.docs.length;
    void expense(Book b) => b.expense('General', 'Test', 100, 0, '', c.now);
    r.fail = true;
    await expectLater(
        c.edit(Ability.expense, expense), throwsA(isA<FileSystemException>()));
    expect(c.book.docs.length, n);
    r.fail = false;
    await c.edit(Ability.expense, expense, operation: 'once');
    await c.edit(Ability.expense, expense, operation: 'once');
    expect(c.book.docs.length, n + 1);
    final again = DeskController(r);
    await again.load();
    expect(again.book.docs.length, n + 1);
    final sales = again.book.members.firstWhere((m) => m.role == Role.sales);
    await again.enter('sample', sales.id);
    await expectLater(
        again.edit(Ability.expense, expense), throwsA(isA<RuleError>()));
    expect(again.book.visibleDocs(DocKind.purchase), isEmpty);
  });
  test('failed second sale line never posts the first stock issue', () async {
    final r = MemoryRepository();
    final c = DeskController(r);
    await c.load();
    await c.openSample();
    final item = c.book.items.first;
    final before = c.book.moves.length;
    await expectLater(
        c.edit(
            Ability.sale,
            (b) => b.post(
                kind: DocKind.sale,
                party: 'Customer',
                entry: [
                  TradeLine(item.id, 1000, 100),
                  TradeLine(item.id, 999999000, 100)
                ],
                site: 'Studio',
                paid: 0,
                method: '',
                date: c.now)),
        throwsA(isA<RuleError>()));
    expect(c.book.moves.length, before);
  });
  test('device repository retains committed generations', () async {
    final dir = await Directory.systemTemp.createTemp('daftar-test-');
    addTearDown(() => dir.delete(recursive: true));
    final repo = DeviceRepository(directory: () async => dir);
    final c = DeskController(repo);
    await c.load();
    await c.openSample();
    await c.language(true);
    final next = DeskController(repo);
    await next.load();
    expect(next.ready, isTrue);
    expect(next.book.name, 'Narin Paperworks');
    expect(next.fa, isTrue);
  });
}
