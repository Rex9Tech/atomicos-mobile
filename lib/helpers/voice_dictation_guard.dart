// lib/helpers/voice_dictation_guard.dart
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// Enforces safe credit and silence boundaries on live composer voice dictation:
/// - Tracks elapsed seconds up to [maxDurationSeconds] (default 120s)
/// - Stops automatically after [silenceTimeout] (default 12s) once speech starts
///   or if initial silence persists, preventing runaway live STT credit burn.
class VoiceDictationGuard {
  VoiceDictationGuard({
    required this.elapsedSeconds,
    required this.onAutoStop,
    this.maxDurationSeconds = defaultMaxDurationSeconds,
    this.silenceTimeout = defaultSilenceTimeout,
  });

  static const int defaultMaxDurationSeconds = 120;
  static const Duration defaultSilenceTimeout = Duration(seconds: 12);

  final RxInt elapsedSeconds;
  final ValueChanged<String> onAutoStop;
  final int maxDurationSeconds;
  final Duration silenceTimeout;

  Timer? _tickTimer;
  Timer? _silenceTimer;
  bool _active = false;

  void start() {
    stop();
    _active = true;
    elapsedSeconds.value = 0;

    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_active) return;
      final next = elapsedSeconds.value + 1;
      elapsedSeconds.value = next;
      if (next >= maxDurationSeconds) {
        stop();
        onAutoStop('max_duration');
      }
    });

    _resetSilenceTimer();
  }

  void noteSpeechActivity() {
    if (!_active) return;
    _resetSilenceTimer();
  }

  void _resetSilenceTimer() {
    _silenceTimer?.cancel();
    _silenceTimer = Timer(silenceTimeout, () {
      if (!_active) return;
      stop();
      onAutoStop('silence');
    });
  }

  void stop() {
    _active = false;
    _tickTimer?.cancel();
    _tickTimer = null;
    _silenceTimer?.cancel();
    _silenceTimer = null;
  }

  void dispose() {
    stop();
  }
}
