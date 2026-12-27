import 'package:flutter/material.dart';

/// Safe-window dimensions are distinct from the space left for a ledger.
abstract final class DesktopLayout {
  static const rail = 72.0, sidebar = 224.0, gap = 24.0;
  static double margin(double width) => width < 600
      ? 16
      : width < 1200
          ? 24
          : 32;
  static bool canPin(double width) =>
      width >= 840 && width - sidebar - 2 * margin(width) >= 640;
  static bool collapsed(double width, bool? preference) =>
      !canPin(width) || (preference ?? width < 1200);
  static bool split(double contentWidth, double textSize) =>
      contentWidth >= 1000 && textSize <= 22;
  static bool windows(BuildContext c) =>
      Theme.of(c).platform == TargetPlatform.windows;
}

/// Each Windows section has its own navigation stack and find targets. Hidden
/// sections and covered routes never receive the current view's Ctrl+F.
class SectionFind {
  final _targets = <Object, bool Function()>{};
  final _panes = <Object, bool Function()>{};
  void attach(Object key, bool Function() find,
      {required bool Function() closePane}) {
    _targets[key] = find;
    _panes[key] = closePane;
  }

  void detach(Object key) {
    _targets.remove(key);
    _panes.remove(key);
  }

  bool closePane() => _panes.values.toList().any((close) => close());
  bool invoke() => _targets.values.toList().any((find) => find());
}

class WindowsSection extends InheritedWidget {
  final SectionFind find;
  final double windowWidth;
  final void Function(Route<dynamic>, String) describe;
  const WindowsSection(
      {super.key,
      required this.find,
      required this.windowWidth,
      required this.describe,
      required super.child});
  static WindowsSection? maybeOf(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<WindowsSection>();
  @override
  bool updateShouldNotify(WindowsSection old) =>
      old.find != find || old.windowWidth != windowWidth;
}
