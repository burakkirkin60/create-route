import 'package:flutter/widgets.dart';

import 'route_planner_controller.dart';

/// Makes a [RoutePlannerController] available to the widgets below it and
/// rebuilds the widgets that depend on it when the controller changes.
class RoutePlannerScope extends InheritedNotifier<RoutePlannerController> {
  const RoutePlannerScope({
    super.key,
    required RoutePlannerController controller,
    required super.child,
  }) : super(notifier: controller);

  /// Returns the controller and rebuilds [context] when it changes.
  static RoutePlannerController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<RoutePlannerScope>();
    assert(scope != null, 'No RoutePlannerScope found in the widget tree.');
    return scope!.notifier!;
  }

  /// Returns the controller without rebuilding [context] when it changes.
  /// Use this in callbacks such as button handlers.
  static RoutePlannerController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<RoutePlannerScope>();
    assert(scope != null, 'No RoutePlannerScope found in the widget tree.');
    return scope!.notifier!;
  }
}
