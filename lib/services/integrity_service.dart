import 'dart:io';
import 'package:flutter/services.dart';

class IntegrityService {
  static const MethodChannel _channel = MethodChannel('com.aptitudego.integrity/protection');

  /// Toggles native secure screen (FLAG_SECURE) which blocks screenshots and screen recording.
  static Future<void> setSecureScreen(bool enabled) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('setSecureScreen', {'enabled': enabled});
    } on PlatformException catch (e) {
      print('IntegrityService: Error setting secure screen: $e');
    }
  }

  /// Checks if the Android app is currently running in split-screen or multi-window mode.
  static Future<bool> isInMultiWindowMode() async {
    if (!Platform.isAndroid) return false;
    try {
      final bool? result = await _channel.invokeMethod<bool>('isInMultiWindowMode');
      return result ?? false;
    } on PlatformException catch (e) {
      print('IntegrityService: Error checking multi-window mode: $e');
      return false;
    }
  }

  /// Checks if screen recording/casting is active by scanning for virtual/presentation displays.
  static Future<bool> isScreenRecording() async {
    if (!Platform.isAndroid) return false;
    try {
      final bool? result = await _channel.invokeMethod<bool>('isScreenRecording');
      return result ?? false;
    } on PlatformException catch (e) {
      print('IntegrityService: Error checking screen recording: $e');
      return false;
    }
  }

  /// Forces Android sticky immersive fullscreen mode.
  static Future<void> setImmersiveMode(bool enabled) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('setImmersiveMode', {'enabled': enabled});
    } on PlatformException catch (e) {
      print('IntegrityService: Error setting immersive mode: $e');
    }
  }
}
