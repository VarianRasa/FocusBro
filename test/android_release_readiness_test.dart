import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _readProjectFile(String path) => File(path).readAsStringSync();

String _firstMatch(String text, RegExp pattern, String label) {
  final match = pattern.firstMatch(text);
  if (match == null) {
    fail('Unable to find $label in Android configuration.');
  }
  return match.group(1)!;
}

void main() {
  group('Android release readiness configuration', () {
    test('analytics PDF export uses the public PDF page format import', () {
      final analytics = _readProjectFile(
        'lib/screens/enhanced_analytics_screen.dart',
      );

      expect(
        analytics,
        contains("import 'package:pdf/pdf.dart' show PdfPageFormat;"),
      );
      expect(analytics, contains('pageFormat: PdfPageFormat.a4'));
      expect(analytics, isNot(contains('pw.PdfPageFormat.a4')));
    });

    test('applicationId matches namespace and Firebase Android package', () {
      final buildGradle = _readProjectFile('android/app/build.gradle');
      final googleServices = jsonDecode(
        _readProjectFile('android/app/google-services.json'),
      ) as Map<String, dynamic>;
      final firebaseOptions = _readProjectFile('lib/firebase_options.dart');

      final namespace = _firstMatch(
        buildGradle,
        RegExp(r'''namespace\s*=?\s*["']([^"']+)["']'''),
        'namespace',
      );
      final applicationId = _firstMatch(
        buildGradle,
        RegExp(r'''applicationId\s*=?\s*["']([^"']+)["']'''),
        'applicationId',
      );
      final androidFirebaseBlock = _firstMatch(
        firebaseOptions,
        RegExp(
          r'static const FirebaseOptions android = FirebaseOptions\(([\s\S]*?)\);',
        ),
        'Android Firebase options',
      );
      final firebaseAndroidAppId = _firstMatch(
        androidFirebaseBlock,
        RegExp(r'''appId:\s*["']([^"']+)["']'''),
        'Android Firebase appId',
      );

      final clients = googleServices['client'] as List<dynamic>;
      final androidPackages = clients
          .map((client) => (client as Map<String, dynamic>)['client_info'])
          .whereType<Map<String, dynamic>>()
          .map((clientInfo) => clientInfo['android_client_info'])
          .whereType<Map<String, dynamic>>()
          .map((androidInfo) => androidInfo['package_name'])
          .whereType<String>()
          .toSet();
      final googleServicesAppIds = clients
          .map((client) => (client as Map<String, dynamic>)['client_info'])
          .whereType<Map<String, dynamic>>()
          .map((clientInfo) => clientInfo['mobilesdk_app_id'])
          .whereType<String>()
          .toSet();

      expect(namespace, applicationId);
      expect(androidPackages, contains(applicationId));
      expect(googleServicesAppIds, contains(firebaseAndroidAppId));
    });

    test('analytics export dialog receives its parent data and selected period',
        () {
      final analyticsScreen = _readProjectFile(
        'lib/screens/enhanced_analytics_screen.dart',
      );

      expect(
        analyticsScreen,
        matches(
          RegExp(
            r'child:\s*_DetailedInsightsDialog\(\s*analyticsData:\s*_analyticsData,\s*selectedTimeRange:\s*_selectedTimeRange,\s*\)',
          ),
        ),
      );
      expect(
        analyticsScreen,
        contains('final Map<String, dynamic> analyticsData;'),
      );
      expect(analyticsScreen, contains('final String selectedTimeRange;'));
      final dialogStart = analyticsScreen.indexOf(
        'class _DetailedInsightsDialogState',
      );
      expect(dialogStart, isNonNegative);
      final dialogSource = analyticsScreen.substring(dialogStart);
      expect(dialogSource, contains('widget.analyticsData'));
      expect(dialogSource, contains('widget.selectedTimeRange'));
      expect(dialogSource, isNot(contains("_analyticsData['")));
      expect(dialogSource, isNot(contains(r'$_selectedTimeRange')));
    });

    test('release signing uses key.properties and never debug signing', () {
      final buildGradle = _readProjectFile('android/app/build.gradle');
      final gitignore = _readProjectFile('.gitignore');

      expect(buildGradle, contains("rootProject.file('key.properties')"));
      expect(buildGradle, contains('hasReleaseSigningConfig'));
      expect(buildGradle, contains('signingConfigs.release'));
      expect(buildGradle, contains('gradle.taskGraph.whenReady'));
      expect(buildGradle, contains('taskGraph.allTasks'));
      expect(
        buildGradle,
        isNot(contains('gradle.startParameter.taskNames')),
      );
      for (final property in <String>[
        'storeFile',
        'storePassword',
        'keyAlias',
        'keyPassword',
      ]) {
        expect(buildGradle, contains(property));
      }
      expect(
        buildGradle,
        isNot(contains('signingConfig signingConfigs.debug')),
      );
      expect(
        buildGradle,
        isNot(contains('signingConfig = signingConfigs.debug')),
      );
      expect(gitignore, contains('/android/key.properties'));
      expect(gitignore, contains('/android/app/*.jks'));
      expect(gitignore, contains('/android/app/*.keystore'));
    });
  });
}
