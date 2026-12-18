package com.example.trekguard_ai

import android.content.Context
import android.os.VibrationEffect
import android.os.Vibrator
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "trekguard/alerts")
            .setMethodCallHandler { call, result ->
                if (call.method != "offRoute") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                @Suppress("DEPRECATION")
                val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                if (vibrator.hasVibrator()) {
                    vibrator.vibrate(VibrationEffect.createWaveform(longArrayOf(0, 450, 200, 450), -1))
                    result.success(true)
                } else {
                    result.success(false)
                }
            }
        if (!BuildConfig.DEBUG) return
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "trekguard/debug_config")
            .setMethodCallHandler { call, result ->
                if (call.method == "groq") {
                    result.success(mapOf("key" to BuildConfig.GROQ_API_KEY, "model" to BuildConfig.GROQ_MODEL))
                } else {
                    result.notImplemented()
                }
            }
    }
}
