import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'platform_info.dart';

bool _desktopFactoryInitialized = false;

void _ensureIoDatabaseFactory() {
  if (_desktopFactoryInitialized) return;
  if (PlatformInfo.isDesktop) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  _desktopFactoryInitialized = true;
}

Future<String> prepareDatabasePath(String databaseName) async {
  _ensureIoDatabaseFactory();
  final documentsDirectory = await getApplicationDocumentsDirectory();
  return join(documentsDirectory.path, databaseName);
}

Future<void> deletePlatformDatabase(String databaseName) async {
  final path = await prepareDatabasePath(databaseName);
  await databaseFactory.deleteDatabase(path);
}
