import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/routes/app.routes.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../../ai/services/recording.service.dart';
import '../../home/services/home.service.dart';

/// A file staged on the recording sheet. Uploaded and attached to the
/// recording's atom when the session finishes.
class RecordingAttachment {
  const RecordingAttachment({required this.path, required this.name});

  final String path;
  final String name;
}

/// Drives the live recording sheet: the backend session record, the timer, the
/// live transcript streamed from the microphone through [SpeechService], and
/// the audio capture that is uploaded when the recording ends.
class LiveActivityController extends GetxController {
  final RecordingService _recording = Get.find<RecordingService>();
  final SpeechService _speech = Get.find<SpeechService>();
  final HomeService _home = Get.find<HomeService>();
  final RecordingSessionService _background = Get.find<RecordingSessionService>();
  final SocketService _socket = Get.find<SocketService>();

  /// Lazy - test setups that construct this controller without a storage
  /// service still work; persistence is simply skipped there.
  StorageService? get _storage =>
      Get.isRegistered<StorageService>() ? Get.find<StorageService>() : null;

  final RxString selectedSurface = 'Expanded'.obs;
  final RxBool isRecording = false.obs;
  final RxInt elapsedSeconds = 0.obs;
  final RxnString recordingId = RxnString();
  final RxBool isFinishing = false.obs;
  final RxBool notesExpanded = false.obs;
  final noteController = TextEditingController();

  void toggleNotesExpanded() => notesExpanded.toggle();

  /// Files staged on the sheet while recording; every one is uploaded and
  /// attached to the atom when the session finishes.
  final RxList<RecordingAttachment> attachments = <RecordingAttachment>[].obs;

  /// Transcript text streamed live from the mic while recording.
  final RxString liveTranscript = ''.obs;

  /// Whether the live STT session is running right now.
  final RxBool isTranscriptLive = false.obs;

  /// Whether live captions (and live STT) are on for this recording.
  /// Always starts off each session - turning on asks for confirmation
  /// because live transcription consumes credits.
  final RxBool captionsVisible = false.obs;

  /// Set when the live transcript cannot start (offline, no permission…).
  final RxnString transcriptNotice = RxnString();

  /// User-dismissed state for the inline recording transparency tip.
  final RxBool recordingTipDismissed = false.obs;

  RxBool get isReconnectingCaptions => _speech.isReconnectingCaptions;

  void dismissRecordingTip() => recordingTipDismissed.value = true;

  Timer? _ticker;
  Worker? _transcriptWorker;
  Worker? _reconnectingWorker;
  bool _started = false;

  static int _nextSessionToken = 0;
  static int? _activeSessionToken;
  late final int _sessionToken = ++_nextSessionToken;

  bool get _ownsActiveSession => _activeSessionToken == _sessionToken;

  /// Bounds how long every teardown step of [finishRecording] may wait - a
  /// stalled mic, socket or OEM plugin must never trap the user on the
  /// recording screen. Static so tests can shorten it.
  static Duration teardownTimeout = const Duration(seconds: 12);

  /// How long the finish may wait on the audio upload before moving on - the
  /// request keeps running in the background and the attach broadcasts when
  /// it lands. Static so tests can shorten it.
  static Duration uploadWaitTimeout = const Duration(seconds: 20);

  /// Where the captured audio lands while recording.
  String? _capturePath;

  /// Preserves the finalized capture file path across finish retries so a
  /// transient `/finish` failure never loses the recorded audio.
  String? _finalizedAudioPath;
  bool _captureStopped = false;

  String get formattedElapsed {
    final m = (elapsedSeconds.value ~/ 60).toString().padLeft(2, '0');
    final s = (elapsedSeconds.value % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  /// Native label of the language the live transcript is using.
  String get activeLanguageLabel =>
      recordingLanguageLabel(_speech.activeRecordingLanguage);

  /// Optional calendar event context attached when recording starts from a
  /// scheduled meeting or auto-matched to a live calendar event.
  String? _calendarTitle;
  List<Map<String, dynamic>> _calendarContacts = const [];

  /// Completes after the next rendered frame - defers UI side effects that
  /// would otherwise run while the page is still building (onInit).
  Future<void> _waitForPostFrame() {
    final completer = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) => completer.complete());
    return completer.future;
  }

