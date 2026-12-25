import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/settings.dart';
import '../strings.dart';

/// One optional notification a day.
class Reminder {
  final _plugin = FlutterLocalNotificationsPlugin();
  static const _id = 1;
  bool _ready = false;

  /// The browser preview has no scheduled notifications.
  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );
    _ready = true;
  }

  /// Asks for permission. False when the learner said no.
  Future<bool> allow() async {
    if (!supported) return false;
    await _init();
    return await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission() ??
        false;
  }

  /// Makes the schedule match the settings. Safe to call at every start, which
  /// also picks up a changed time zone.
  Future<void> apply(Settings s) async {
    if (!supported) return;
    try {
      await _init();
      await _plugin.cancel(id: _id);
      if (!s.reminder) return;
      tz.setLocalLocation(
        tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier),
      );
      final now = tz.TZDateTime.now(tz.local);
      var at = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        s.reminderMinutes ~/ 60,
        s.reminderMinutes % 60,
      );
      if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        id: _id,
        title: S.reminderText,
        body: S.reminderBody,
        scheduledDate: at,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails('daily', S.reminder),
        ),
        // Inexact needs no special alarm permission; a few minutes don't matter.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('Reminder: $e');
    }
  }
}
