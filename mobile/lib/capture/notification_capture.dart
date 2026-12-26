import "dart:async";
import "package:flutter/foundation.dart";
import "package:flutter/services.dart";

// Android capture layer (the Android "door" from our one-code-two-doors design).
//
// A native NotificationListenerService (Kotlin) reads payment notifications and
// pushes each one's text over a platform channel. This Dart class listens on
// that channel and hands every text to one callback — the SAME entry point the
// iOS Shortcut path would use. Everything downstream (parse -> categorize ->
// store) is shared, platform-agnostic code.
//
// On non-Android platforms or unit/widget tests where the native channel is not
// registered, MissingPluginException is caught gracefully so the app stays responsive.

class NotificationCapture {
  static const _events = EventChannel("catetin/notifications");
  static const _control = MethodChannel("catetin/notifications/control");

  StreamSubscription<dynamic>? _sub;

  /// Start listening. [onText] receives the raw notification text for parsing.
  void start(void Function(String rawText) onText) {
    if (kIsWeb) return;
    try {
      _sub = _events.receiveBroadcastStream().listen(
        (event) {
          if (event is String && event.isNotEmpty) {
            onText(event);
          } else if (event is Map && event["text"] is String) {
            onText(event["text"] as String);
          }
        },
        onError: (_) {
          // Ignore channel unavailability on non-Android platforms / tests.
        },
      );
    } on MissingPluginException {
      // No native channel wired on this platform.
    } on PlatformException {
      // Ignore platform channel errors on startup.
    }
  }

  Future<void> stop() async {
    try {
      await _sub?.cancel();
    } on MissingPluginException {
      // Ignore when tearing down on non-Android platforms / tests.
    } on PlatformException {
      // Ignore cancel errors.
    } finally {
      _sub = null;
    }
  }

  /// True if the user granted Notification Access (Android only).
  Future<bool> hasPermission() async {
    if (kIsWeb) return false;
    try {
      final granted = await _control.invokeMethod<bool>("hasPermission");
      return granted ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Opens the Android "Notification access" settings screen so the user can
  /// grant permission. No-op on iOS / Web / tests.
  Future<void> openPermissionSettings() async {
    if (kIsWeb) return;
    try {
      await _control.invokeMethod("openSettings");
    } on MissingPluginException {
      // Ignore on platforms without this capability.
    } on PlatformException {
      // Ignore on platforms without this capability.
    }
  }
}