  @override
  void onInit() {
    super.onInit();
    _activeSessionToken = _sessionToken;
    _readInitialMeetingArgs();
    // Mirror the shared live-STT stream into this screen's transcript panel.
    _transcriptWorker = ever<String>(
      _speech.liveText,
      (text) => liveTranscript.value = text,
    );
    _reconnectingWorker = ever<bool>(_speech.isReconnectingCaptions, (reconnecting) {
      if (captionsVisible.value) {
        isTranscriptLive.value = !reconnecting;
      }
    });
    liveTranscript.value = '';

    // Never restore a previous "on" - older builds defaulted on and persisted
    // that choice, which skipped the credit confirm on the next meeting.
    captionsVisible.value = false;
    _storage?.setCaptionsVisible(false);
    // Notification buttons (Pause / Resume / Stop) come back here.
    _background.onAction = _onBackgroundAction;
    startRecording();
  }

  /// Toggles live captions. Turning them on confirms credit use first, then
  /// starts live STT; turning them off stops streaming without ending capture.
  Future<void> toggleCaptions() async {
    if (captionsVisible.value) {
      await _applyCaptionsVisible(false);
      return;
    }

    // Unit tests have no dialog surface - treat as confirmed.
    if (!Get.testMode) {
      final context = Get.context;
      if (context == null || !context.mounted) return;

      final confirmed = await AppDialog.confirm(
        context: context,
        title: AppLocales.recording.captionsEnableTitle.tr,
        message: AppLocales.recording.captionsEnableMessage.tr,
        confirmLabel: AppLocales.recording.captionsEnableConfirm.tr,
        confirmColor: context.colors.primary,
        cancelColor: context.colors.textSecondary,
      );
      if (!confirmed) return;
      if (Get.context == null || !Get.context!.mounted) return;
    }

    await _applyCaptionsVisible(true);
  }

  Future<void> _applyCaptionsVisible(bool visible) async {
    captionsVisible.value = visible;
    // Persist off so a killed mid-session app does not reopen with CC on.
    // "On" is never restored across sessions (see onInit).
    if (!visible) {
      _storage?.setCaptionsVisible(false);
    }

    final sttOk = await _speech.setLiveSttEnabled(visible);
    isTranscriptLive.value = visible && sttOk;
    if (visible && !sttOk) {
      transcriptNotice.value = AppLocales.recording.transcriptUnavailable.tr;
    } else if (visible) {
      transcriptNotice.value = null;
    }
  }

  @override
  void onClose() {
    _ticker?.cancel();
    _transcriptWorker?.dispose();
    _reconnectingWorker?.dispose();
    if (_ownsActiveSession) {
      _activeSessionToken = null;
      _background.onAction = null;
      _speech.allowBackgroundListening = false;
      _socket.allowBackgroundReconnect = false;
      unawaited(_background.stop());
      unawaited(_speech.stopListening());
    }
    noteController.dispose();
    super.onClose();
  }

  void selectSurface(String value) {
    selectedSurface.value = value;
  }

  void _readInitialMeetingArgs() {
    final args = Get.arguments;
    if (args is! Map) return;
    final rawTitle = args['title']?.toString().trim();
    if (rawTitle != null && rawTitle.isNotEmpty) {
      _calendarTitle = rawTitle;
    }
    final rawContacts = args['contacts'];
    if (rawContacts is List) {
      _calendarContacts = rawContacts
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(growable: false);
    }
  }

