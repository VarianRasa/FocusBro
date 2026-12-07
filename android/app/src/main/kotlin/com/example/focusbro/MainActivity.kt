package com.example.focusbro

import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.provider.Settings
import android.text.TextUtils
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "focusbro/notification_blocking"
        ).setMethodCallHandler { call, result ->
            val notificationManager =
                getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            when (call.method) {
                "enableDoNotDisturb" -> {
                    if (!notificationManager.isNotificationPolicyAccessGranted) {
                        result.success(false)
                    } else {
                        notificationManager.setInterruptionFilter(
                            NotificationManager.INTERRUPTION_FILTER_PRIORITY
                        )
                        result.success(true)
                    }
                }
                "disableDoNotDisturb" -> {
                    if (!notificationManager.isNotificationPolicyAccessGranted) {
                        result.success(false)
                    } else {
                        notificationManager.setInterruptionFilter(
                            NotificationManager.INTERRUPTION_FILTER_ALL
                        )
                        result.success(true)
                    }
                }
                "openNotificationSettings" -> {
                    val intent =
                        Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    result.success(true)
                }
                "blockAppNotifications", "unblockAppNotifications" -> {
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "focusbro/app_blocking"
        ).setMethodCallHandler { call, result ->
            val prefs = getSharedPreferences(
                FocusBroAccessibilityService.PREFS_NAME,
                Context.MODE_PRIVATE
            )
            when (call.method) {
                "enableAppBlocking" -> {
                    val packages =
                        call.argument<List<String>>("packageNames")?.toSet()
                            ?: emptySet()
                    val showOverlay =
                        call.argument<Boolean>("showOverlay") ?: true
                    prefs.edit()
                        .putBoolean(
                            FocusBroAccessibilityService.KEY_ENABLED,
                            true
                        )
                        .putStringSet(
                            FocusBroAccessibilityService.KEY_BLOCKED_PACKAGES,
                            packages
                        )
                        .putBoolean(
                            FocusBroAccessibilityService.KEY_SHOW_OVERLAY,
                            showOverlay
                        )
                        .apply()
                    result.success(true)
                }
                "disableAppBlocking" -> {
                    prefs.edit()
                        .putBoolean(
                            FocusBroAccessibilityService.KEY_ENABLED,
                            false
                        )
                        .apply()
                    result.success(true)
                }
                "getRunningApps" -> {
                    val lastPackage = prefs.getString(
                        FocusBroAccessibilityService.KEY_LAST_FOREGROUND_PACKAGE,
                        null
                    )
                    result.success(
                        if (lastPackage != null) listOf(lastPackage)
                        else emptyList<String>()
                    )
                }
                "getInstalledApps" -> {
                    val installed = packageManager.getInstalledApplications(0)
                        .filter {
                            (it.flags and ApplicationInfo.FLAG_SYSTEM) == 0
                        }
                        .map { it.packageName }
                    result.success(installed)
                }
                "hasAccessibilityPermission" -> {
                    result.success(isAccessibilityServiceEnabled())
                }
                "openAccessibilitySettings" -> {
                    val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        val expectedComponent = ComponentName(
            this,
            FocusBroAccessibilityService::class.java
        ).flattenToString()
        val enabledServices = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        val splitter = TextUtils.SimpleStringSplitter(':')
        splitter.setString(enabledServices)
        while (splitter.hasNext()) {
            if (splitter.next().equals(expectedComponent, ignoreCase = true)) {
                return true
            }
        }
        return false
    }
}
