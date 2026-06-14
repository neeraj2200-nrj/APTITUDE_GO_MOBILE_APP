package com.aptitudego.app.mobile_app

import android.app.Activity
import android.content.Context
import android.hardware.display.DisplayManager
import android.os.Build
import android.view.Display
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.aptitudego.integrity/protection"
    private var methodChannel: MethodChannel? = null
    private var screenCaptureCallback: Any? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel = channel
        
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "setSecureScreen" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    runOnUiThread {
                        if (enabled) {
                            activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        } else {
                            activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                    }
                    result.success(true)
                }
                "isInMultiWindowMode" -> {
                    val inMultiWindow = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        activity.isInMultiWindowMode
                    } else {
                        false
                    }
                    result.success(inMultiWindow)
                }
                "isScreenRecording" -> {
                    var isRecording = false
                    try {
                        val displayManager = activity.getSystemService(Context.DISPLAY_SERVICE) as DisplayManager
                        val displays = displayManager.displays
                        for (display in displays) {
                            val name = display.name.lowercase()
                            val flagPresentation = (display.flags and Display.FLAG_PRESENTATION) != 0
                            val flagPrivate = (display.flags and Display.FLAG_PRIVATE) != 0
                            
                            if (display.displayId != Display.DEFAULT_DISPLAY && 
                                (flagPresentation || !flagPrivate || 
                                 name.contains("virtual") || name.contains("record") || 
                                 name.contains("mirror") || name.contains("cast") || 
                                 name.contains("overlay") || name.contains("capture"))) {
                                isRecording = true
                                break
                            }
                        }
                    } catch (e: Exception) {
                        e.printStackTrace()
                    }
                    result.success(isRecording)
                }
                "setImmersiveMode" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    runOnUiThread {
                        if (enabled) {
                            activity.window.decorView.systemUiVisibility = (
                                    android.view.View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                                            or android.view.View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                                            or android.view.View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
                                            or android.view.View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                                            or android.view.View.SYSTEM_UI_FLAG_FULLSCREEN
                                            or android.view.View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                                    )
                        }
                    }
                    result.success(true)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onStart() {
        super.onStart()
        setupScreenshotListener()
    }

    override fun onStop() {
        super.onStop()
        removeScreenshotListener()
    }

    private fun setupScreenshotListener() {
        if (Build.VERSION.SDK_INT >= 34) {
            try {
                val callback = Activity.ScreenCaptureCallback {
                    runOnUiThread {
                        methodChannel?.invokeMethod("onScreenshotAttempted", null)
                    }
                }
                activity.registerScreenCaptureCallback(activity.mainExecutor, callback)
                screenCaptureCallback = callback
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
    }

    private fun removeScreenshotListener() {
        if (Build.VERSION.SDK_INT >= 34) {
            try {
                screenCaptureCallback?.let {
                    activity.unregisterScreenCaptureCallback(it as Activity.ScreenCaptureCallback)
                }
            } catch (e: Exception) {
                e.printStackTrace()
            }
            screenCaptureCallback = null
        }
    }
}