  Future<void> _resolveActiveCalendarContextIfNeeded() async {
    if (_calendarTitle != null && _calendarContacts.isNotEmpty) return;
    if (!Get.isRegistered<DeviceCalendarService>()) return;

    try {
      final calendar = Get.find<DeviceCalendarService>();
      if (!calendar.isSupported || !await calendar.isConnected()) return;
      final upcoming = await calendar
          .upcomingEvents(horizon: const Duration(hours: 2))
          .timeout(const Duration(seconds: 2));
      final matched = CalendarMeeting.findActiveMeeting(upcoming);
      if (matched == null) return;

      _calendarTitle ??= matched.title.trim().isNotEmpty
          ? matched.title.trim()
          : null;
      if (_calendarContacts.isEmpty && matched.contacts.isNotEmpty) {
        _calendarContacts = matched.contacts
            .map((contact) => contact.toApiJson())
            .toList(growable: false);
      }
    } catch (_) {
      // Best-effort context enrichment; never block mic startup.
    }
  }

  Future<void> startRecording() async {
    if (_started) return;
    _started = true;

    // The controller is created while the page is still building; showing the
    // language sheet synchronously here would insert an overlay mid-build
    // ("visitChildElements() called during build"). Wait one frame first.
    await _waitForPostFrame();

    await _resolveActiveCalendarContextIfNeeded();

    // Ask which language to transcribe before the mic goes live; dismissing
    // keeps the current selection.
    await showRecordingLanguageSheet();

    isRecording.value = true;
    _startTicker();

    final effectiveTitle = _calendarTitle ?? AppLocales.recording.liveMeeting.tr;
    final result = await _recording.start(
      effectiveTitle,
      contacts: _calendarContacts.isNotEmpty ? _calendarContacts : null,
    );
    if (result.success && (result.data?.id ?? '').isNotEmpty) {
      recordingId.value = result.data!.id;
    }

    _capturePath = await _newCapturePath();
    _finalizedAudioPath = null;
    _captureStopped = false;

    // Keep the mic + live transcript alive when the user switches apps (e.g.
    // joining the meeting in Zoom). The socket must also keep reconnecting: a
    // dropped connection would otherwise stop the transcript.
    _speech.allowBackgroundListening = true;
    _socket.allowBackgroundReconnect = true;
    await _background.start(title: effectiveTitle);

    await _startLiveTranscript();
    _saveRecordingCheckpoint(title: effectiveTitle);
  }

  /// Handles a Pause / Resume / Stop tap on the recording notification.
  void _onBackgroundAction(String action) {
    switch (action) {
      case RecordingSessionService.actionPause:
        if (isRecording.value) {
          unawaited(pauseRecording());
        }
      case RecordingSessionService.actionResume:
        if (!isRecording.value && !isFinishing.value) {
          unawaited(resumeRecording());
        }
      case RecordingSessionService.actionStop:
        if (!isFinishing.value) {
          unawaited(finishRecording());
        }
    }
  }

  Future<void> toggleRecording() async {
    if (isFinishing.value) return;
    if (isRecording.value) {
      await pauseRecording();
    } else {
      await resumeRecording();
    }
  }

  /// Real length of the captured WAV in seconds (null when unavailable).
  /// 16-bit PCM mono at [AppConstants.speechSampleRate] → the byte rate is
  /// sampleRate × channels × 2; the 44-byte RIFF header is not audio.
  int? capturedAudioSeconds(String? path) {
    if (path == null || path.isEmpty) return null;
    try {
      final file = File(path);
      if (!file.existsSync()) return null;
      final dataBytes = file.lengthSync() - 44;
      if (dataBytes <= 0) return null;
      final bytesPerSecond =
          AppConstants.speechSampleRate * AppConstants.speechNumChannels * 2;
      return (dataBytes / bytesPerSecond).round().clamp(1, 24 * 3600);
    } catch (_) {
      return null;
    }
  }

