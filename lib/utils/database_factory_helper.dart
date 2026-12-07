import 'database_factory_helper_stub.dart'
    if (dart.library.io) 'database_factory_helper_io.dart'
    if (dart.library.js_interop) 'database_factory_helper_web.dart' as impl;

Future<String> prepareDatabasePath(String databaseName) {
  return impl.prepareDatabasePath(databaseName);
}

Future<void> deletePlatformDatabase(String databaseName) {
  return impl.deletePlatformDatabase(databaseName);
}
