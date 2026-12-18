package com.fasalguard.app

import android.Manifest
import android.content.Intent
import android.net.Uri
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

        else -> result.notImplemented()
      }
    }
  }
}