  Future<void> pauseRecording() async {
    isRecording.value = false;
    _ticker?.cancel();
    // Release the mic while paused; everything captured so far is kept.
    await _speech.stopListening();
    isTranscriptLive.value = false;

    final id = recordingId.value;
    if (id != null && id.isNotEmpty) {
      await _recording.updateRecording(
        id,
        status: 'paused',
        // Report what's actually captured so far - the file, not the clock.
        durationSecs:
            capturedAudioSeconds(_capturePath) ?? elapsedSeconds.value,
      );
    }

    unawaited(_background.markPaused(formattedElapsed));
  }

  Future<void> resumeRecording() async {
    isRecording.value = true;
    _startTicker();

    final id = recordingId.value;
    if (id != null && id.isNotEmpty) {
      await _recording.updateRecording(id, status: 'recording');
    }

    unawaited(_background.markRunning(formattedElapsed));
    await _startLiveTranscript();
  }

  /// Opens the system file picker and stages the chosen file to ride along
  /// with the recording. The upload happens at finish, when the atom exists.
  Future<void> pickAttachment() async {
    try {
      final file = await FilePickerPlatform.instance.pickFile(
        type: FileType.any,
      );
      if (file == null) return;
      stageAttachment(path: file.path, name: file.name);
    } catch (error) {
      debugPrint('🎙️ [LiveActivity] attachment pick failed: $error');
      AppSnackbar.error(AppLocales.ai.filePickerFailed.tr);
    }
  }

  /// Stages a picked file - kept separate from [pickAttachment] so tests can
  /// stage files without the platform picker.
  void stageAttachment({String? path, required String name}) {
    if (path == null || path.isEmpty) {
      AppSnackbar.info(AppLocales.common.noFilePath.tr);
      return;
    }
    if (attachments.any((attachment) => attachment.path == path)) return;
    attachments.add(RecordingAttachment(path: path, name: name));
    AppSnackbar.info(AppLocales.ai.attachedFile.trParams({'name': name}));
  }

  void removeAttachment(RecordingAttachment attachment) {
    attachments.removeWhere((item) => item.path == attachment.path);
  }

