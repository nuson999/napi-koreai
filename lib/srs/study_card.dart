import 'package:fsrs/fsrs.dart' as fsrs;

import '../data/content.dart';

/// Which way a card asks.
enum Direction {
  /// Korean shown, meaning recalled.
  recognise('r'),

  /// Hungarian shown, Korean recalled.
  recall('p');

  const Direction(this.code);
  final String code;
}

/// One card in the deck. [memory] is null until its first review.
class StudyCard {
  StudyCard({
    required this.item,
    required this.unitId,
    required this.direction,
    required this.order,
    this.memory,
    this.introducedDay,
    this.lastDay,
  });

  final Item item;
  final String unitId;
  final Direction direction;

  /// Position in the deck; new cards come out in this order.
  final int order;

  fsrs.Card? memory;

  /// Study days as yyyy-mm-dd, see [dayKey].
  String? introducedDay, lastDay;

  String get id => '${item.id}:${direction.code}';
  bool get isNew => memory == null;
  bool get isLearning => memory != null && memory!.state != fsrs.State.review;

  /// Well enough known to start asking the other way round.
  bool get isFamiliar {
    final m = memory;
    return m != null &&
        m.state == fsrs.State.review &&
        m.lastReview != null &&
        m.due.difference(m.lastReview!) >= const Duration(days: 3);
  }

  Json toJson() => {
    'item': item.id,
    'unit': unitId,
    'dir': direction.code,
    'order': order,
    'memory': memory?.toMap(),
    'introduced': introducedDay,
    'last': lastDay,
  };

  /// Null when the item is no longer part of the course.
  static StudyCard? fromJson(Json j, Map<String, Item> items) {
    final item = items[j['item']];
    if (item == null) return null;
    final m = j['memory'] as Map?;
    return StudyCard(
      item: item,
      unitId: j['unit'] as String,
      direction: Direction.values.firstWhere((d) => d.code == j['dir']),
      order: j['order'] as int,
      memory: m == null ? null : _memory(m),
      introducedDay: j['introduced'] as String?,
      lastDay: j['last'] as String?,
    );
  }

  /// The package casts straight to double, but JSON may hold 3.0 as 3.
  static fsrs.Card _memory(Map m) => fsrs.Card.fromMap({
    ...m.cast<String, dynamic>(),
    'stability': (m['stability'] as num?)?.toDouble(),
    'difficulty': (m['difficulty'] as num?)?.toDouble(),
  });
}

/// A study day runs from 4:00 to 4:00 local time, so late evenings count as one day.
String dayKey(DateTime now) {
  final l = now.toLocal();
  final d = l.hour < 4 ? DateTime(l.year, l.month, l.day - 1) : l;
  return '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
}

/// When the current study day ends.
DateTime dayEnd(DateTime now) {
  final l = now.toLocal();
  return DateTime(l.year, l.month, l.hour < 4 ? l.day : l.day + 1, 4);
}
