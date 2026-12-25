import 'package:material_ui/material_ui.dart';

import '../data/settings.dart';
import '../scope.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late final Future<String> _version = Scope.read(context).sharing.version();

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _set(Settings s) => Scope.read(context).study.updateSettings(s);

  Future<void> _setReminder(bool on) async {
    final scope = Scope.read(context);
    if (on && !await scope.reminder.allow()) {
      if (mounted) _say(S.reminderDenied);
      return;
    }
    final s = scope.study.settings.copyWith(reminder: on);
    await scope.study.updateSettings(s);
    await scope.reminder.apply(s);
  }

  Future<void> _pickTime() async {
    final scope = Scope.read(context);
    final m = scope.study.settings.reminderMinutes;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
    );
    if (t == null) return;
    final s = scope.study.settings.copyWith(
      reminderMinutes: t.hour * 60 + t.minute,
    );
    await scope.study.updateSettings(s);
    await scope.reminder.apply(s);
  }

  Future<void> _export() async {
    final scope = Scope.read(context);
    try {
      await scope.sharing.saveBackup(
        await scope.study.exportBackup(),
        DateTime.now(),
      );
    } catch (e) {
      debugPrint('Export: $e');
      if (mounted) _say(S.exportFailed);
    }
  }

  Future<void> _import() async {
    final scope = Scope.read(context);
    try {
      final text = await scope.sharing.pickBackup();
      if (text == null || !mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(S.import),
          content: const Text(S.importAsk),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(S.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(S.restore),
            ),
          ],
        ),
      );
      if (ok != true) return;
      await scope.study.importBackup(text);
      await scope.reminder.apply(scope.study.settings);
      if (mounted) _say(S.importOk);
    } catch (e) {
      debugPrint('Import: $e');
      if (mounted) _say(S.importBad);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = Scope.of(context);
    final s = scope.study.settings;
    final text = Theme.of(context).textTheme;
    final time = TimeOfDay(
      hour: s.reminderMinutes ~/ 60,
      minute: s.reminderMinutes % 60,
    );

    Widget head(String t) => Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 4),
      child: Text(t, style: text.titleMedium?.copyWith(color: C.jade)),
    );
    Widget toggle(
      String title,
      String? body,
      bool value,
      ValueChanged<bool> on,
    ) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: body == null ? null : Text(body),
      value: value,
      onChanged: on,
    );
    Widget choice<T>(
      String title,
      String? body,
      T value,
      Map<T, String> options,
      ValueChanged<T> on,
    ) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.bodyLarge),
          if (body != null)
            Text(body, style: text.bodyMedium?.copyWith(color: C.muted)),
          const SizedBox(height: 8),
          SegmentedButton<T>(
            showSelectedIcon: false,
            // A restored backup may hold a value without its own button.
            emptySelectionAllowed: !options.containsKey(value),
            segments: [
              for (final e in options.entries)
                ButtonSegment(value: e.key, label: Text(e.value)),
            ],
            selected: {if (options.containsKey(value)) value},
            onSelectionChanged: (v) => on(v.first),
          ),
        ],
      ),
    );
    Widget action(String title, String? body, VoidCallback on) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: body == null ? null : Text(body),
      trailing: const Icon(Icons.chevron_right_rounded, color: C.muted),
      onTap: on,
    );

    return PageBody(
      children: [
        Text(S.tabSettings, style: text.headlineSmall),
        head(S.setReview),
        choice(S.newPerDay, null, s.newPerDay, {
          for (final n in const [5, 10, 15, 20]) n: '$n',
        }, (v) => _set(s.copyWith(newPerDay: v))),
        choice(S.retention, S.retentionBody, s.retention, {
          0.85: '85%',
          0.9: '90%',
          0.95: '95%',
        }, (v) => _set(s.copyWith(retention: v))),
        toggle(
          S.fourButtons,
          S.fourButtonsBody,
          s.fourButtons,
          (v) => _set(s.copyWith(fourButtons: v)),
        ),
        toggle(
          S.typing,
          S.typingBody,
          s.typing,
          (v) => _set(s.copyWith(typing: v)),
        ),
        toggle(
          S.autoplay,
          null,
          s.autoplay,
          (v) => _set(s.copyWith(autoplay: v)),
        ),
        if (scope.reminder.supported) ...[
          head(S.setReminder),
          toggle(S.reminder, null, s.reminder, _setReminder),
          if (s.reminder)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(S.reminderTime),
              trailing: Text(time.format(context), style: text.titleMedium),
              onTap: _pickTime,
            ),
        ],
        head(S.setData),
        action(S.export, S.exportBody, _export),
        action(S.import, null, _import),
        head(S.setAbout),
        const SizedBox(height: 6),
        Text(S.aiNotice, style: text.bodyMedium),
        const SizedBox(height: 16),
        Text(S.sources, style: text.titleMedium),
        const SizedBox(height: 4),
        Text(S.sourcesBody, style: text.bodyMedium),
        const SizedBox(height: 8),
        FutureBuilder(
          future: _version,
          builder: (context, snap) => action(
            S.licences,
            snap.hasData ? S.version(snap.data!) : null,
            () => showLicensePage(context: context, applicationName: S.appName),
          ),
        ),
      ],
    );
  }
}
