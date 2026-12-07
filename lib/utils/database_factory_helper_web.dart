import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

bool _webFactoryInitialized = false;

Future<void> _ensureWebDatabaseFactory() async {
  if (_webFactoryInitialized) return;
  databaseFactory = databaseFactoryFfiWeb;
  _webFactoryInitialized = true;
}

Future<String> prepareDatabasePath(String databaseName) async {
  await _ensureWebDatabaseFactory();
  return databaseName;
}

Future<void> deletePlatformDatabase(String databaseName) async {
  await _ensureWebDatabaseFactory();
  await databaseFactory.deleteDatabase(databaseName);
}
