package com.shreynagda.guess_up

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  private val CHANNEL = "com.shreynagda.guess_up/native_wakelock"

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
      when (call.method) {
        "enable" -> {
          window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
          result.success(true)
        }
        "disable" -> {
          window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
          result.success(false)
        }
        else -> result.notImplemented()
      }
    }
  }
}

