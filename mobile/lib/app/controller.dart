import 'package:flutter/foundation.dart';
import '../data/repository.dart';
import '../domain/business.dart';

class DeskController extends ChangeNotifier {
  final WorkspaceRepository repo;
  final DateTime Function() clock;
  DeskController(this.repo,
      {DateTime Function()? clock, bool initiallyPersian = false})
      : clock = clock ?? DateTime.now {
    if (initiallyPersian) _root['lang'] = 'fa';
  }
  Json _root = {
    'schema': 1,
    'generation': 0,
    'books': <Json>[],
    'active': '',
    'lang': 'en',
    'theme': 'light',
    'setup': <String, dynamic>{},
  };
  bool ready = false, busy = false;
  Object? loadError;
  List<Book> get books =>
      (_root['books'] as List).cast<Json>().map(Book.new).toList();
  String get active => _root['active'];
  Book get book => books.firstWhere((b) => b.id == active);
  bool get fa => _root['lang'] == 'fa';
  String get theme => _root['theme'];
  Json get setup => _root['setup'] as Json;
  DateTime get now {
    final instant = clock();
    if (active.isEmpty) return instant;
    return businessClock(instant, book.data['zone'] ?? 'device');
  }

  Future<void> load() async {
    try {
      final saved = await repo.read();
      if (saved != null) {
        if (saved['active'] is! String ||
            !['light', 'dark', 'system'].contains(saved['theme']) ||
            !['en', 'fa'].contains(saved['lang']) ||
            saved['books'] is! List ||
            saved['setup'] is! Json)
          throw const FormatException('Invalid workspace');
        _root = saved;
      }
      if (active.isNotEmpty) {
        final b = book;
        final member = b.members
            .where((m) => m.active && m.id == b.data['member'])
            .firstOrNull;
        if (member == null)
          _root['active'] = '';
        else
          b.refreshAlerts(now);
      }
      loadError = null;
      ready = true;
    } catch (e) {
      loadError = e;
      ready = false;
    }
    notifyListeners();
  }

  Future<void> _write(void Function(Json) fn) async {
    require(
      ready && !busy,
      'A save is in progress. Try again shortly.',
      'ذخیره‌سازی در حال انجام است.',
    );
    busy = true;
    notifyListeners();
    try {
      final next = copyJson(_root);
      fn(next);
      next['generation'] = (next['generation'] as int) + 1;
      await repo.write(next);
      _root = next;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> edit(
    Ability permission,
    void Function(Book) change, {
    String? operation,
  }) async {
    final id = active;
    final time = now;
    await _write((next) {
      final b = Book(
        (next['books'] as List).cast<Json>().firstWhere((j) => j['id'] == id),
      );
      b.check(permission);
      if (operation != null && b.strings('ops').contains(operation)) return;
      change(b);
      if (operation != null) (b.data['ops'] as List).add(operation);
      b.refreshAlerts(time);
    });
  }

  Future<void> openSample() => _write((next) {
        final list = next['books'] as List;
        if (!list.any((b) => b['id'] == 'sample'))
          list.add(sampleBook(clock()).data);
        next['active'] = 'sample';
      });
  Future<void> enter(String id, String member) => _write((next) {
        final b = Book(
          (next['books'] as List).cast<Json>().firstWhere((b) => b['id'] == id),
        );
        require(
          b.members.any((m) => m.id == member && m.active),
          'Member is disabled.',
          'عضو غیرفعال است.',
        );
        b.data['member'] = member;
        next['active'] = id;
      });
  Future<void> signOut() => _write((next) => next['active'] = '');
  Future<void> language(bool persian) =>
      _write((next) => next['lang'] = persian ? 'fa' : 'en');
  Future<void> appearance(String theme) =>
      _write((next) => next['theme'] = theme);
  Future<void> saveSetup(Json values) =>
      _write((next) => next['setup'] = values);
  Future<void> beginAnotherWorkspace() => _write((next) {
        final current = book;
        current.check(Ability.business);
        require(
            (next['setup'] as Json).isEmpty,
            'Finish the saved setup from the welcome screen first.',
            'ابتدا راه‌اندازی ذخیره‌شده را از صفحهٔ ورود کامل کنید.');
        next['setup'] = {
          'stage': 'business',
          'name': current.actor.name,
          'email': current.actor.email,
          'currency': current.currency,
          'calendar': current.data['calendar'] ?? 'gregorian',
          'zone': current.data['zone'] ?? 'device',
          'weekStart': current.weekStart
        };
        next['active'] = '';
      });
  Future<void> createBook(Book b) => _write((next) {
        require(
          !(next['books'] as List).any((x) => x['id'] == b.id),
          'Workspace already exists.',
          'فضای کاری وجود دارد.',
        );
        (next['books'] as List).add(b.data);
        next['active'] = b.id;
        next['setup'] = <String, dynamic>{};
      });
}