  /// Tears down the active recording session and exits without calling
  /// `/finish` or creating an atom. Deletes any local temp audio capture.
  Future<void> discardRecording() async {
    if (isFinishing.value) return;
    isFinishing.value = true;
    isRecording.value = false;
    _ticker?.cancel();
    _clearOwnRecordingCheckpoint();

    try {
      await _speech
          .stopListening()
          .timeout(teardownTimeout, onTimeout: () {});
      isTranscriptLive.value = false;
      _speech.allowBackgroundListening = false;
      _socket.allowBackgroundReconnect = false;
      await _background.stop();

      final audioPath = _finalizedAudioPath ?? await _speech.finishCapture();
      _finalizedAudioPath = null;
      _capturePath = null;
      if (audioPath != null && audioPath.isNotEmpty) {
        try {
          final file = File(audioPath);
          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {}
      }

      recordingId.value = null;
      attachments.clear();
    } catch (error) {
      debugPrint('🎙️ [LiveActivity] discard teardown error: $error');
    } finally {
      isFinishing.value = false;
      AppSnackbar.dismiss();
      Get.back();
    }
  }

  Future<void> finishRecording() async {
    if (isFinishing.value) return;
    isFinishing.value = true;
    _ticker?.cancel();
    var audioPath = _finalizedAudioPath;

    try {
      // Best-effort teardown: every step is bounded so a stalled mic, socket
      // or OEM plugin can never wedge the finish (testers: "End does nothing,
      // can't exit"). Guard with `_captureStopped` so retrying finish after a
      // network error reuses `_finalizedAudioPath` without wiping audio.
      if (!_captureStopped) {
        await _speech
            .stopListening()
            .timeout(teardownTimeout, onTimeout: () {});
        isTranscriptLive.value = false;
        _speech.allowBackgroundListening = false;
        _socket.allowBackgroundReconnect = false;
        await _background.stop();
        audioPath = await _speech.finishCapture() ?? _finalizedAudioPath;
        _finalizedAudioPath = audioPath;
        _captureStopped = true;
      }
      final capturedSecs = capturedAudioSeconds(audioPath);

      var id = recordingId.value;
      final effectiveTitle =
          _calendarTitle ?? AppLocales.recording.liveMeeting.tr;
      final transcript = _speech.liveText.value.trim();
      final note = noteController.text.trim();
      final durationSecs = capturedSecs ?? elapsedSeconds.value;

      if (id == null || id.isEmpty) {
        final started = await _recording
            .start(
              effectiveTitle,
              contacts: _calendarContacts.isNotEmpty ? _calendarContacts : null,
            )
            .timeout(const Duration(seconds: 15));
        if (started.success && (started.data?.id ?? '').isNotEmpty) {
          id = started.data!.id;
          recordingId.value = id;
        }
      }

      if (id == null || id.isEmpty) {
        _queuePendingOfflineRecording(
          title: effectiveTitle,
          durationSecs: durationSecs,
          audioPath: audioPath,
          transcript: transcript,
          note: note,
        );
        _clearOwnRecordingCheckpoint();
        AppRoutes.toHome();
        AppSnackbar.info(AppLocales.media.recordingSavedOffline.tr);
        return;
      }

      _saveRecordingCheckpoint(title: effectiveTitle);

      final result = await _recording
          .finish(
            id,
            durationSecs: durationSecs,
            hasAudio: audioPath != null,
            transcript: transcript,
            note: note,
            contacts:
                _calendarContacts.isNotEmpty ? _calendarContacts : null,
          )
          .timeout(const Duration(seconds: 60));
      if (result.success) {
        final atomId = result.data?.atomId ?? '';
        if (atomId.isNotEmpty) {
          if (audioPath != null) {
            final audioQueued = await _uploadAudio(
              atomId,
              audioPath,
              recordingId: id,
            ).timeout(uploadWaitTimeout, onTimeout: () => false);
            if (!audioQueued) {
              unawaited(_recording.reprocess(id));
            }
          }
          if (attachments.isNotEmpty) {
            await _uploadAttachments(
              atomId,
              attachments.toList(),
            ).timeout(uploadWaitTimeout, onTimeout: () {});
          }
          _clearOwnRecordingCheckpoint();
          _finalizedAudioPath = null;
          // Ask which space the new note belongs to - dismissing leaves it
          // in General, and a failure here must never block the finish.
          try {
            final picked = await showMoleculePickerSheet();
            if (picked != null && picked.isNotEmpty) {
              await _home.setCategory(atomId: atomId, categoryId: picked);
              await Get.find<CategoryService>().refresh();
            }
          } catch (_) {}
          AppRoutes.toHome();
          AppSnackbar.success(AppLocales.ai.recordingSaved.tr);
          return;
        }
        _clearOwnRecordingCheckpoint();
        _finalizedAudioPath = null;
        AppSnackbar.dismiss();
        AppRoutes.toHome();
      } else {
        AppSnackbar.error(result.error ?? result.message);
        isFinishing.value = false;
      }
    } catch (error) {
      debugPrint('🎙️ [LiveActivity] finish failed: $error');
      if (await _recoverFinishedRecording(
        recordingId.value,
        audioPath: audioPath,
      )) {
        _clearOwnRecordingCheckpoint();
        _finalizedAudioPath = null;
        return;
      }
      AppSnackbar.error(AppLocales.recording.finishFailed.tr);
      isFinishing.value = false;
    }
  }

  /// The finish request can time out on the device while the server has
  /// already completed the session. Poll once and, when the atom exists, go
  /// there instead of showing a failure the user would misread.
  Future<bool> _recoverFinishedRecording(
    String? id, {
    String? audioPath,
  }) async {
    if (id == null || id.isEmpty) return false;
    try {
      final result = await _recording
          .getRecording(id)
          .timeout(const Duration(seconds: 12));
      final atomId = result.data?.atomId ?? '';
      if (result.success && atomId.isNotEmpty) {
        if (audioPath != null) {
          final queued = await _uploadAudio(
            atomId,
            audioPath,
            recordingId: id,
          ).timeout(const Duration(seconds: 10), onTimeout: () => false);
          if (!queued) {
            unawaited(_recording.reprocess(id));
          }
        } else {
          unawaited(_recording.reprocess(id));
        }
        AppRoutes.toHome();
        AppSnackbar.success(AppLocales.ai.recordingSaved.tr);
        return true;
      }
    } catch (error) {
      debugPrint('🎙️ [LiveActivity] finish recovery failed: $error');
    }
    return false;
  }

  /// Uploads the captured audio and attaches it to the finished atom, so the
  /// recording is playable from atom details.
  Future<bool> _uploadAudio(
    String atomId,
    String path, {
    String? recordingId,
  }) async {
    try {
      // The asset keeps the FILE's real length, not the wall-clock timer: the
      // file is what plays back, and the timer runs past it when background
      // chunks are dropped. Same rule as the atom's duration at finish.
      //
      // Enqueued in the background: the upload continues after this screen
      // closes, the atom picks the audio up via broadcast when it lands, and
      // the temp file is deleted only after a successful attach.
      final entry = await Get.find<MediaUploadService>().enqueueUpload(
        filePath: path,
        filename: 'recording.wav',
        // Server asset TYPES are avatar|thumbnail|subtitle|tts|attachment|
        // general - "audio" is a LISTING filter, not a type, and sends came
        // back 422 (recording never attached). `general` is correct for
        // recording audio (format=audio is derived from the extension).
        type: AssetKeys.typeGeneral,
        folder: 'recordings',
        durationSecs: capturedAudioSeconds(path) ?? elapsedSeconds.value,
        displayName: AppLocales.media.voiceRecording.tr,
        followUpType: MediaUploadConstants.followUpAttachToAtom,
        atomId: atomId,
        recordingId: recordingId,
        deleteSourceAfter: true,
      );
      if (entry.isFailed) {
        debugPrint(
          '🎙️ [LiveActivity] audio upload not queued: ${entry.errorMessage}',
        );
        return false;
      }
      return true;
    } catch (error) {
      debugPrint('🎙️ [LiveActivity] audio upload error: $error');
      return false;
    }
  }

  /// Uploads every staged attachment and attaches it to the finished atom -
  /// the same upload → attach rail the recording audio rides. One failure
  /// never stops the rest.
  Future<void> _uploadAttachments(
    String atomId,
    List<RecordingAttachment> items,
  ) async {
    for (final item in items) {
      try {
        final entry = await Get.find<MediaUploadService>().enqueueUpload(
          filePath: item.path,
          filename: item.name,
          type: AssetKeys.typeAttachment,
          folder: 'atoms',
          followUpType: MediaUploadConstants.followUpAttachToAtom,
          atomId: atomId,
          deleteSourceAfter: true,
        );
        if (entry.isFailed) {
          debugPrint(
            '🎙️ [LiveActivity] attachment not queued: ${entry.errorMessage}',
          );
        }
      } catch (error) {
        debugPrint('🎙️ [LiveActivity] attachment upload error: $error');
      }
    }
  }

  Future<String> _newCapturePath() async {
    final dir = await getApplicationSupportDirectory();
    final activeDir = Directory('${dir.path}/active_recordings');
    if (!await activeDir.exists()) {
      await activeDir.create(recursive: true);
    }
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final salt = math.Random().nextInt(0x7fffffff).toRadixString(36);
    return '${activeDir.path}/atomicos_recording_${stamp}_$salt.wav';
  }

  void _clearOwnRecordingCheckpoint() {
    final storage = _storage;
    if (storage == null) return;
    final checkpoint = storage.getActiveRecordingCheckpoint();
    if (checkpoint == null) return;

    final ownPath = _finalizedAudioPath ?? _capturePath ?? '';
    final cpPath = checkpoint['audio_path']?.toString() ?? '';
    final ownId = recordingId.value ?? '';
    final cpId = checkpoint['recording_id']?.toString() ?? '';

    final matchesPath = ownPath.isNotEmpty && cpPath == ownPath;
    final matchesId = ownId.isNotEmpty && cpId == ownId;
    final emptyCheckpoint = cpPath.isEmpty && cpId.isEmpty;
    if (matchesPath || matchesId || emptyCheckpoint) {
      storage.clearActiveRecordingCheckpoint();
    }
  }

  void _saveRecordingCheckpoint({String? title}) {
    final path = _finalizedAudioPath ?? _capturePath;
    if (path == null || path.isEmpty) return;
    _storage?.saveActiveRecordingCheckpoint({
      'recording_id': recordingId.value,
      'title': title ?? _calendarTitle ?? AppLocales.recording.liveMeeting.tr,
      'audio_path': path,
      'duration_secs': elapsedSeconds.value,
      'transcript': _speech.liveText.value.trim(),
      'note': noteController.text.trim(),
      if (_calendarContacts.isNotEmpty) 'contacts': _calendarContacts,
      'updated_at': AppDateTime.toUtcIso(DateTime.now()),
    });
  }

  void _queuePendingOfflineRecording({
    required String title,
    required int durationSecs,
    required String? audioPath,
    required String transcript,
    required String note,
  }) {
    final storage = _storage;
    if (storage == null) return;
    final list = storage.getPendingRecordings().toList();
    list.add({
      'title': title,
      'duration_secs': durationSecs,
      'audio_path': audioPath,
      'transcript': transcript,
      'note': note,
      if (_calendarContacts.isNotEmpty) 'contacts': _calendarContacts,
      'created_at': AppDateTime.toUtcIso(DateTime.now()),
    });
    storage.savePendingRecordings(list);
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      elapsedSeconds.value++;
      if (elapsedSeconds.value % 15 == 0) {
        _saveRecordingCheckpoint();
      }
      // Android can quietly refresh the ongoing FGS notification. On iOS,
      // flutter_foreground_task re-posts a UNNotification on every update and
      // always presents it as .alert - so a 1s tick floods banners. Only push
      // elapsed text on Android; pause/resume still update both platforms.
      if (Platform.isAndroid) {
        unawaited(_background.markRunning(formattedElapsed));
      }
    });
  }

  /// Starts (or resumes) the mic capture, and live STT only when captions are
  /// on. Audio is always written to [_capturePath]; STT is optional.
  Future<void> _startLiveTranscript() async {
    final captionsOn = captionsVisible.value;
    final result = await _speech.startListening(
      seed: liveTranscript.value,
      capturePath: _capturePath,
      allowOfflineCapture: true,
      liveStt: captionsOn,
    );
    final listening =
        result == ESpeechListenResult.started ||
        result == ESpeechListenResult.alreadyListening ||
        result == ESpeechListenResult.capturedOffline;
    isTranscriptLive.value =
        captionsOn &&
        (result == ESpeechListenResult.started ||
            result == ESpeechListenResult.alreadyListening);
    if (!captionsOn) {
      transcriptNotice.value = null;
    } else if (listening && isTranscriptLive.value) {
      transcriptNotice.value = null;
    } else {
      transcriptNotice.value = _noticeFor(result);
    }
  }

  String? _noticeFor(ESpeechListenResult result) {
    switch (result) {
      case ESpeechListenResult.disconnected:
        return AppLocales.recording.transcriptOffline.tr;
      case ESpeechListenResult.permissionDenied:
        return AppLocales.recording.transcriptMicNeeded.tr;
      case ESpeechListenResult.capturedOffline:
        return AppLocales.recording.transcriptOfflineRecording.tr;
      case ESpeechListenResult.alreadyListening:
        return null;
      case ESpeechListenResult.started:
        return null;
      case ESpeechListenResult.failed:
        return AppLocales.recording.transcriptUnavailable.tr;
    }
  }
}
