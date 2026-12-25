import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napi_koreai/main.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:napi_koreai/screens/review.dart';
import 'package:napi_koreai/srs/study.dart';
import 'package:napi_koreai/strings.dart';
import 'package:napi_koreai/widgets/common.dart' show glue;

import 'helpers.dart';

/// The plugins have no device behind them here; their calls just return null.
void muteChannels() {
  PackageInfo.setMockInitialValues(
    appName: 'Napi Koreai',
    packageName: 'io.github.nuson999.koreai',
    version: '0.0.0',
    buildNumber: '0',
    buildSignature: '',
  );
  final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  for (final name in [
    'xyz.luan/audioplayers',
    'xyz.luan/audioplayers.global',
    'dexterous.com/flutter/local_notifications',
  ]) {
    m.setMockMethodCallHandler(MethodChannel(name), (c) async => null);
  }
}

Future<Study> pumpApp(
  WidgetTester t, {
  Future<void> Function(Study)? setUp,
  Size? size,
  double scale = 1,
}) async {
  muteChannels();
  t.view.physicalSize = size ?? const Size(360, 740);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  late Study study;
  await t.runAsync(() async {
    study = (await openStudy()).$1;
    await setUp?.call(study);
  });
  await t.pumpWidget(App(open: () async => study));
  await t.pumpAndSettle();
  return study;
}

Future<void> settle(WidgetTester t) async {
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('first start offers the Hangul lesson', (t) async {
    await pumpApp(t);
    expect(find.text(S.noCards), findsOneWidget);
    expect(find.text(glue('한글')), findsOneWidget);
    await t.tap(find.text(S.openLesson));
    await t.pumpAndSettle();
    expect(find.text(S.knowHangul), findsOneWidget);
  });

  testWidgets('every step of every lesson fits, small phone and large text', (
    t,
  ) async {
    final study = await pumpApp(t, size: const Size(320, 600), scale: 1.5);
    for (final u in study.course.units) {
      final nav = t.state<NavigatorState>(find.byType(Navigator).first);
      await t.tap(find.text(S.tabLessons));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text(u.titleHu),
        80,
        scrollable: find.byType(Scrollable).first,
      );
      // Found isn't enough: it may still be behind the bottom bar.
      await t.runAsync(
        () => Scrollable.ensureVisible(
          t.element(find.text(u.titleHu)),
          alignment: 0.5,
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text(u.titleHu));
      await t.pumpAndSettle();
      await t.tap(find.text(S.start));
      await t.pumpAndSettle();
      var steps = 1;
      while (find.text(S.next).evaluate().isNotEmpty) {
        await t.drag(find.byType(ListView).first, const Offset(0, -3000));
        await t.pumpAndSettle();
        await t.tap(find.text(S.next));
        await t.pumpAndSettle();
        steps++;
      }
      expect(steps, greaterThan(3));
      expect(t.takeException(), isNull);
      nav.pop();
      await t.pumpAndSettle();
    }
  });

  testWidgets('two buttons by default, four when asked for', (t) async {
    final study = await pumpApp(t, setUp: (s) => s.finishUnit(s.unit('1a-01')));
    await t.tap(find.text(S.startReview));
    await t.pumpAndSettle();
    expect(find.text(glue('안녕하세요')), findsOneWidget);
    await t.tap(find.text(S.showAnswer));
    await t.pumpAndSettle();
    expect(find.text(S.again), findsOneWidget);
    expect(find.text(S.good), findsOneWidget);
    expect(find.text(S.easy), findsNothing);

    await t.runAsync(
      () => study.updateSettings(study.settings.copyWith(fourButtons: true)),
    );
    await t.pumpAndSettle();
    expect(find.text(S.easy), findsOneWidget);

    await t.tap(find.text(S.good4));
    await settle(t);
    expect(find.text('저'), findsOneWidget);
  });

  testWidgets('settings change what is stored', (t) async {
    final study = await pumpApp(t);
    await t.tap(find.text(S.tabSettings));
    await t.pumpAndSettle();
    await t.tap(find.text('5'));
    await settle(t);
    expect(study.settings.newPerDay, 5);
  });

  test('Korean words stay whole, other text is untouched', () {
    expect(glue('저는 학생'), '저\u2060는 학\u2060생');
    expect(glue('Diák vagyok.'), 'Diák vagyok.');
  });

  test('typed answers ignore spaces and punctuation', () {
    expect(sameKorean('만나서반가워요', '만나서 반가워요'), isTrue);
    expect(sameKorean(' 안녕하세요? ', '안녕하세요'), isTrue);
    expect(sameKorean('안녕하새요', '안녕하세요'), isFalse);
  });
}
