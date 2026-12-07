import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focusbro/repositories/goal_repository.dart';
import 'package:focusbro/services/analytics_service.dart';
import 'package:focusbro/services/database_helper.dart';
import 'package:focusbro/services/database_schema.dart';
import 'package:focusbro/services/notification_blocking_service.dart';
import 'package:focusbro/services/permissions_service.dart';
import 'package:focusbro/services/social_media_blocking_service.dart';
import 'package:focusbro/utils/platform_file_helper.dart';
import 'package:focusbro/utils/platform_info.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Multi-platform abstractions', () {
    test('PlatformInfo reports current host platform consistently', () {
      expect(PlatformInfo.isWeb, equals(kIsWeb));
      expect(PlatformInfo.operatingSystem, isNotEmpty);
      expect(
        PlatformInfo.supportsLocalNotifications,
        equals(!kIsWeb),
      );
    });

    test('PlatformFileHelper reads, writes, copies, and deletes temp files',
        () async {
      final tempDir = await PlatformFileHelper.getTemporaryDirectoryPath();
      expect(tempDir, isNotNull);

      final filePath =
          '$tempDir/multiplatform_test_${DateTime.now().microsecondsSinceEpoch}.txt';
      final copiedPath = '${filePath}_copy.txt';

      expect(await PlatformFileHelper.writeStringToFile(filePath, 'focusbro'),
          isTrue);
      expect(await PlatformFileHelper.fileExists(filePath), isTrue);
      expect(await PlatformFileHelper.readFileString(filePath), 'focusbro');
      expect(await PlatformFileHelper.fileLength(filePath), 8);

      expect(await PlatformFileHelper.copyFile(filePath, copiedPath), isTrue);
      expect(
        await PlatformFileHelper.readFileBytes(copiedPath),
        Uint8List.fromList('focusbro'.codeUnits),
      );

      expect(await PlatformFileHelper.deleteFile(filePath), isTrue);
      expect(await PlatformFileHelper.deleteFile(copiedPath), isTrue);
    });

    test('DatabaseHelper initializes cleanly on desktop/test environment',
        () async {
      final db = await DatabaseHelper().database;
      expect(db.isOpen, isTrue);

      await GoalRepository().initialize();
      final goalsInfo = await db.rawQuery('PRAGMA table_info(goals)');
      final goalCols =
          goalsInfo.map((c) => c['name']).whereType<String>().toSet();
      expect(DatabaseSchema.goalsTableSchemaIsCurrent(goalCols), isTrue);
    });

    test('Services initialize safely without unguarded platform crashes',
        () async {
      await PermissionsService.instance.initialize();
      await NotificationBlockingService().initialize();
      await SocialMediaBlockingService().initialize();
      await AnalyticsService.instance.initialize();

      final report =
          await AnalyticsService.instance.getWeeklyIntelligenceReport();
      expect(report.containsKey('currentFocusMinutes'), isTrue);
      expect(report.containsKey('tasksCompleted'), isTrue);
    });
  });
}
