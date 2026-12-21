import 'dart:async';

import 'package:flutter/services.dart';

/// Keeps the screen on during a voice conversation. Each sign of activity
/// (you speak, the AI answers) restarts a 2-minute countdown; after 2 minutes
/// with no conversation the phone may sleep and lock as normal.
class ScreenAwake {
  ScreenAwake({this.idle = const Duration(minutes: 2)});
  final Duration idle;
  static const _channel = MethodChannel('fluentme/screen');
  Timer? _timer;
  bool _on = false;

  Future<void> _set(bool on) async {
    if (_on == on) return;
    _on = on;
    try {
      await _channel.invokeMethod<void>('keepOn', on);
    } catch (_) {
      // Not available (tests, other platforms): ignore.
    }
  }

  /// Call when the conversation is active (speaking, listening, replying).
  void activity() {
    _set(true);
    _timer?.cancel();
    _timer = Timer(idle, () => _set(false));
  }

  /// Call when the conversation ends or the screen closes.
  void release() {
    _timer?.cancel();
    _set(false);
  }
}
