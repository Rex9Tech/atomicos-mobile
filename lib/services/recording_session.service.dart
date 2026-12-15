// lib/services/recording_session.service.dart
import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/services/push_notification.service.dart';

/// Keeps a recording alive while the app is in the background.
///
/// Android only grants microphone access to a backgrounded app when it runs a
/// foreground service of type `microphone`, so one is started for the duration
/// of a recording. Its notification mirrors the recording state and carries
/// Pause/Resume/Stop buttons - those taps happen in the service isolate and are
/// forwarded to the main isolate through [onAction].
///
/// On iOS, ActivityKit Live Activities display a real-time counting timer in the
/// Lock Screen and Dynamic Island via [PushNotificationService].
class RecordingSessionService extends GetxService {
  static const String actionPause = 'recording_pause';
  static const String actionResume = 'recording_resume';
  static const String actionStop = 'recording_stop';

  static const int _serviceId = 4201;
  static const String _liveActivityId = 'atomicos_live_recording';

  /// Bounds each plugin call of the service teardown - on some OEM builds
  /// (MIUI) these can stall for minutes while the service is long gone.
  static const Duration _pluginStopTimeout = Duration(seconds: 12);

  bool _initialized = false;
  bool _active = false;
  bool _liveActivityActive = false;
  bool _isPaused = false;
  String _currentTitle = 'Live meeting';
  String _latestElapsed = '00:00';
  DateTime? _startedAt;

  /// Bumped on every start/stop so a slow start cannot resurrect a session
  /// that has already been stopped.
  int _generation = 0;

  /// Invoked on the main isolate when a notification button is tapped.
  void Function(String action)? onAction;

  bool get isActive => _active;

  PushNotificationService? get _pushNotification =>
      Get.isRegistered<PushNotificationService>()
          ? Get.find<PushNotificationService>()
          : null;

  /// Starts the foreground service (and iOS Live Activity) so the mic and live
  /// transcript keep working when the user leaves the app.
  Future<void> start({required String title}) async {
    final generation = ++_generation;
    _currentTitle = title;
    _latestElapsed = '00:00';
    _isPaused = false;
    _startedAt = DateTime.now();

    _initialize();
    await FlutterForegroundTask.requestNotificationPermission();

    FlutterForegroundTask.addTaskDataCallback(_onTaskData);

    // Start the real-time ActivityKit Live Activity immediately on iOS.
    if (Platform.isIOS) {
      unawaited(_startIosLiveActivity(title, generation));
    }

    // Deliberately not awaited: on some OEM builds (MIUI) the plugin's own
    // start check waits out a long timeout even though the service is already
    // up, and the recording must not sit idle waiting for that verdict.
    unawaited(_startService(title, generation));
  }

  Future<void> _startIosLiveActivity(String title, int generation) async {
    final push = _pushNotification;
    if (push == null) return;
    final created = await push.createLiveActivity(_liveActivityId, {
      'kind': 'recording',
      'title': title,
      'paused': false,
      'startedAtMs': DateTime.now().millisecondsSinceEpoch,
      'elapsedSeconds': 0,
    });
    if (generation != _generation) {
      if (created) {
        await push.endLiveActivity(_liveActivityId);
      }
      return;
    }
    _liveActivityActive = created;
  }

  Future<void> _updateIosLiveActivity({
    required bool paused,
    required int elapsedSeconds,
  }) async {
    if (!Platform.isIOS || !_liveActivityActive) return;
    final push = _pushNotification;
    if (push == null) return;
    final startedAtMs =
        DateTime.now().millisecondsSinceEpoch - (elapsedSeconds * 1000);
    await push.updateLiveActivity(_liveActivityId, {
      'kind': 'recording',
      'title': _currentTitle,
      'paused': paused,
      'startedAtMs': startedAtMs,
      'elapsedSeconds': elapsedSeconds,
    });
  }

  Future<void> _endIosLiveActivity(int stopGeneration) async {
    if (!Platform.isIOS || !_liveActivityActive || stopGeneration != _generation) {
      return;
    }
    _liveActivityActive = false;
    await _pushNotification?.endLiveActivity(_liveActivityId);
  }

  Future<void> _startService(String title, int generation) async {
    final initialText = Platform.isIOS
        ? 'Live · Started at $_startedAtLabel'
        : 'AtomicOS is recording and transcribing';
    final result = await FlutterForegroundTask.startService(
      serviceId: _serviceId,
      serviceTypes: const [ForegroundServiceTypes.microphone],
      notificationTitle: 'Recording - $title',
      notificationText: initialText,
      notificationButtons: const [
        NotificationButton(id: actionPause, text: 'Pause'),
        NotificationButton(id: actionStop, text: 'Stop'),
      ],
      callback: recordingSessionCallback,
    );

    if (result is ServiceRequestFailure) {
      // Usually a false negative: the service is up, the check just timed out.
      debugPrint('🎙️ [RecordingSession] start reported: ${result.error}');
    }

    final running = await _confirmRunning();
    if (generation != _generation) {
      // Stopped while we were confirming - make sure it stays stopped.
      if (running) {
        try {
          await FlutterForegroundTask.stopService();
        } catch (_) {}
      }
      return;
    }

    _active = running;
    if (running) {
      if (_isPaused) {
        unawaited(markPaused(_latestElapsed));
      } else {
        unawaited(markRunning(_latestElapsed));
      }
    } else {
      FlutterForegroundTask.removeTaskDataCallback(_onTaskData);
      debugPrint('🎙️ [RecordingSession] service did not come up');
    }
  }

