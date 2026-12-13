import 'package:flutter/widgets.dart';

/// Tells the screens under it that the app plays without saving
/// (RN-COM-114), so what would spend is shown disabled (RN-ECO-37).
class WithoutSaving extends InheritedWidget {
  /// Says [active] to [child].
  const WithoutSaving({required this.active, required super.child, super.key});

  /// Whether the app plays without saving.
  final bool active;

  /// Whether the app above [context] plays without saving.
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WithoutSaving>()?.active ??
      false;

  @override
  bool updateShouldNotify(WithoutSaving oldWidget) =>
      active != oldWidget.active;
}
