// A Dart-only launcher. Flutter owns the unavoidable native host/build glue;
// it is generated in an isolated temporary build directory, never in source.
// From mobile/: dart tool/native.dart run windows (or: run android).
// --fetch opts into pub downloads; otherwise use the existing package cache.
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> args) async {
  if (args.length < 2 ||
      !['run', 'build'].contains(args[0]) ||
      !['android', 'windows'].contains(args[1])) {
    stderr.writeln(
        'Usage: dart tool/native.dart run|build android|windows [--fetch] [--device=ID]');
    exitCode = 64;
    return;
  }
  final platform = args[1];
  if (platform == 'windows' && !Platform.isWindows) {
    stderr.writeln(
        'A Windows host with the Flutter Windows desktop toolchain is required.');
    exitCode = 1;
    return;
  }
  final app = File.fromUri(Platform.script).parent.parent;
  final executable = Platform.isWindows ? 'flutter.bat' : 'flutter';
  Future<void> flutter(List<String> arguments, Directory cwd) async {
    final p = await Process.start(executable, arguments,
        workingDirectory: cwd.path,
        mode: ProcessStartMode.inheritStdio,
        runInShell: Platform.isWindows);
    final code = await p.exitCode;
    if (code != 0)
      throw ProcessException(
          executable, arguments, 'Flutter command failed', code);
  }

  Future<void> copyTree(Directory source, Directory target) async {
    await target.create(recursive: true);
    await for (final e in source.list(followLinks: false)) {
      final name = e.uri.pathSegments.where((v) => v.isNotEmpty).last;
      final path = '${target.path}${Platform.pathSeparator}$name';
      if (e is Directory) {
        await copyTree(e, Directory(path));
      } else if (e is File) {
        await e.copy(path);
      }
    }
  }

  Directory? temp;
  try {
    String? device;
    if (args.first == 'run') {
      final requested =
          args.where((s) => s.startsWith('--device=')).firstOrNull;
      if (platform == 'windows') {
        device = 'windows';
      } else if (requested != null) {
        device = requested.substring('--device='.length);
        if (!RegExp(r'^[A-Za-z0-9_.:-]+$').hasMatch(device)) {
          stderr.writeln('Invalid Android device ID.');
          exitCode = 64;
          return;
        }
      } else {
        final result = await Process.run(executable, ['devices', '--machine'],
            workingDirectory: app.path, runInShell: Platform.isWindows);
        if (result.exitCode != 0)
          throw ProcessException(
              executable, ['devices'], '${result.stderr}', result.exitCode);
        final devices = (jsonDecode(result.stdout as String) as List)
            .cast<Map<String, dynamic>>()
            .where((d) =>
                d['isSupported'] != false &&
                (d['targetPlatform'] as String? ?? '').startsWith('android'))
            .toList();
        if (devices.length != 1) {
          stderr.writeln(devices.isEmpty
              ? 'No connected Android device found.'
              : 'Choose an Android device with --device=ID:');
          for (final d in devices) {
            stderr.writeln('${d['id']} · ${d['name']}');
          }
          exitCode = 64;
          return;
        }
        device = devices.single['id'] as String;
      }
    }
    temp = await Directory.systemTemp.createTemp('daftar-native-');
    final host = Directory('${temp.path}/daftar_workspace');
    // --no-pub prevents resolution of the sample project's dependencies.
    await flutter([
      'create',
      '--no-pub',
      '--empty',
      '--platforms=$platform',
      '--org=app.daftar',
      '--project-name=daftar_workspace',
      host.path
    ], temp);
    for (final folder in ['lib', 'assets']) {
      await copyTree(
          Directory('${app.path}/$folder'), Directory('${host.path}/$folder'));
    }
    await File('${app.path}/pubspec.yaml').copy('${host.path}/pubspec.yaml');
    final lock = File('${app.path}/pubspec.lock');
    if (await lock.exists()) await lock.copy('${host.path}/pubspec.lock');
    stderr.writeln(args.contains('--fetch')
        ? 'Dependency download permitted for this build.'
        : 'Resolving from your existing Flutter/pub cache (--offline).');
    await flutter(
        ['pub', 'get', if (!args.contains('--fetch')) '--offline'], host);
    if (args[0] == 'run') {
      await flutter(['run', '--no-pub', '-d', device!], host);
    } else {
      await flutter([
        'build',
        platform == 'android' ? 'apk' : 'windows',
        '--no-pub',
        '--release'
      ], host);
      final out = Directory(
          '${app.path}/build/native/$platform-${DateTime.now().millisecondsSinceEpoch}');
      await out.create(recursive: true);
      if (platform == 'android') {
        await File('${host.path}/build/app/outputs/flutter-apk/app-release.apk')
            .copy('${out.path}/app-release.apk');
      } else {
        final build = Directory('${host.path}/build/windows');
        Directory? release;
        await for (final e in build.list(recursive: true, followLinks: false)) {
          if (e is File &&
              e.path.endsWith('daftar_workspace.exe') &&
              e.parent.path.endsWith('Release')) {
            release = e.parent;
            break;
          }
        }
        if (release == null)
          throw const FileSystemException('Windows release output not found');
        await copyTree(release, out);
      }
      stdout.writeln('Native build output: ${out.path}');
    }
  } on ProcessException catch (e) {
    stderr.writeln(e);
    exitCode = e.errorCode > 0 ? e.errorCode : 1;
  } on FormatException catch (e) {
    stderr.writeln(
        'Could not read the Flutter device list. Specify --device=ID.');
    exitCode = 1;
  } on FileSystemException catch (e) {
    stderr.writeln(e);
    exitCode = 1;
  } finally {
    if (temp != null && await temp.exists()) await temp.delete(recursive: true);
  }
}
