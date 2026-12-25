import 'package:flutter/foundation.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

import '../data/content.dart';
import '../data/settings.dart';
import '../data/store.dart';
import 'study_card.dart';

typedef Clock = DateTime Function();

/// The learner's state: deck, lessons, settings. Screens listen to this.
class Study extends ChangeNotifier {
  Study._(this.course, this._store, this._clock);

  final Course course;
  final Store _store;
  final Clock _clock;

  final Map<String, StudyCard> _cards = {};
  Json _days = {}, _units = {};
  Settings _settings = const Settings();
  late fsrs.Scheduler _scheduler, _preview;

  /// How far ahead a learning card may be shown when nothing else is left.
  static const learnAhead = Duration(minutes: 20);

  static Future<Study> open(
    Course course,
    Store store, {
    Clock clock = DateTime.now,
  }) async {
    final s = Study._(course, store, clock);
    await s._load();
    return s;
  }

  Future<void> _load() async {
    _cards.clear();
    for (final j in await _store.cards()) {
      final c = StudyCard.fromJson(j, course.items);
      if (c != null) _cards[c.id] = c;
    }
    _days = await _store.meta('days');
    _units = await _store.meta('units');
    _useSettings(Settings.fromJson(await _store.meta('settings')));
  }

  void _useSettings(Settings s) {
    _settings = s;
    _scheduler = fsrs.Scheduler(desiredRetention: s.retention);
    _preview = fsrs.Scheduler(
      desiredRetention: s.retention,
      enableFuzzing: false,
    );
  }

  // --- Settings -----------------------------------------------------------

  Settings get settings => _settings;

  Future<void> updateSettings(Settings s) async {
    _useSettings(s);
    notifyListeners();
    await _store.putMeta('settings', s.toJson());
  }

  // --- Lessons ------------------------------------------------------------

  bool isDone(String unitId) => (_units[unitId] as Map?)?['done'] != null;

  /// The step to reopen a half-finished lesson at.
  int stepOf(String unitId) => (_units[unitId] as Map?)?['step'] as int? ?? 0;

  Future<void> saveStep(String unitId, int step) async {
    _units = {
      ..._units,
      unitId: {...?_units[unitId] as Map?, 'step': step},
    };
    notifyListeners();
    await _store.putMeta('units', _units);
  }

  /// First available lesson that isn't finished, in course order.
  Unit? get nextUnit {
    for (final u in course.units) {
      if (!isDone(u.id)) return u;
    }
    return null;
  }

  /// Marks the lesson finished and puts its words into the deck.
  /// Returns how many items were new. With [addCards] false (the learner
  /// already knows it) only the mark is kept.
  Future<int> finishUnit(Unit unit, {bool addCards = true}) async {
    final today = dayKey(_clock());
    final added = <StudyCard>[];
    var count = 0;
    if (addCards) {
      var order = _cards.values.fold(0, (m, c) => c.order > m ? c.order : m);
      for (final item in unit.items) {
        final fresh = [
          StudyCard(
            item: item,
            unitId: unit.id,
            direction: Direction.recognise,
            order: ++order,
          ),
          if (!item.isLetter)
            StudyCard(
              item: item,
              unitId: unit.id,
              direction: Direction.recall,
              order: ++order,
            ),
        ].where((c) => !_cards.containsKey(c.id)).toList();
        if (fresh.isNotEmpty) count++;
        added.addAll(fresh);
      }
      for (final c in added) {
        _cards[c.id] = c;
      }
      _days = {..._days, today: (_days[today] as int? ?? 0)};
    }
    _units = {
      ..._units,
      unit.id: {'done': (_units[unit.id] as Map?)?['done'] ?? today, 'step': 0},
    };
    notifyListeners();
    await _store.putCards({for (final c in added) c.id: c.toJson()});
    await _store.putMeta('units', _units);
    await _store.putMeta('days', _days);
    return count;
  }

  // --- Review -------------------------------------------------------------

  bool get hasCards => _cards.isNotEmpty;

  StudyCard? _sibling(StudyCard c) =>
      _cards['${c.item.id}:${(c.direction == Direction.recall ? Direction.recognise : Direction.recall).code}'];

  /// The other direction was asked today, so this one would be too easy.
  bool _siblingSeen(StudyCard c, String today) => _sibling(c)?.lastDay == today;

