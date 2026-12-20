package com.fasalguard.app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(
      flutterEngine.dartExecutor.binaryMessenger,
      "com.fasalguard.app/system",
    ).setMethodCallHandler { call, result ->
      when (call.method) {
        "openAppSettings" -> {
          val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", packageName, null),
          ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
          startActivity(intent)
          result.success(true)
        }

        "openTtsSettings" -> {
          val ttsIntent = Intent("com.android.settings.TTS_SETTINGS").apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
          }
          try {
            startActivity(ttsIntent)
          } catch (_: Exception) {
            startActivity(
              Intent(Settings.ACTION_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
              },
            )
          }
          result.success(true)
        }

        "shouldShowMicRationale" -> {
          result.success(
            ActivityCompat.shouldShowRequestPermissionRationale(
              this,
              Manifest.permission.RECORD_AUDIO,
            ),
          )
        }

        "shouldShowNotificationRationale" -> {
          if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            result.success(
              ActivityCompat.shouldShowRequestPermissionRationale(
                this,
                Manifest.permission.POST_NOTIFICATIONS,
              ),
            )
          } else {
            result.success(false)
          }
        }

        "openNotificationSettings" -> {
          val notificationIntent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
              putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
              addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
          } else {
            Intent(
              Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
              Uri.fromParts("package", packageName, null),
            ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
          }
          val fallbackIntent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", packageName, null),
          ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
          try {
            startActivity(notificationIntent)
            result.success(true)
          } catch (_: Exception) {
            try {
              startActivity(fallbackIntent)
              result.success(true)
            } catch (_: Exception) {
              result.success(false)
            }
          }
        }

        "getAppVersion" -> {
          try {
            val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
              packageManager.getPackageInfo(
                packageName,
                PackageManager.PackageInfoFlags.of(0),
              )
            } else {
              @Suppress("DEPRECATION")
              packageManager.getPackageInfo(packageName, 0)
            }
            val versionName = pkgInfo.versionName ?: "1.0.0"
            val buildNumber = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
              pkgInfo.longVersionCode.toString()
            } else {
              @Suppress("DEPRECATION")
              pkgInfo.versionCode.toString()
            }
            result.success(
              mapOf(
                "versionName" to versionName,
                "buildNumber" to buildNumber,
              ),
            )
          } catch (_: Exception) {
            result.success(null)
          }
        }

        "openExternalUrl" -> {
          val rawUrl = call.argument<String>("url")
          val uri = rawUrl?.let { Uri.tryParseCompat(it) }
          val host = uri?.host?.lowercase()
          val allowed =
            uri != null &&
              uri.scheme?.lowercase() == "https" &&
              (host == "wa.me" || host == "api.whatsapp.com")
          if (!allowed) {
            result.success(false)
            return@setMethodCallHandler
          }
          try {
            val viewIntent = Intent(Intent.ACTION_VIEW, uri).apply {
              addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(viewIntent)
            result.success(true)
          } catch (_: Exception) {
            result.success(false)
          }
        }

        else -> result.notImplemented()
      }
    }
  }
}

private fun Uri.Companion.tryParseCompat(value: String): Uri? {
  return try {
    Uri.parse(value)
  } catch (_: Exception) {
    null
  }
}
