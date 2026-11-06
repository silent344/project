import 'package:flutter/material.dart';
import '../controllers/family_controller.dart';

class FamilyScope extends InheritedNotifier<FamilyController> {
  const FamilyScope({
    super.key,
    required FamilyController controller,
    required super.child,
  }) : super(notifier: controller);

  static FamilyController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<FamilyScope>();
    assert(scope != null, 'No FamilyScope found in context');
    return scope!.notifier!;
  }

  static FamilyController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<FamilyScope>();
    assert(scope != null, 'No FamilyScope found in context');
    return scope!.notifier!;
  }
}
