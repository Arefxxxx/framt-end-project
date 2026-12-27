import 'dart:async';
import 'package:flutter/material.dart';
import '../domain/business.dart';
import 'context.dart';
import 'android/workspace.dart';
import 'windows/workspace.dart';

class WorkspaceShell extends StatefulWidget {
  const WorkspaceShell({super.key});
  @override
  State<WorkspaceShell> createState() => _ShellState();
}

class _ShellState extends State<WorkspaceShell> with WidgetsBindingObserver {
  Timer? timer;
  DateTime? lastDay;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(minutes: 1), (_) => rollover());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    super.dispose();
  }

  Future<void> rollover() async {
    if (!mounted || context.desk.active == '' || context.desk.busy) return;
    final today = day(context.desk.now);
    if (lastDay != null && lastDay != today) {
      final saved = await runLocal(
          context, () => context.desk.edit(Ability.personal, (_) {}),
          notify: false);
      if (saved && mounted) lastDay = today;
    } else {
      lastDay = today;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) rollover();
  }

  @override
  Widget build(BuildContext c) {
    lastDay ??= day(c.desk.now);
    return Theme.of(c).platform == TargetPlatform.windows
        ? const WindowsWorkspace()
        : const AndroidWorkspace();
  }
}
