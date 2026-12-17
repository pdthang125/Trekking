package com.example.trekguard_ai

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
