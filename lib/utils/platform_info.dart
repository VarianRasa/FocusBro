import 'package:flutter/foundation.dart';

/// Cross-platform runtime detection without importing `dart:io`.
class PlatformInfo {
  const PlatformInfo._();

  static bool get isWeb => kIsWeb;

  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool get isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static bool get isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  static bool get isMacOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  static bool get isLinux =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

  static bool get isMobile => isAndroid || isIOS;

  static bool get isDesktop => isWindows || isMacOS || isLinux;

  static bool get supportsLocalNotifications => !kIsWeb;

  static bool get supportsFirebaseCrashlytics =>
      !kIsWeb && (isAndroid || isIOS || isMacOS);

  static bool get supportsFirebaseAnalytics =>
      kIsWeb || isAndroid || isIOS || isMacOS;

  static String get operatingSystem {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      TargetPlatform.windows => 'windows',
      TargetPlatform.macOS => 'macos',
      TargetPlatform.linux => 'linux',
      TargetPlatform.fuchsia => 'fuchsia',
    };
  }
}
