import 'content.dart';

class Settings {
  const Settings({
    this.newPerDay = 10,
    this.retention = 0.9,
    this.fourButtons = false,
    this.typing = false,
    this.autoplay = true,
    this.reminder = false,
    this.reminderMinutes = 19 * 60,
  });

  final int newPerDay;
  final double retention;
  final bool fourButtons, typing, autoplay, reminder;

  /// Minutes after midnight.
  final int reminderMinutes;

  Settings copyWith({
    int? newPerDay,
    double? retention,
    bool? fourButtons,
    bool? typing,
    bool? autoplay,
    bool? reminder,
    int? reminderMinutes,
  }) => Settings(
    newPerDay: newPerDay ?? this.newPerDay,
    retention: retention ?? this.retention,
    fourButtons: fourButtons ?? this.fourButtons,
    typing: typing ?? this.typing,
    autoplay: autoplay ?? this.autoplay,
    reminder: reminder ?? this.reminder,
    reminderMinutes: reminderMinutes ?? this.reminderMinutes,
  );

  Json toJson() => {
    'newPerDay': newPerDay,
    'retention': retention,
    'fourButtons': fourButtons,
    'typing': typing,
    'autoplay': autoplay,
    'reminder': reminder,
    'reminderMinutes': reminderMinutes,
  };

  factory Settings.fromJson(Json j) {
    const d = Settings();
    return Settings(
      newPerDay: (j['newPerDay'] as int? ?? d.newPerDay).clamp(0, 100),
      retention: ((j['retention'] as num?)?.toDouble() ?? d.retention).clamp(
        0.8,
        0.97,
      ),
      fourButtons: j['fourButtons'] as bool? ?? d.fourButtons,
      typing: j['typing'] as bool? ?? d.typing,
      autoplay: j['autoplay'] as bool? ?? d.autoplay,
      reminder: j['reminder'] as bool? ?? d.reminder,
      reminderMinutes: (j['reminderMinutes'] as int? ?? d.reminderMinutes)
          .clamp(0, 1439),
    );
  }
}
