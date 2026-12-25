import 'dart:convert';

import 'package:sembast/sembast.dart';

import 'content.dart';

/// Everything the learner has done, on this device only.
///
/// sembast appends each change to one file, so an app killed mid-write loses at
/// most the last change.
class Store {
  Store(this._db);
  final Database _db;

  static final _cards = stringMapStoreFactory.store('cards');
  static final _log = intMapStoreFactory.store('log');
  static final _meta = stringMapStoreFactory.store('meta');

  static const backupFormat = 'napi-koreai-backup';
  static const backupVersion = 1;

  Future<List<Json>> cards() async => [
    for (final r in await _cards.find(_db)) {...r.value},
  ];

  Future<void> putCards(Map<String, Json> cards) => _db.transaction((t) async {
    for (final e in cards.entries) {
      await _cards.record(e.key).put(t, e.value);
    }
  });

  /// Saves one answer: the card, a log line and the study day together.
  Future<void> putAnswer(String cardId, Json card, Json logLine, Json days) =>
      _db.transaction((t) async {
        await _cards.record(cardId).put(t, card);
        await _log.add(t, logLine);
        await _meta.record('days').put(t, days);
      });

  Future<Json> meta(String key) async {
    final v = await _meta.record(key).get(_db);
    return v == null ? {} : {...v};
  }

  Future<void> putMeta(String key, Json value) =>
      _meta.record(key).put(_db, value);

  Future<String> exportBackup(DateTime now) => _db.transaction(
    (t) async => jsonEncode({
      'format': backupFormat,
      'version': backupVersion,
      'exportedAt': now.toUtc().toIso8601String(),
      'cards': {for (final r in await _cards.find(t)) r.key: r.value},
      'log': [for (final r in await _log.find(t)) r.value],
      'meta': {for (final r in await _meta.find(t)) r.key: r.value},
    }),
  );

  /// Replaces everything with [text]. Throws [FormatException] and changes
  /// nothing when it isn't a readable backup.
  ///
  /// [validate] must throw on data the app can't read.
  Future<void> importBackup(
    String text, {
    required void Function(Iterable<Json> cards, Map<String, Json> meta)
    validate,
  }) async {
    final Map<String, Json> cards, meta;
    final List<Json> log;
    try {
      final j = jsonDecode(text) as Json;
      if (j['format'] != backupFormat || j['version'] != backupVersion) {
        throw const FormatException('Not a backup');
      }
      cards = (j['cards'] as Map).map(
        (k, v) => MapEntry(k as String, (v as Map).cast()),
      );
      log = [for (final l in j['log'] as List) (l as Map).cast()];
      meta = (j['meta'] as Map).map(
        (k, v) => MapEntry(k as String, (v as Map).cast()),
      );
      validate(cards.values, meta);
    } on FormatException {
      rethrow;
    } catch (e) {
      // Wrong types inside the file surface as TypeError or ArgumentError.
      throw FormatException('Damaged backup: $e');
    }
    await _db.transaction((t) async {
      await _cards.delete(t);
      await _log.delete(t);
      await _meta.delete(t);
      for (final e in cards.entries) {
        await _cards.record(e.key).put(t, e.value);
      }
      await _log.addAll(t, log);
      for (final e in meta.entries) {
        await _meta.record(e.key).put(t, e.value);
      }
    });
  }
}
