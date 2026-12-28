import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Runs [fn] now, or right after the current frame if Flutter is in the
/// middle of building widgets.
///
/// Changing an Rx value while widgets are being built throws
/// "setState() or markNeedsBuild() called during build … Obx". Use this for
/// Rx changes that can be triggered from a build / route push / focus change
/// (text listeners, controller onInit side effects on shared state, etc.).
void runAfterBuild(VoidCallback fn) {
  final phase = SchedulerBinding.instance.schedulerPhase;
  if (phase == SchedulerPhase.persistentCallbacks || phase == SchedulerPhase.midFrameMicrotasks) {
    SchedulerBinding.instance.addPostFrameCallback((_) => fn());
  } else {
    fn();
  }
}
