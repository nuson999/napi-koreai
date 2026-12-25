import 'package:flutter/widgets.dart';

import 'services/audio.dart';
import 'services/reminder.dart';
import 'services/sharing.dart';
import 'srs/study.dart';

/// Hands the app's shared objects to every screen and rebuilds on study changes.
class Scope extends InheritedNotifier<Study> {
  const Scope({
    super.key,
    required Study study,
    required this.audio,
    required this.reminder,
    required this.sharing,
    required super.child,
  }) : super(notifier: study);

  final Audio audio;
  final Reminder reminder;
  final Sharing sharing;

  Study get study => notifier!;

  /// Listens: the caller rebuilds when the study state changes.
  static Scope of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<Scope>()!;

  /// Doesn't listen; for callbacks and initState.
  static Scope read(BuildContext c) =>
      c.getInheritedWidgetOfExactType<Scope>()!;
}
