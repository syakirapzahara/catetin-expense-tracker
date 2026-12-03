import "dart:async";
import "package:flutter/services.dart";

// Android capture layer (the Android "door" from our one-code-two-doors design).
//
// A native NotificationListenerService (Kotlin) reads payment notifications and
// pushes each one's text over a platform channel. This Dart class listens on
// that channel and hands every text to one callback — the SAME entry point the
// iOS Shortcut path would use. Everything downstream (parse -> categorize ->
// store) is shared, platform-agnostic code.
//
// iOS has no equivalent: Apple forbids reading other apps' notifications. On iOS
// this stream simply never emits; the app relies on Shortcuts / manual entry.

class NotificationCapture {
  // Must match the channel name used in the Kotlin side (MainActivity).
  static const _events = EventChannel("catetin/notifications");
  static const _control = MethodChannel("catetin/notifications/control");

  StreamSubscription<dynamic>? _sub;

  /// Start listening. [onText] receives the raw notification text for parsing.
  void start(void Function(String rawText) onText) {
    _sub = _events.receiveBroadcastStream().listen((event) {
      if (event is String && event.isNotEmpty) {
        onText(event);
      } else if (event is Map && event["text"] is String) {
        onText(event["text"] as String);
      }
    });
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
  }

  /// True if the user granted Notification Access (Android only).
  Future<bool> hasPermission() async {
    try {
      final granted = await _control.invokeMethod<bool>("hasPermission");
      return granted ?? false;
    } on PlatformException {
      return false; // not Android, or channel not wired
    }
  }

  /// Opens the Android "Notification access" settings screen so the user can
  /// grant permission. No-op on iOS.
  Future<void> openPermissionSettings() async {
    try {
      await _control.invokeMethod("openSettings");
    } on PlatformException {
      // ignore on platforms without this capability
    }
  }
}
