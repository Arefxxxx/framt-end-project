import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../domain/business.dart';

abstract interface class WorkspaceRepository {
  Future<Json?> read();
  Future<void> write(Json data);
}

/// Two complete generations. Write and flush a temporary file before a rename;
/// the last committed generation is never removed during the next save.
class DeviceRepository implements WorkspaceRepository {
  final Future<Directory> Function() directory;
  DeviceRepository({Future<Directory> Function()? directory})
      : directory = directory ?? getApplicationSupportDirectory;
  Future<File> _slot(int i) async => File(
        '${(await directory()).path}${Platform.pathSeparator}daftar-v1-$i.json',
      );
  @override
  Future<Json?> read() async {
    final snapshots = <Json>[];
    bool found = false;
    for (var i = 0; i < 2; i++) {
      final f = await _slot(i);
      if (!await f.exists()) continue;
      found = true;
      try {
        final j = jsonDecode(await f.readAsString()) as Json;
        if (j['schema'] == 1 && j['generation'] is int && j['books'] is List)
          snapshots.add(j);
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    if (snapshots.isEmpty) {
      if (found)
        throw const FormatException('No readable workspace generation');
      return null;
    }
    snapshots.sort(
      (a, b) => (b['generation'] as int).compareTo(a['generation'] as int),
    );
    return snapshots.first;
  }

  @override
  Future<void> write(Json data) async {
    final dest = await _slot((data['generation'] as int) % 2);
    await dest.parent.create(recursive: true);
    final tmp = File('${dest.path}.next');
    await tmp.writeAsString(jsonEncode(data), flush: true);
    await tmp.rename(dest.path);
  }
}

class MemoryRepository implements WorkspaceRepository {
  Json? snapshot;
  bool fail = false;
  @override
  Future<Json?> read() async => snapshot == null ? null : copyJson(snapshot!);
  @override
  Future<void> write(Json data) async {
    if (fail) throw const FileSystemException('Test failure');
    snapshot = copyJson(data);
  }
}