  /// Waits for the service to actually be up - OEM builds can be slow to
  /// report it, and a wrong "not running" state leaves the notification behind.
  Future<bool> _confirmRunning() async {
    for (var attempt = 0; attempt < 10; attempt++) {
      try {
        if (await FlutterForegroundTask.isRunningService) return true;
      } catch (error) {
        debugPrint('🎙️ [RecordingSession] state check failed: $error');
      }
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    return false;
  }

  /// Updates the notification (timer text and/or the Pause/Resume buttons).
  Future<void> updateStatus({
    String? title,
    String? text,
    List<NotificationButton>? buttons,
  }) async {
    if (!_active) return;
    try {
      await FlutterForegroundTask.updateService(
        notificationTitle: title,
        notificationText: text,
        notificationButtons: buttons,
      );
    } catch (error) {
      debugPrint('🎙️ [RecordingSession] update failed: $error');
    }
  }

  /// Updates the notification to the running state (Pause / Stop).
  Future<void> markRunning(String elapsed) async {
    _latestElapsed = elapsed;
    _isPaused = false;
    unawaited(
      _updateIosLiveActivity(
        paused: false,
        elapsedSeconds: _parseElapsedSeconds(elapsed),
      ),
    );
    await updateStatus(
      text: Platform.isIOS
          ? 'Live · Started at $_startedAtLabel'
          : '$elapsed · recording',
      buttons: const [
        NotificationButton(id: actionPause, text: 'Pause'),
        NotificationButton(id: actionStop, text: 'Stop'),
      ],
    );
  }

  /// Updates the notification to the paused state (Resume / Stop).
  Future<void> markPaused(String elapsed) async {
    _latestElapsed = elapsed;
    _isPaused = true;
    unawaited(
      _updateIosLiveActivity(
        paused: true,
        elapsedSeconds: _parseElapsedSeconds(elapsed),
      ),
    );
    await updateStatus(
      text: Platform.isIOS
          ? 'Paused at $elapsed · Tap to resume'
          : '$elapsed · paused',
      buttons: const [
        NotificationButton(id: actionResume, text: 'Resume'),
        NotificationButton(id: actionStop, text: 'Stop'),
      ],
    );
  }

  String get _startedAtLabel {
    final dt = (_startedAt ?? DateTime.now()).toLocal();
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $period';
  }

  /// Stops the service - the recording UI is gone or the session ended.
  ///
  /// Deliberately not awaited internally (same MIUI reason as [start]): the
  /// plugin's own state calls can wait out an OEM-defined eternity even when
  /// the service is long gone, and finishing a recording must never sit on
  /// that verdict. The teardown still runs - bounded and retried - in the
  /// background.
  Future<void> stop() async {
    final stopGeneration = ++_generation;
    FlutterForegroundTask.removeTaskDataCallback(_onTaskData);
    _active = false;

    unawaited(_endIosLiveActivity(stopGeneration));
    unawaited(_stopService(stopGeneration));
  }

  int _parseElapsedSeconds(String elapsed) {
    final parts = elapsed.split(':').map((p) => int.tryParse(p) ?? 0).toList();
    if (parts.length == 3) {
      return parts[0] * 3600 + parts[1] * 60 + parts[2];
    }
    if (parts.length == 2) {
      return parts[0] * 60 + parts[1];
    }
    return 0;
  }

  /// Bounded teardown for [stop]: every plugin call gets a timeout, and the
  /// whole stop is retried once before giving up.
  Future<void> _stopService(int stopGeneration) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      if (stopGeneration != _generation) return;
      try {
        if (!await FlutterForegroundTask.isRunningService
            .timeout(_pluginStopTimeout)) {
          return;
        }
        if (stopGeneration != _generation) return;
        await FlutterForegroundTask.stopService().timeout(_pluginStopTimeout);
        return;
      } catch (error) {
        debugPrint(
          '🎙️ [RecordingSession] stop attempt ${attempt + 1} failed: $error',
        );
      }
    }
  }

  void _initialize() {
    if (_initialized) return;
    _initialized = true;

    // Lets the service isolate talk back to this one (button taps).
    FlutterForegroundTask.initCommunicationPort();

    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'atomicos_recording',
        channelName: 'Recording',
        channelDescription:
            'Shown while AtomicOS is recording and transcribing in the background.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        onlyAlertOnce: true,
      ),
      // Show the iOS recording notification so users have visible Lock Screen /
      // Notification Center confirmation while the Live Activity widget target is
      // disabled or unsupported on the current device.
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        allowWakeLock: true,
        allowWifiLock: false,
      ),
    );
  }

  void _onTaskData(Object data) {
    final action = data.toString();
    debugPrint('🎙️ [RecordingSession] notification action: $action');
    onAction?.call(action);
  }
}

/// Entry point for the service isolate, required to be a top-level function.
@pragma('vm:entry-point')
void recordingSessionCallback() {
  FlutterForegroundTask.setTaskHandler(_RecordingSessionTaskHandler());
}

class _RecordingSessionTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}

  @override
  void onNotificationButtonPressed(String id) {
    // Hand the tap to the main isolate, which owns the recording.
    FlutterForegroundTask.sendDataToMain(id);
  }

  @override
  void onNotificationPressed() {
    FlutterForegroundTask.launchApp();
  }
}
