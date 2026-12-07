import '../utils/cache_manager.dart';
import 'app_initialization_service.dart';
import 'cloud_sync_service.dart';
import 'firebase_observability_service.dart';

class AppDiagnosticsSnapshot {
  final DateTime generatedAt;
  final Map<String, Object?> observability;
  final Map<String, Object?> cloudSync;
  final Map<String, int> cache;
  final bool appDatabaseInitialized;

  const AppDiagnosticsSnapshot({
    required this.generatedAt,
    required this.observability,
    required this.cloudSync,
    required this.cache,
    required this.appDatabaseInitialized,
  });

  bool get cloudSyncReady =>
      cloudSync['remote_backend_configured'] == true &&
      cloudSync['missing_items_count'] == 0;

  Map<String, Object?> toJson() {
    return {
      'generatedAt': generatedAt.toIso8601String(),
      'observability': observability,
      'cloudSync': cloudSync,
      'cache': cache,
      'appDatabaseInitialized': appDatabaseInitialized,
      'cloudSyncReady': cloudSyncReady,
    };
  }
}

/// Aggregates lightweight runtime diagnostics for Settings and QA tooling.
class AppDiagnosticsService {
  static final AppDiagnosticsService _instance = AppDiagnosticsService._();
  factory AppDiagnosticsService() => _instance;
  static AppDiagnosticsService get instance => _instance;
  AppDiagnosticsService._();

  final FirebaseObservabilityService _observability =
      FirebaseObservabilityService.instance;
  final CloudSyncService _cloudSync = CloudSyncService();
  final CacheManager _cache = CacheManager();

  Future<AppDiagnosticsSnapshot> collect() async {
    await _cloudSync.initialize();
    final observability = _observability.getStatusSnapshot();
    final firebaseReady = observability['firebase_initialized'] == true;
    final authAvailable = _cloudSync.isAuthAvailable;
    final missingItems = <String>[
      if (!firebaseReady) 'Firebase initialization',
      if (!authAvailable) 'Firebase Auth availability',
    ];

    return AppDiagnosticsSnapshot(
      generatedAt: DateTime.now(),
      observability: observability,
      cloudSync: {
        'provider': authAvailable ? 'firebase' : 'localSnapshot',
        'provider_label':
            authAvailable ? 'Firebase Cloud Sync' : 'Local Storage Only',
        'remote_backend_configured': firebaseReady && authAvailable,
        'missing_items': missingItems,
        'missing_items_count': missingItems.length,
        'project_id': observability['project_id'] ?? 'not_available',
        'endpoint': authAvailable ? 'firestore' : 'not_available',
        'is_authenticated': _cloudSync.isAuthenticated,
        'is_syncing': _cloudSync.isSyncing,
        'auto_sync_enabled': authAvailable,
        'last_sync_time': _cloudSync.lastSyncTime?.toIso8601String(),
        'last_status_message': _cloudSync.currentStatusMessage,
      },
      cache: _cache.getCacheInfo(),
      appDatabaseInitialized: AppInitializationService().isInitialized,
    );
  }
}
