import 'dart:io';

import 'package:flutter/services.dart';

/// Android privacy screen (FLAG_SECURE): app content is hidden in the
/// Recents switcher and cannot be screenshotted or recorded. No-op on
/// other platforms. Never throws.
abstract final class SecureWindow {
  static const _channel = MethodChannel('aegis/secure_window');

  static Future<void> set(bool enabled) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('setSecure', {'enabled': enabled});
    } catch (_) {}
  }
}
