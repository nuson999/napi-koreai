import 'package:sembast_web/sembast_web.dart';

/// Only for the browser preview during development.
Future<Database> openAppDatabase() => databaseFactoryWeb.openDatabase('study');
