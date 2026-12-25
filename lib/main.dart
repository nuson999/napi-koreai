import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart';

import 'data/content.dart';
import 'data/store.dart';
import 'scope.dart';
import 'screens/home.dart';
import 'services/audio.dart';
import 'services/database.dart';
import 'services/reminder.dart';
import 'services/sharing.dart';
import 'srs/study.dart';
import 'strings.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Napi Koreai',
    ], await rootBundle.loadString('LICENSE'));
    // The bundled clips were generated with this model.
    yield LicenseEntryWithLineBreaks(const [
      'PulipTTS',
    ], await rootBundle.loadString('assets/licenses/pulip-tts.txt'));
  });
  runApp(const App());
}

class App extends StatefulWidget {
  const App({super.key, this.open = _openStudy});
  final Future<Study> Function() open;

  static Future<Study> _openStudy() async {
    final course = await Course.load();
    return Study.open(course, Store(await openAppDatabase()));
  }

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  final _audio = Audio(), _reminder = Reminder(), _sharing = Sharing();
  late Future<Study> _study = _open();
  Study? _opened;

  Future<Study> _open() async {
    final s = await widget.open();
    _opened = s;
    await _reminder.apply(s.settings);
    return s;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _opened?.refresh();
    if (state == AppLifecycleState.paused) _audio.stop();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _study,
    builder: (context, snap) {
      final study = snap.data;
      Widget app(Widget home) => MaterialApp(
        title: S.appName,
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        locale: const Locale('hu', 'HU'),
        supportedLocales: const [Locale('hu', 'HU')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: home,
      );
      if (snap.hasError) {
        return app(
          _LoadFailed(onRetry: () => setState(() => _study = _open())),
        );
      }
      if (study == null) {
        return app(
          const Scaffold(body: Center(child: CircularProgressIndicator())),
        );
      }
      return Scope(
        study: study,
        audio: _audio,
        reminder: _reminder,
        sharing: _sharing,
        child: app(const HomeScreen()),
      );
    },
  );
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(S.loadFailed),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text(S.retry)),
        ],
      ),
    ),
  );
}
