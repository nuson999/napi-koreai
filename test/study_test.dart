import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' show Rating, State;
import 'package:napi_koreai/data/content.dart';
import 'package:napi_koreai/data/store.dart';
import 'package:napi_koreai/srs/study.dart';
import 'package:napi_koreai/srs/study_card.dart';

import 'helpers.dart';

/// Answers everything the session offers, waiting out short learning steps.
Future<List<StudyCard>> session(
  Study s,
  TestClock clock, {
  Rating rating = Rating.good,
}) async {
  final seen = <StudyCard>[];
  for (var guard = 0; guard < 500; guard++) {
    final c = s.nextCard();
    if (c == null) return seen;
    seen.add(c);
    await s.answer(c, rating);
    clock.add(const Duration(seconds: 20));
  }
  fail('The session never ended');
}

void main() {
  test('the study day changes at four in the morning', () {
    expect(dayKey(DateTime(2027, 1, 1, 3, 59)), '2026-12-31');
    expect(dayKey(DateTime(2027, 1, 1, 4)), '2027-01-01');
    expect(dayEnd(DateTime(2027, 1, 1, 3, 59)), DateTime(2027, 1, 1, 4));
    expect(dayEnd(DateTime(2027, 1, 1, 4)), DateTime(2027, 1, 2, 4));
  });

  test('finishing a lesson adds each word once', () async {
    final (s, _, _) = await openStudy();
    final u = s.unit('1a-01');
    expect(s.nextUnit!.id, 'hangul');
    expect(await s.finishUnit(u), 30);
    expect(s.isDone('1a-01'), isTrue);
    expect(await s.finishUnit(u), 0);
  });

  test('skipping Hangul marks it done without cards', () async {
    final (s, _, _) = await openStudy();
    await s.finishUnit(s.unit('hangul'), addCards: false);
    expect(s.hasCards, isFalse);
    expect(s.nextUnit!.id, '1a-01');
  });

  test('ten new cards a day, no more', () async {
    final (s, clock, _) = await openStudy();
    await s.finishUnit(s.unit('1a-01'));
    expect(s.counts, (due: 0, fresh: 10));
    final seen = await session(s, clock);
    expect(seen.map((c) => c.id).toSet(), hasLength(10));
    expect(s.counts.fresh, 0);

    clock.now = DateTime(2027, 1, 5, 10);
    expect(s.counts.fresh, 10);
  });

  test('letters and words share the daily limit', () async {
    final (s, clock, _) = await openStudy();
    await s.finishUnit(s.unit('hangul'));
    await s.finishUnit(s.unit('1a-01'));
    final ids = {for (final c in await session(s, clock)) c};
    expect(ids.where((c) => c.item.isLetter).length, 5);
    expect(ids.where((c) => !c.item.isLetter).length, 5);
  });

  test('the other direction waits until the word is familiar', () async {
    final (s, clock, _) = await openStudy();
    await s.finishUnit(s.unit('1a-01'));
    final firstRecall = <String, int>{};
    final familiar = <String>{};
    for (var day = 0; day < 40; day++) {
      clock.now = DateTime(2027, 1, 4 + day, 10);
      final before = {...familiar};
      final today = await session(s, clock);
      for (final c in today) {
        if (c.direction == Direction.recall) {
          firstRecall.putIfAbsent(c.item.id, () => day);
          expect(before, contains(c.item.id), reason: '${c.id} came too early');
        }
      }
      // Never both directions of one word on the same day.
      final ids = {for (final c in today) c.id};
      expect(ids.map((i) => i.split(':').first).toSet(), hasLength(ids.length));
      familiar.addAll([
        for (final c in today)
          if (c.direction == Direction.recognise && c.isFamiliar) c.item.id,
      ]);
    }
    expect(firstRecall, hasLength(30));
  });

  test('known words never crowd out more than half of the new cards', () async {
    final (s, clock, _) = await openStudy();
    await s.finishUnit(s.unit('hangul'));
    await s.finishUnit(s.unit('1a-01'));
    for (var day = 0; day < 8; day++) {
      clock.now = DateTime(2027, 1, 4 + day, 10);
      final today = {for (final c in await session(s, clock)) c}
          .where((c) => c.introducedDay == dayKey(clock.now));
      expect(today, hasLength(10));
      expect(
        today.where((c) => c.direction == Direction.recall).length,
        lessThanOrEqualTo(5),
      );
    }
  });

  test('a forgotten card comes back within the session', () async {
    final (s, clock, _) = await openStudy();
    await s.finishUnit(s.unit('1a-01'));
    final c = s.nextCard()!;
    await s.answer(c, Rating.again);
    clock.add(const Duration(minutes: 2));
    expect(s.nextCard()!.id, c.id);
  });

  test('intervals grow while answers stay right', () async {
    final (s, clock, _) = await openStudy();
    await s.finishUnit(s.unit('1a-01'));
    final c = s.nextCard()!;
    var last = Duration.zero;
    for (var i = 0; i < 6; i++) {
      await s.answer(c, Rating.good);
      final gap = c.memory!.due.difference(clock.now);
      if (c.memory!.state == State.review) {
        expect(gap, greaterThan(last));
        last = gap;
      }
      clock.now = c.memory!.due.toLocal();
    }
    expect(last, greaterThan(const Duration(days: 60)));
  });

  test('higher target memory means shorter gaps', () async {
    final (s, clock, _) = await openStudy();
    await s.finishUnit(s.unit('1a-01'));
    final c = s.nextCard()!;
    for (var i = 0; i < 4; i++) {
      await s.answer(c, Rating.good);
      clock.now = c.memory!.due.toLocal();
    }
    Duration good(double r) {
      s.updateSettings(s.settings.copyWith(retention: r));
      return s.intervals(c)[Rating.good]!;
    }

    expect(good(0.95), lessThan(good(0.9)));
    expect(good(0.9), lessThan(good(0.85)));
  });

  test('progress survives a restart', () async {
    final (s, clock, db) = await openStudy();
    await s.finishUnit(s.unit('1a-01'));
    await session(s, clock);
    await s.saveStep('hangul', 3);
    await s.updateSettings(s.settings.copyWith(newPerDay: 15, typing: true));

    final again = await Study.open(
      await Course.load(DiskBundle()),
      Store(db),
      clock: clock.call,
    );
    expect(again.isDone('1a-01'), isTrue);
    expect(again.stepOf('hangul'), 3);
    expect(again.settings.newPerDay, 15);
    expect(again.settings.typing, isTrue);
    expect(again.counts, s.counts);
    expect(again.week, s.week);
  });

  test('the week starts on Monday', () async {
    final (s, clock, _) = await openStudy(
      at: DateTime(2027, 1, 6, 10),
    ); // Wednesday
    await s.finishUnit(s.unit('1a-01'));
    expect(s.weekdayIndex, 2);
    expect(s.week, [false, false, true, false, false, false, false]);
    clock.now = DateTime(2027, 1, 11, 10);
    expect(s.week, everyElement(isFalse));
  });

  test('a backup moves everything to another phone', () async {
    final (a, clock, _) = await openStudy();
    await a.finishUnit(a.unit('1a-01'));
    await session(a, clock);
    final text = await a.exportBackup();

    final (b, _, _) = await openStudy(at: clock.now);
    await b.finishUnit(b.unit('hangul'));
    await b.importBackup(text);
    expect(b.isDone('hangul'), isFalse);
    expect(b.isDone('1a-01'), isTrue);
    expect(b.counts, a.counts);
    expect(
      jsonDecode(await b.exportBackup())['cards'],
      jsonDecode(text)['cards'],
    );
  });

  test('a broken backup changes nothing', () async {
    final (s, _, _) = await openStudy();
    await s.finishUnit(s.unit('1a-01'));
    final good = jsonDecode(await s.exportBackup()) as Json;
    final firstCard = (good['cards'] as Map).keys.first as String;
    final broken = <String>[
      'not json',
      '[]',
      '{}',
      jsonEncode({...good, 'version': 99}),
      jsonEncode({...good, 'log': null}),
      jsonEncode({
        ...good,
        'cards': {
          firstCard: {...good['cards'][firstCard] as Map, 'dir': 'x'},
        },
      }),
      jsonEncode({
        ...good,
        'cards': {
          firstCard: {
            ...good['cards'][firstCard] as Map,
            'memory': {'state': 7},
          },
        },
      }),
      jsonEncode({
        ...good,
        'meta': {
          'days': {'2027-01-04': 'many'},
        },
      }),
      jsonEncode({
        ...good,
        'meta': {
          'settings': {'newPerDay': 'ten'},
        },
      }),
    ];
    for (final text in broken) {
      await expectLater(
        s.importBackup(text),
        throwsFormatException,
        reason: text.substring(0, text.length.clamp(0, 60)),
      );
      expect(s.isDone('1a-01'), isTrue);
      expect(s.counts.fresh, 10);
    }
  });
}
