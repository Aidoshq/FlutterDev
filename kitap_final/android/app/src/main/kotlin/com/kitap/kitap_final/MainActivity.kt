package com.kitap.kitap_final

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pending: (() -> Unit)? = null
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kitap/reading_reminders").setMethodCallHandler { call, result ->
            when (call.method) {
                "cancel" -> { ReadingReminder.cancel(this); result.success(null) }
                "schedule", "test" -> {
                    val hour = call.argument<Int>("hour") ?: 20
                    val minute = call.argument<Int>("minute") ?: 0
                    val request = call.argument<Boolean>("request") ?: true
                    val action = { try { result.success(if (call.method == "test") ReadingReminder.show(this) else ReadingReminder.schedule(this, hour, minute)) } catch (e: Exception) { result.error("REMINDER", e.message, null) } }
                    if (request && Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                        if (pending != null) { result.success(false) } else { pending = action; requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 7303) }
                    } else { action() }
                }
                else -> result.notImplemented()
            }
        }
    }
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 7303) { val action = pending; pending = null; action?.invoke() }
    }
}