  /// New cards for the rest of today. Up to half go to the other direction of
  /// words already known; letters and words take turns for the rest, so 47
  /// letters don't hold back the first lesson for a week.
  ///
  /// Rebuilt after every answer, so the shares count what today already brought.
  List<StudyCard> _newQueue(String today) {
    final limit = _settings.newPerDay;
    var recalls = 0, letters = 0, words = 0;
    for (final c in _cards.values.where((c) => c.introducedDay == today)) {
      if (c.direction == Direction.recall) {
        recalls++;
      } else if (c.item.isLetter) {
        letters++;
      } else {
        words++;
      }
    }
    final ready =
        _cards.values
            .where(
              (c) =>
                  c.isNew &&
                  !_siblingSeen(c, today) &&
                  (c.direction == Direction.recognise ||
                      (_sibling(c)?.isFamiliar ?? true)),
            )
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order));
    final recallQueue = [
      for (final c in ready)
        if (c.direction == Direction.recall) c,
    ];
    final letterQueue = [
      for (final c in ready)
        if (c.item.isLetter) c,
    ];
    final wordQueue = [
      for (final c in ready)
        if (!c.item.isLetter && c.direction == Direction.recognise) c,
    ];
    final out = <StudyCard>[];
    while (recalls + letters + words < limit) {
      final other = letterQueue.isNotEmpty || wordQueue.isNotEmpty;
      if (recallQueue.isNotEmpty && (recalls < (limit + 1) ~/ 2 || !other)) {
        out.add(recallQueue.removeAt(0));
        recalls++;
      } else if (letterQueue.isNotEmpty &&
          (letters <= words || wordQueue.isEmpty)) {
        out.add(letterQueue.removeAt(0));
        letters++;
      } else if (wordQueue.isNotEmpty) {
        out.add(wordQueue.removeAt(0));
        words++;
      } else {
        break;
      }
    }
    return out;
  }

  List<StudyCard> _reviewQueue(DateTime now, String today) {
    final end = dayEnd(now);
    return _cards.values
        .where(
          (c) =>
              c.memory?.state == fsrs.State.review &&
              c.memory!.due.isBefore(end) &&
              !_siblingSeen(c, today),
        )
        .toList()
      ..sort((a, b) => a.memory!.due.compareTo(b.memory!.due));
  }

  List<StudyCard> get _learning =>
      _cards.values.where((c) => c.isLearning).toList()
        ..sort((a, b) => a.memory!.due.compareTo(b.memory!.due));

  /// What is left today: cards to repeat and new cards.
  ({int due, int fresh}) get counts {
    final now = _clock(), today = dayKey(now), end = dayEnd(now);
    return (
      due:
          _learning.where((c) => c.memory!.due.isBefore(end)).length +
          _reviewQueue(now, today).length,
      fresh: _newQueue(today).length,
    );
  }

  /// The card to ask now, or null when today's session is over.
  StudyCard? nextCard() {
    final now = _clock(), today = dayKey(now);
    final learning = _learning;
    if (learning.isNotEmpty && !learning.first.memory!.due.isAfter(now)) {
      return learning.first;
    }
    final reviews = _reviewQueue(now, today);
    if (reviews.isNotEmpty) return reviews.first;
    final fresh = _newQueue(today);
    if (fresh.isNotEmpty) return fresh.first;
    if (learning.isNotEmpty &&
        learning.first.memory!.due.isBefore(now.add(learnAhead))) {
      return learning.first;
    }
    return null;
  }

  fsrs.Card _memoryOf(StudyCard c, DateTime now) =>
      c.memory ?? fsrs.Card(cardId: c.order, due: now.toUtc());

  /// How long until the card returns for each answer.
  Map<fsrs.Rating, Duration> intervals(StudyCard c) {
    final now = _clock().toUtc();
    return {
      for (final r in fsrs.Rating.values)
        r: _preview
            .reviewCard(_memoryOf(c, now), r, reviewDateTime: now)
            .card
            .due
            .difference(now),
    };
  }

  Future<void> answer(StudyCard c, fsrs.Rating rating) async {
    final now = _clock(), today = dayKey(now);
    c.memory = _scheduler
        .reviewCard(_memoryOf(c, now), rating, reviewDateTime: now.toUtc())
        .card;
    c.introducedDay ??= today;
    c.lastDay = today;
    _days = {..._days, today: (_days[today] as int? ?? 0) + 1};
    notifyListeners();
    await _store.putAnswer(c.id, c.toJson(), {
      'card': c.id,
      'rating': rating.value,
      'at': now.toUtc().toIso8601String(),
    }, _days);
  }

  // --- This week ----------------------------------------------------------

  /// Monday to Sunday: did the learner study that day?
  List<bool> get week {
    final t = DateTime.parse(dayKey(_clock()));
    return [
      for (var i = 1; i <= 7; i++)
        _days.containsKey(
          dayKey(DateTime(t.year, t.month, t.day - t.weekday + i, 12)),
        ),
    ];
  }

  int get weekdayIndex => DateTime.parse(dayKey(_clock())).weekday - 1;

  /// Recounts after time has passed, for example when the app comes back next day.
  void refresh() => notifyListeners();

  // --- Backup -------------------------------------------------------------

  Future<String> exportBackup() => _store.exportBackup(_clock());

  Future<void> importBackup(String text) async {
    await _store.importBackup(
      text,
      validate: (cards, meta) {
        for (final c in cards) {
          StudyCard.fromJson(c, course.items);
        }
        Settings.fromJson(meta['settings'] ?? {});
        (meta['days'] ?? {}).values.cast<int>().toList();
        (meta['units'] ?? {}).values.cast<Map>().toList();
      },
    );
    await _load();
    notifyListeners();
  }
}
