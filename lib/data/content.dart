import 'dart:convert';

import 'package:flutter/services.dart';

typedef Json = Map<String, dynamic>;

List<T> _list<T>(dynamic v, T Function(Json) f) => [
  for (final e in (v as List? ?? const [])) f(e as Json),
];
List<String> _strings(dynamic v) => (v as List? ?? const []).cast<String>();

/// Something with a clip that can become a review card.
class Item {
  const Item({
    required this.id,
    required this.ko,
    required this.hu,
    this.pos,
    this.note,
    this.isLetter = false,
  });

  final String id, ko, hu;
  final String? pos, note;

  /// Hangul letters are only asked one way: letter to sound.
  final bool isLetter;
}

class LetterGroup {
  LetterGroup(Json j)
    : titleHu = j['titleHu'],
      intro = _strings(j['introHu']),
      letters = _list(
        j['letters'],
        (l) => Item(
          id: l['id'],
          ko: l['ko'],
          hu: l['hu'],
          note: l['tipHu'],
          isLetter: true,
        ),
      );
  final String titleHu;
  final List<String> intro;
  final List<Item> letters;
}

class ReadingWord {
  ReadingWord(Json j)
    : id = j['id'],
      ko = j['ko'],
      hu = j['hu'],
      read = j['readHu'];
  final String id, ko, hu, read;
}

class Example {
  Example(Json j)
    : id = j['id'],
      ko = j['ko'],
      hu = j['hu'],
      speaker = j['speaker'];
  final String id, ko, hu;
  final String? speaker;
}

class FormRow {
  FormRow(Json j)
    : when = j['whenHu'],
      form = j['form'],
      example = j['example'];
  final String when, form, example;
}

class GrammarPoint {
  GrammarPoint(Json j)
    : id = j['id'],
      titleKo = j['titleKo'],
      titleHu = j['titleHu'],
      body = _strings(j['bodyHu']),
      compare = j['compareHu'],
      table = _list(j['table'], FormRow.new),
      examples = _list(j['examples'], Example.new);
  final String id, titleKo, titleHu, compare;
  final List<String> body;
  final List<FormRow> table;
  final List<Example> examples;
}

class Dialogue {
  Dialogue(Json j)
    : id = j['id'],
      titleHu = j['titleHu'],
      setting = j['settingHu'],
      lines = _list(j['lines'], Example.new),
      notes = _strings(j['notesHu']);
  final String id, titleHu, setting;
  final List<Example> lines;
  final List<String> notes;
}

sealed class Exercise {
  const Exercise(this.id);
  final String id;

  static Exercise parse(Json j) => switch (j['type']) {
    'listen' => ListenExercise(j),
    'cloze' => ClozeExercise(j),
    'order' => OrderExercise(j),
    final t => throw FormatException('Unknown exercise type $t'),
  };
}

class ListenExercise extends Exercise {
  ListenExercise(Json j)
    : audio = j['audio'],
      promptKo = j['promptKo'],
      answer = j['answer'],
      options = _strings(j['options']),
      optionsKo = j['optionsKo'] ?? false,
      super(j['id']);
  final String audio, promptKo, answer;
  final List<String> options;
  final bool optionsKo;
}

class ClozeExercise extends Exercise {
  ClozeExercise(Json j)
    : before = j['before'],
      after = j['after'],
      answer = j['answer'],
      options = _strings(j['options']),
      hu = j['hu'],
      why = j['whyHu'],
      super(j['id']);
  final String before, after, answer, hu, why;
  final List<String> options;
}

class OrderExercise extends Exercise {
  OrderExercise(Json j)
    : tokens = _strings(j['tokens']),
      hu = j['hu'],
      audio = j['audio'],
      super(j['id']);
  final List<String> tokens;
  final String hu;
  final String? audio;
}

class Unit {
  Unit(Json j)
    : id = j['id'],
      isHangul = j['type'] == 'hangul',
      titleKo = j['titleKo'],
      titleHu = j['titleHu'],
      goal = j['goalHu'],
      groups = _list(j['groups'], LetterGroup.new),
      readingIntro = (j['reading'] as Json?)?['introHu'],
      readingTitle = (j['reading'] as Json?)?['titleHu'],
      reading = _list((j['reading'] as Json?)?['words'], ReadingWord.new),
      vocab = _list(
        j['vocab'],
        (w) => Item(
          id: w['id'],
          ko: w['ko'],
          hu: w['hu'],
          pos: w['pos'],
          note: w['noteHu'],
        ),
      ),
      grammar = _list(j['grammar'], GrammarPoint.new),
      dialogue = j['dialog'] == null ? null : Dialogue(j['dialog']),
      exercises = _list(j['exercises'], Exercise.parse);

  final String id, titleKo, titleHu, goal;
  final bool isHangul;
  final List<LetterGroup> groups;
  final String? readingTitle, readingIntro;
  final List<ReadingWord> reading;
  final List<Item> vocab;
  final List<GrammarPoint> grammar;
  final Dialogue? dialogue;
  final List<Exercise> exercises;

  /// What finishing the unit puts into the review deck.
  List<Item> get items => [for (final g in groups) ...g.letters, ...vocab];
}

class UnitRef {
  const UnitRef(this.id, this.titleKo, this.titleHu, this.unit);
  final String id, titleKo, titleHu;

  /// Null while the unit is still being written.
  final Unit? unit;
}

class Level {
  const Level(this.id, this.titleHu, this.descriptionHu, this.units);
  final String id, titleHu, descriptionHu;
  final List<UnitRef> units;
}

class Course {
  Course(this.levels) {
    for (final u in units) {
      for (final i in u.items) {
        items[i.id] = i;
      }
    }
  }

  final List<Level> levels;
  final Map<String, Item> items = {};

  Iterable<Unit> get units => [
    for (final l in levels)
      for (final u in l.units)
        if (u.unit != null) u.unit!,
  ];

  static Future<Course> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    Future<Json> read(String f) async =>
        jsonDecode(await b.loadString('assets/content/$f')) as Json;
    final index = await read('index.json');
    final levels = <Level>[];
    for (final l in (index['levels'] as List).cast<Json>()) {
      final units = <UnitRef>[];
      for (final u in (l['units'] as List).cast<Json>()) {
        units.add(
          UnitRef(
            u['id'],
            u['titleKo'],
            u['titleHu'],
            u['file'] == null ? null : Unit(await read(u['file'])),
          ),
        );
      }
      levels.add(Level(l['id'], l['titleHu'], l['descriptionHu'], units));
    }
    return Course(levels);
  }
}
