import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:napi_koreai/data/content.dart';
import 'package:napi_koreai/data/store.dart';
import 'package:napi_koreai/srs/study.dart';
import 'package:sembast/sembast_memory.dart';

/// Reads the real lesson files, so tests cover what ships.
class DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(await File(key).readAsBytes());

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      utf8.decode(File(key).readAsBytesSync());
}

/// A clock the test moves by hand.
class TestClock {
  TestClock(this.now);
  DateTime now;
  DateTime call() => now;
  void add(Duration d) => now = now.add(d);
}

var _dbs = 0;
Future<Database> memoryDb() =>
    newDatabaseFactoryMemory().openDatabase('test${_dbs++}.db');

Future<(Study, TestClock, Database)> openStudy({DateTime? at}) async {
  final clock = TestClock(at ?? DateTime(2027, 1, 4, 10));
  final db = await memoryDb();
  final study = await Study.open(
    await Course.load(DiskBundle()),
    Store(db),
    clock: clock.call,
  );
  return (study, clock, db);
}

extension Units on Study {
  Unit unit(String id) => course.units.firstWhere((u) => u.id == id);
}
