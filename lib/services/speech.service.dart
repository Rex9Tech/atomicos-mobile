// lib/services/speech.service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:record/record.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/api.service.dart';
import 'package:atomicos_mobile/services/audio_gain_processor.dart';
import 'package:atomicos_mobile/services/permission.service.dart';
import 'package:atomicos_mobile/services/socket.service.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

/// Shared live STT + TTS client. Any controller can `Get.find<SpeechService>()`.
///
/// Owns the microphone, SpeechLiveChannel PCM stream, TTS HTTP queue, and
/// URL playback. Feature controllers keep their own text fields and message UI.
class SpeechService extends GetxService with WidgetsBindingObserver {
  static const MethodChannel _audioSessionChannel = MethodChannel(
    'atomicos/audio_session',
  );

  late final ApiService _api;
  late final SocketService _socket;
  late final PermissionService _permissions;
  final AudioRecorder _recorder = AudioRecorder();
  final AudioGainProcessor _gainProcessor = AudioGainProcessor();
  AudioPlayer? _player;

  final RxBool isListening = false.obs;
  final RxBool isReconnectingCaptions = false.obs;
  final RxDouble voiceLevel = 0.0.obs;
  final RxBool isPlaying = false.obs;
  final RxString liveText = ''.obs;

  /// Speaker-labeled turns streamed by the live channel's "diarized" events.
  /// Append-only per session; cleared when a new recording starts.
  final RxList<LiveSpeakerSegment> liveSegments = <LiveSpeakerSegment>[].obs;

  /// How long to keep the live-STT subscription open after asking the backend
  /// to stop, so the final phrase is not lost. Callers doing instant inline
  /// stop or cancel pass `Duration.zero` or call [cancelListening].
  static const Duration _finalPhraseGrace = Duration(milliseconds: 600);

  /// Recognition language for backend STT (BCP-47), following the app locale:
  /// a Burmese UI transcribes Burmese speech. Without a hint the live model
  /// mis-detects real recordings (observed Spanish / Chinese / Vietnamese
  /// fragments on Burmese audio).
  String get sttLanguage {
    final code = (Get.locale?.languageCode ?? 'en').toLowerCase();
    return code == 'my' ? 'my-MM' : 'en-US';
  }

  /// The user's chosen language for live recordings (persisted; empty until a
  /// choice is made). [activeRecordingLanguage] falls back to the locale
  /// default while empty.
  final RxString recordingLanguage = ''.obs;

  /// The language a live session uses: the user's pick, else the locale one.
  String get activeRecordingLanguage =>
      recordingLanguage.value.isNotEmpty
          ? recordingLanguage.value
          : sttLanguage;

  // ===== Audio capture =====
  // The mic stream is written to a WAV file while it is being forwarded to the
  // live STT socket, so a recording keeps its audio too.
  RandomAccessFile? _captureFile;
  String? _capturePath;
  int _captureBytes = 0;
  bool _captureOnly = false;

  /// When false, the mic/WAV capture still runs but PCM is not streamed to
  /// live STT (no speech-channel credits). Recording CC uses this.
  bool _liveSttDesired = true;

  bool _isStartingListen = false;
  bool _isTearingDown = false;
  Future<void>? _teardownFuture;
  bool _speechSubscribed = false;
  bool _isReattaching = false;
  int _listenEpoch = 0;
  String _speechSessionId = '';
  int _speechRetryCount = 0;
  int _micRestartAttempts = 0;
  bool _isRestartingMic = false;
  Timer? _retryTimer;
  Timer? _watchdogTimer;
  DateTime _lastTranscriptEventAt = DateTime.now();
  double _audibleSpeechSeconds = 0.0;
  static const List<int> _retryBackoffSeconds = [2, 4, 8, 15, 30];
  static const Duration _watchdogInterval = Duration(seconds: 10);
  static const Duration _staleCaptionThreshold = Duration(seconds: 35);
  static const double _audibleRmsThreshold = 260.0;
  static const int _maxMicRestartAttempts = 5;
  String _committedText = '';
  String _partialText = '';
  StreamSubscription<Amplitude>? _amplitudeSub;
  StreamSubscription<Uint8List>? _pcmSub;
  StreamSubscription<bool>? _connSub;
  StreamSubscription<PlayerState>? _playerStateSub;
  final BytesBuilder _pcmBuffer = BytesBuilder(copy: false);

  /// Set by [AudioPlayerService] so TTS can take the single native player.
  Future<void> Function()? beforeTtsPlayback;

  bool get isListenSessionActive =>
      isListening.value || _speechSubscribed || _isStartingListen;

  bool get isBusy => isListenSessionActive || isPlaying.value;

  /// While true, an active recording keeps the mic and the live-STT stream
  /// running when the app moves to the background. Set by the recording
  /// session, which also runs the foreground service Android requires.
  bool allowBackgroundListening = false;

  @override
  void onInit() {
    super.onInit();
    _api = Get.find<ApiService>();
    _socket = Get.find<SocketService>();
    _permissions = Get.find<PermissionService>();
    // Restore the last live-recording language choice.
    final stored = Get.find<StorageService>().getRecordingLanguage();
    if (stored != null && stored.isNotEmpty) {
      recordingLanguage.value = stored;
    }
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      // A recording owns the mic: the foreground service keeps it permitted in
      // the background, so the stream (and live transcript) must keep running.
      final keepAlive =
          allowBackgroundListening && (isListening.value || _speechSubscribed);
      if (keepAlive) {
        debugPrint(
          '🎤 [SpeechService] backgrounded mid-recording - keeping the mic alive',
        );
        return;
      }

      if (isListening.value || _speechSubscribed) {
        unawaited(stopListening());
      }
      if (isPlaying.value) {
        unawaited(stopPlayback());
      }
    } else if (state == AppLifecycleState.resumed) {
      if (allowBackgroundListening && isListening.value) {
        unawaited(ensureLiveStreamHealthy());
      }
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    unawaited(stopListening());
    unawaited(finishCapture());
    unawaited(stopPlayback());
    unawaited(_recorder.dispose());
    super.onClose();
  }

  // ============================================================
  // TTS (TEXT-TO-SPEECH) HTTP
  // ============================================================

  /// Queues background TTS synthesis for an existing chat message.
  Future<ApiResponse<Map<String, dynamic>>> textToSpeech(
    String messageId, {
    bool showLoading = false,
  }) async {
    final response = await _api.post(ServerRoutes.textToSpeech, {
      SpeechKeys.messageId: messageId,
    }, showLoading: showLoading);
    return _api.parseRecord<Map<String, dynamic>>(response);
  }

  // ============================================================
  // STT (SPEECH-TO-TEXT) HTTP
  // ============================================================

  /// Transcribes recorded audio bytes synchronously using `/v1/speech/stt`.
  Future<ApiResponse<String>> speechToTextFromFile(
    Uint8List audioBytes, {
    String filename = 'audio.wav',
    bool showLoading = true,
    String? language,
  }) async {
    final form = FormData({
      SpeechKeys.audio: MultipartFile(
        audioBytes,
        filename: filename,
        contentType: 'audio/wav',
      ),
      SpeechKeys.language: language ?? sttLanguage,
    });
    final response = await _api.postMultipart(
      ServerRoutes.speechToText,
      form,
      showLoading: showLoading,
    );
    return _api.parseRecord<String>(
      response,
      (json) => json[SpeechKeys.text]?.toString() ?? '',
    );
  }

  /// Transcribes remote audio from a URL synchronously using `/v1/speech/stt`.
  Future<ApiResponse<String>> speechToTextFromUrl(
    String audioUrl, {
    bool showLoading = true,
    String? language,
  }) async {
    final response = await _api.post(ServerRoutes.speechToText, {
      SpeechKeys.audioUrl: audioUrl,
      SpeechKeys.language: language ?? sttLanguage,
    }, showLoading: showLoading);
    return _api.parseRecord<String>(
      response,
      (json) => json[SpeechKeys.text]?.toString() ?? '',
    );
  }

  // ============================================================
  // TTS PLAYBACK
  // ============================================================
  Future<void> playUrl(String url) async {
    await beforeTtsPlayback?.call();
    await stopPlayback();
    isPlaying.value = true;
    try {
      final player = _player ??= AudioPlayer();
      await player.setAudioSource(
        AudioSource.uri(
          Uri.parse(url),
          tag: MediaItem(
            id: SpeechKeys.ttsMediaId,
            title: AppLocales.ai.title.tr,
          ),
        ),
      );
      _playerStateSub?.cancel();
      _playerStateSub = player.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          unawaited(stopPlayback());
        }
      });
      await player.play();
    } catch (_) {
      isPlaying.value = false;
      rethrow;
    }
  }

  Future<void> stopPlayback() async {
    _playerStateSub?.cancel();
    _playerStateSub = null;
    await _player?.stop();
    await _player?.dispose();
    _player = null;
    isPlaying.value = false;
  }

  // ============================================================
  // LIVE STT
  // ============================================================
  String _newSessionId() {
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final salt = math.Random().nextInt(0x7fffffff).toRadixString(36);
    return '${stamp}_$salt';
  }

  Future<ESpeechListenResult> startListening({
    String seed = '',
    String? capturePath,
    bool allowOfflineCapture = false,
    bool liveStt = true,
  }) async {
    final pendingTeardown = _teardownFuture;
    if (pendingTeardown != null) {
      await pendingTeardown;
    }

    if (isListening.value || _isStartingListen) {
      return ESpeechListenResult.alreadyListening;
    }

    _liveSttDesired = liveStt;
    final canStream = liveStt && _socket.isConnected.value;
    final wantsCapture = capturePath != null && capturePath.isNotEmpty;

    // Capture-only still makes sense offline (or with live STT opted out):
    // the audio is kept for a later transcription, only the live text is lost.
    if (!canStream && !(wantsCapture && allowOfflineCapture)) {
      return ESpeechListenResult.disconnected;
    }

    if (!await _permissions.requestMicrophone() ||
        !await _recorder.hasPermission()) {
      return ESpeechListenResult.permissionDenied;
    }

    await stopPlayback();

      _isStartingListen = true;
      _isReattaching = false;
      _isRestartingMic = false;
      _speechRetryCount = 0;
      _micRestartAttempts = 0;
      _audibleSpeechSeconds = 0.0;
      _lastTranscriptEventAt = DateTime.now();
      _gainProcessor.reset();
      _retryTimer?.cancel();
      _retryTimer = null;
      _watchdogTimer?.cancel();
      _watchdogTimer = null;
      isReconnectingCaptions.value = false;
      final epoch = ++_listenEpoch;
      _speechSessionId = _newSessionId();
    try {
      _committedText = seed;
      _partialText = '';
      if (seed.isEmpty) liveSegments.clear();
      liveText.value = seed;
      _captureOnly = !canStream;

      if (canStream) {
        final subscribed = await _socket.subscribe(
          SpeechKeys.channel,
          params: {
            SpeechKeys.language: activeRecordingLanguage,
            SpeechKeys.sessionId: _speechSessionId,
          },
        );
        if (epoch != _listenEpoch) {
          if (subscribed) {
            _socket.perform(SpeechKeys.channel, SpeechKeys.cancel);
            _socket.unsubscribe(SpeechKeys.channel);
          }
          return ESpeechListenResult.cancelled;
        }
        if (subscribed) {
          _speechSubscribed = true;
        } else if (wantsCapture && allowOfflineCapture) {
          _captureOnly = true;
          isReconnectingCaptions.value = true;
          unawaited(_recoverFromSpeechError());
        } else {
          return ESpeechListenResult.disconnected;
        }
      }

      if (wantsCapture) {
        await _openCapture(capturePath);
      }

      await _configureFarFieldAudioSession();

      final stream = await _recorder.startStream(_buildRecordConfig());
      // Re-apply far-field measurement mode and input gain after recorder
      // startup so record_darwin cannot reset AVAudioSession properties.
      await _configureFarFieldAudioSession();
      if (epoch != _listenEpoch) {
        if (_speechSubscribed) {
          _speechSubscribed = false;
          _socket.perform(SpeechKeys.channel, SpeechKeys.cancel);
          _socket.unsubscribe(SpeechKeys.channel);
        }
        try {
          if (await _recorder.isRecording()) {
            await _recorder.stop();
          }
        } catch (e) {
          debugPrint('🎤 [SpeechService] Recorder stop error: $e');
        }
        return ESpeechListenResult.cancelled;
      }

      isListening.value = true;
      voiceLevel.value = 0;
      _lastTranscriptEventAt = DateTime.now();

      _attachRecorderStream(stream, epoch);

      await _amplitudeSub?.cancel();
      _amplitudeSub = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 100))
          .listen((amplitude) {
            voiceLevel.value = _normalizeAmplitude(amplitude.current);
          });

      _startWatchdogTimer();

      await _connSub?.cancel();
      _connSub = _socket.isConnected.listen((connected) {
        if (connected) {
          // Socket is back - re-attach the live STT session without touching
          // the mic, so the transcript resumes where it left off.
          unawaited(_reattachSpeechChannel());
          return;
        }

        if (!(isListening.value || _speechSubscribed)) return;

        if (allowBackgroundListening) {
          // Recording: keep the mic (and the audio capture) running and let
          // the channel re-attach on reconnect instead of tearing the whole
          // session down.
          _speechSubscribed = false;
          if (_liveSttDesired) {
            isReconnectingCaptions.value = true;
          }
          debugPrint(
            '🎤 [SpeechService] socket dropped - mic kept, STT will re-attach',
          );
          return;
        }

        unawaited(stopListening());
      });

      return _captureOnly
          ? ESpeechListenResult.capturedOffline
          : ESpeechListenResult.started;
    } catch (e) {
      debugPrint('🎤 [SpeechService] Error starting live listen: $e');
      await stopListening();
      return ESpeechListenResult.failed;
    } finally {
      _isStartingListen = false;
    }
  }

  Future<void> stopListening({Duration? finalPhraseGrace}) {
    if (_isTearingDown && _teardownFuture != null) {
      return _teardownFuture!;
    }
    if (!isListening.value && !_speechSubscribed && !_isStartingListen) {
      return Future.value();
    }
    // Flip reactive UI state and promote any in-flight partial BEFORE awaiting
    // recorder/socket teardown so Stop responds instantaneously.
    _promotePendingPartialToLiveText();
    isListening.value = false;
    voiceLevel.value = 0;
    isReconnectingCaptions.value = false;
    final grace = finalPhraseGrace ?? _finalPhraseGrace;
    if (grace <= Duration.zero && _speechSubscribed) {
      _pcmBuffer.clear();
      _speechSubscribed = false;
      _socket.perform(SpeechKeys.channel, SpeechKeys.cancel);
      _socket.unsubscribe(SpeechKeys.channel);
    }
    _isTearingDown = true;
    _listenEpoch++;
    final future = _performStopListening(
      immediate: false,
      finalPhraseGrace: grace,
    ).whenComplete(() {
      _isTearingDown = false;
      _teardownFuture = null;
    });
    _teardownFuture = future;
    return future;
  }

  /// Aborts live STT immediately with zero socket grace wait and discards any
  /// unpromoted partial hypothesis so Cancel responds in 0ms.
  Future<void> cancelListening() {
    _partialText = '';
    final wasListening = isListening.value;
    final wasSubscribed = _speechSubscribed;
    _speechSubscribed = false;
    isListening.value = false;
    voiceLevel.value = 0;
    isReconnectingCaptions.value = false;
    _pcmBuffer.clear();

    if (wasSubscribed) {
      _socket.perform(SpeechKeys.channel, SpeechKeys.cancel);
      _socket.unsubscribe(SpeechKeys.channel);
    }

    if (_isTearingDown && _teardownFuture != null) {
      _listenEpoch++;
      return _teardownFuture!;
    }
    if (!wasListening &&
        !wasSubscribed &&
        !_isStartingListen &&
        _pcmSub == null) {
      return Future.value();
    }
    _isTearingDown = true;
    _listenEpoch++;
    final future = _performStopListening(
      immediate: true,
      finalPhraseGrace: Duration.zero,
    ).whenComplete(() {
      _isTearingDown = false;
      _teardownFuture = null;
    });
    _teardownFuture = future;
    return future;
  }

  void _promotePendingPartialToLiveText() {
    final partial = _partialText.trim();
    if (partial.isNotEmpty) {
      _committedText = _joinSpeech(_committedText, partial);
      liveText.value = _committedText;
    } else {
      _committedText = liveText.value;
    }
    _partialText = '';
  }

  Future<void> _performStopListening({
    required bool immediate,
    required Duration finalPhraseGrace,
  }) async {
    _retryTimer?.cancel();
    _retryTimer = null;
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    _isRestartingMic = false;
    _audibleSpeechSeconds = 0.0;
    _gainProcessor.reset();
    isReconnectingCaptions.value = false;
    await _pcmSub?.cancel();
    _pcmSub = null;
    await _amplitudeSub?.cancel();
    _amplitudeSub = null;
    await _connSub?.cancel();
    _connSub = null;

    if (immediate) {
      _pcmBuffer.clear();
    } else if (_pcmBuffer.isNotEmpty) {
      _flushPcm();
      _pcmBuffer.clear();
    } else {
      _pcmBuffer.clear();
    }

    try {
      if (await _recorder.isRecording()) {
        await _recorder.stop();
      }
    } catch (e) {
      debugPrint('🎤 [SpeechService] Teardown recorder stop error: $e');
    }

    if (_speechSubscribed) {
      final shouldFlush = !immediate && finalPhraseGrace > Duration.zero;
      _socket.perform(
        SpeechKeys.channel,
        immediate ? SpeechKeys.cancel : SpeechKeys.stop,
      );
      if (shouldFlush) {
        await Future<void>.delayed(finalPhraseGrace);
      }
      if (_speechSubscribed) {
        _socket.unsubscribe(SpeechKeys.channel);
        _speechSubscribed = false;
      }
    }

    isListening.value = false;
    voiceLevel.value = 0;
    _committedText = liveText.value;
    _partialText = '';
  }

  /// Called by [SocketController] for SpeechLiveChannel partial/final/error.
  void onSpeechEvent(SocketMessage event, ESpeechEventType eventType) {
    if (!_speechSubscribed && !isListening.value) return;

    switch (eventType) {
      case ESpeechEventType.partial:
        // Partials are the full current hypothesis for the unfinished phrase -
        // always replace, never append. Myanmar STT often re-emits nearly the
        // same text with different spacing; joining those duplicated the line
        // ~10× before the final arrived.
        final nextPartial = (event.message ?? '').trim();
        if (nextPartial.isEmpty) return;
        _speechRetryCount = 0;
        _lastTranscriptEventAt = DateTime.now();
        _audibleSpeechSeconds = 0.0;
        if (_sameSpeechHypothesis(_partialText, nextPartial)) {
          // Spacing-only / growing-prefix churn - keep the longer form and
          // skip a liveText rewrite when nothing visible changed.
          if (nextPartial.length >= _partialText.length) {
            _partialText = nextPartial;
          }
        } else {
          _partialText = nextPartial;
        }
        final merged = _joinSpeech(_committedText, _partialText);
        if (merged != liveText.value) {
          liveText.value = merged;
        }
      case ESpeechEventType.finalPhrase:
        final nextFinal = (event.message ?? '').trim();
        _speechRetryCount = 0;
        _lastTranscriptEventAt = DateTime.now();
        _audibleSpeechSeconds = 0.0;
        // Final supersedes the in-flight partial. Prefer the final text; if
        // the server sent an empty final, promote whatever partial we have.
        final phrase = nextFinal.isNotEmpty ? nextFinal : _partialText;
        _partialText = '';
        if (phrase.isEmpty) return;
        _committedText = _joinSpeech(_committedText, phrase);
        liveText.value = _committedText;
      case ESpeechEventType.diarized:
        _lastTranscriptEventAt = DateTime.now();
        _audibleSpeechSeconds = 0.0;
        _ingestDiarized(event);
      case ESpeechEventType.error:
        if (shouldAutoRecoverSpeechError) {
          unawaited(_recoverFromSpeechError());
        } else {
          unawaited(stopListening());
        }
      case ESpeechEventType.unknown:
        break;
    }
  }

  /// Appends the speaker-labeled turns of a "diarized" batch. The server sends
  /// only turns not yet delivered, so the list stays in order and duplicates
  /// at the window seam can be skipped by comparing the last entry.
  void _ingestDiarized(SocketMessage event) {
    final raw = event.data?[SpeechKeys.segments];
    if (raw is! List) return;

    for (final entry in raw) {
      if (entry is! Map) continue;
      final text = entry[SpeechKeys.text]?.toString().trim() ?? '';
      if (text.isEmpty) continue;
      final speaker =
          entry[SpeechKeys.speaker]?.toString().trim() ?? 'Speaker';
      if (liveSegments.isNotEmpty) {
        final last = liveSegments.last;
        if (last.text == text && last.speaker == speaker) continue;
      }
      liveSegments.add(
        LiveSpeakerSegment(
          speaker: speaker,
          text: text,
          start: _toSeconds(entry[SpeechKeys.start]),
          end: _toSeconds(entry[SpeechKeys.end]),
        ),
      );
    }
  }

  double _toSeconds(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  void _onPcmChunk(Uint8List chunk) {
    final boosted = _gainProcessor.process(chunk);
    if (_speechSubscribed &&
        !isReconnectingCaptions.value &&
        _gainProcessor.lastOutputRms >= _audibleRmsThreshold) {
      final chunkSeconds =
          chunk.length /
          (AppConstants.speechSampleRate * AppConstants.speechNumChannels * 2);
      _audibleSpeechSeconds += chunkSeconds;
    }

    _writeCapture(boosted);
    if (_captureOnly) return;
    _pcmBuffer.add(boosted);
    if (_pcmBuffer.length >= AppConstants.speechChunkBytes) {
      _flushPcm();
    }
  }

  /// Exposed for unit testing of classroom DSP + stale-caption watchdog flow.
  @visibleForTesting
  void processAudioChunkForTest(Uint8List chunk) => _onPcmChunk(chunk);

  RecordConfig _buildRecordConfig() {
    final isIos = Platform.isIOS;
    return RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: AppConstants.speechSampleRate,
      numChannels: AppConstants.speechNumChannels,
      streamBufferSize: AppConstants.speechChunkBytes,
      // On iOS, disable VoiceProcessingIO autoGain/noiseSuppress so distant
      // classroom voices are not gated; software AudioGainProcessor boosts range.
      autoGain: !isIos,
      noiseSuppress: !isIos,
      echoCancel: false,
      androidConfig: const AndroidRecordConfig(
        audioSource: AndroidAudioSource.voiceRecognition,
      ),
      iosConfig: const IosRecordConfig(
        categoryOptions: [
          IosAudioCategoryOption.defaultToSpeaker,
          IosAudioCategoryOption.allowBluetooth,
          IosAudioCategoryOption.allowBluetoothA2DP,
        ],
      ),
      // The default (pause) stops the mic whenever another app takes audio
      // focus - joining the meeting in Zoom, media playback, a call. A
      // recorder must keep capturing through that.
      audioInterruption: AudioInterruptionMode.none,
    );
  }

  void _attachRecorderStream(Stream<Uint8List> stream, int epoch) {
    _pcmSub?.cancel();
    _pcmSub = stream.listen(
      _onPcmChunk,
      onError: (Object e) {
        debugPrint('🎤 [SpeechService] PCM stream error: $e');
        if (allowBackgroundListening &&
            isListening.value &&
            !_isTearingDown &&
            epoch == _listenEpoch) {
          unawaited(_restartRecorderStream(epoch));
        } else {
          unawaited(stopListening());
        }
      },
      onDone: () {
        if (allowBackgroundListening &&
            isListening.value &&
            !_isTearingDown &&
            epoch == _listenEpoch) {
          debugPrint('🎤 [SpeechService] PCM stream ended unexpectedly - recovering mic');
          unawaited(_restartRecorderStream(epoch));
        }
      },
    );
  }

  Future<void> _restartRecorderStream(int epoch) async {
    if (_isRestartingMic || epoch != _listenEpoch || !isListening.value || _isTearingDown) {
      return;
    }
    if (_micRestartAttempts >= _maxMicRestartAttempts) {
      debugPrint('🎤 [SpeechService] Max mic restarts reached ($_maxMicRestartAttempts)');
      unawaited(stopListening());
      return;
    }

    _isRestartingMic = true;
    _micRestartAttempts++;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      if (epoch != _listenEpoch || !isListening.value || _isTearingDown) return;

      try {
        if (await _recorder.isRecording()) {
          await _recorder.stop();
        }
      } catch (_) {
        // Ignore stop error on broken stream before re-opening.
      }

      await _configureFarFieldAudioSession();
      final stream = await _recorder.startStream(_buildRecordConfig());
      await _configureFarFieldAudioSession();
      if (epoch != _listenEpoch || !isListening.value || _isTearingDown) return;

      _attachRecorderStream(stream, epoch);
      await _amplitudeSub?.cancel();
      _amplitudeSub = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 100))
          .listen((amplitude) {
            voiceLevel.value = _normalizeAmplitude(amplitude.current);
          });
      debugPrint('🎤 [SpeechService] Recorder stream recovered (attempt $_micRestartAttempts)');
    } catch (e) {
      debugPrint('🎤 [SpeechService] Mic recovery attempt $_micRestartAttempts failed: $e');
      if (epoch == _listenEpoch && isListening.value && !_isTearingDown) {
        _isRestartingMic = false;
        unawaited(_restartRecorderStream(epoch));
      }
    } finally {
      _isRestartingMic = false;
    }
  }

  void _startWatchdogTimer() {
    _watchdogTimer?.cancel();
    if (!allowBackgroundListening) return;

    _watchdogTimer = Timer.periodic(_watchdogInterval, (_) {
      unawaited(runWatchdogCheck());
    });
  }

  /// Periodic health check for multi-hour recordings:
  /// re-attaches dropped caption subscriptions and rotates stalled upstream
  /// STT streams when audible speech produces no transcript for 35s+.
  @visibleForTesting
  Future<void> runWatchdogCheck({DateTime? now}) async {
    if (!allowBackgroundListening ||
        !isListening.value ||
        !_liveSttDesired ||
        _isTearingDown) {
      _watchdogTimer?.cancel();
      _watchdogTimer = null;
      return;
    }

    if (!_speechSubscribed &&
        !_isReattaching &&
        (_retryTimer == null || !_retryTimer!.isActive)) {
      if (_socket.isConnected.value) {
        await _reattachSpeechChannel();
      }
      return;
    }

    if (_speechSubscribed && !isReconnectingCaptions.value) {
      final elapsed = (now ?? DateTime.now()).difference(_lastTranscriptEventAt);
      if (_audibleSpeechSeconds >= 35.0 && elapsed >= _staleCaptionThreshold) {
        debugPrint(
          '🎤 [SpeechService] Stale captions detected (${_audibleSpeechSeconds.toStringAsFixed(0)}s speech with no events) - recovering live STT',
        );
        _audibleSpeechSeconds = 0.0;
        await _recoverFromSpeechError();
      } else if (!_isRestartingMic && _micRestartAttempts > 0) {
        _micRestartAttempts = 0;
      }
    }
  }

  // ============================================================
  // AUDIO CAPTURE (WAV)
  // ============================================================

  /// Opens [path] for capture. Called on resume too - an already open file is
  /// kept, so one recording produces one continuous WAV.
  Future<void> _openCapture(String path) async {
    if (_captureFile != null) {
      if (_capturePath == path) return;
      await finishCapture();
    }

    try {
      final file = File(path);
      await file.parent.create(recursive: true);
      final handle = await file.open(mode: FileMode.write);
      handle.writeFromSync(_wavHeader(0));
      _captureFile = handle;
      _capturePath = path;
      _captureBytes = 0;
    } catch (error) {
      debugPrint('🎤 [SpeechService] capture open error: $error');
      _captureFile = null;
      _capturePath = null;
    }
  }

  void _writeCapture(Uint8List chunk) {
    final handle = _captureFile;
    if (handle == null) return;

    try {
      handle.writeFromSync(chunk);
      _captureBytes += chunk.length;
    } catch (error) {
      debugPrint('🎤 [SpeechService] capture write error: $error');
    }
  }

  /// Opens [nextPath] and atomically swaps the active WAV capture target so
  /// incoming PCM frames continue writing without interruption while the
  /// previous segment header is finalized and closed. Returns the closed
  /// segment path when non-empty, or null if zero PCM bytes were written.
  Future<String?> rotateCapture(String nextPath) async {
    final oldHandle = _captureFile;
    final oldPath = _capturePath;
    final oldBytes = _captureBytes;
    if (oldHandle == null || oldPath == null) return null;

    RandomAccessFile? nextHandle;
    try {
      final file = File(nextPath);
      await file.parent.create(recursive: true);
      nextHandle = await file.open(mode: FileMode.write);
      nextHandle.writeFromSync(_wavHeader(0));
    } catch (error) {
      debugPrint('🎤 [SpeechService] capture rotate open error: $error');
      return null;
    }

    // Swap active file references synchronously before async flush/close on oldHandle.
    _captureFile = nextHandle;
    _capturePath = nextPath;
    _captureBytes = 0;

    try {
      if (oldBytes > 0) {
        oldHandle.setPositionSync(0);
        oldHandle.writeFromSync(_wavHeader(oldBytes));
      }
      await oldHandle.flush();
      await oldHandle.close();
    } catch (error) {
      debugPrint('🎤 [SpeechService] capture rotate close error: $error');
      return null;
    }

    if (oldBytes > 0) return oldPath;

    try {
      final empty = File(oldPath);
      if (await empty.exists()) await empty.delete();
    } catch (_) {}
    return null;
  }

  @visibleForTesting
  Future<void> openCaptureForTest(String path) => _openCapture(path);

  @visibleForTesting
  void writeCaptureForTest(Uint8List chunk) => _writeCapture(chunk);

  /// Finalizes the captured WAV (real header, then close) and returns its path,
  /// or null when nothing was captured.
  Future<String?> finishCapture() async {
    final handle = _captureFile;
    final path = _capturePath;
    final bytes = _captureBytes;
    _captureFile = null;
    _capturePath = null;
    _captureBytes = 0;

    if (handle == null || path == null) return null;

    try {
      if (bytes > 0) {
        handle.setPositionSync(0);
        handle.writeFromSync(_wavHeader(bytes));
      }
      await handle.flush();
      await handle.close();
    } catch (error) {
      debugPrint('🎤 [SpeechService] capture close error: $error');
      return null;
    }

    return bytes > 0 ? path : null;
  }

  /// Repairs a WAV file whose RIFF/data sizes remained 0 after a mid-recording
  /// process crash. Returns true when a repair was written.
  static Future<bool> repairWavHeaderIfNeeded(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return false;
      final totalLen = await file.length();
      if (totalLen <= 44) return false;

      final handle = await file.open(mode: FileMode.append);
      try {
        await handle.setPosition(0);
        final header = await handle.read(44);
        if (header.length < 44) return false;

        final riff = String.fromCharCodes(header.sublist(0, 4));
        final wave = String.fromCharCodes(header.sublist(8, 12));
        final dataTag = String.fromCharCodes(header.sublist(36, 40));
        if (riff != 'RIFF' || wave != 'WAVE' || dataTag != 'data') return false;

        int readU32(int offset) =>
            header[offset] |
            (header[offset + 1] << 8) |
            (header[offset + 2] << 16) |
            (header[offset + 3] << 24);

        final dataBytes = totalLen - 44;
        final recordedRiffSize = readU32(4);
        final recordedDataSize = readU32(40);
        if (recordedRiffSize == dataBytes + 36 && recordedDataSize == dataBytes) {
          return false;
        }

        List<int> u32Bytes(int v) => [
          v & 0xFF,
          (v >> 8) & 0xFF,
          (v >> 16) & 0xFF,
          (v >> 24) & 0xFF,
        ];
        await handle.setPosition(4);
        await handle.writeFrom(u32Bytes(dataBytes + 36));
        await handle.setPosition(40);
        await handle.writeFrom(u32Bytes(dataBytes));
        await handle.flush();
        return true;
      } finally {
        await handle.close();
      }
    } catch (error) {
      debugPrint('🎤 [SpeechService] WAV header repair skipped: $error');
      return false;
    }
  }

  /// Minimal 44-byte PCM WAV header for the captured stream format.
  Uint8List _wavHeader(int dataBytes) {
    const channels = AppConstants.speechNumChannels;
    const sampleRate = AppConstants.speechSampleRate;
    const bitsPerSample = 16;
    const blockAlign = channels * bitsPerSample ~/ 8;
    const byteRate = sampleRate * blockAlign;

    final header = BytesBuilder();
    void ascii(String value) => header.add(value.codeUnits);
    void u32(int value) => header.add([
      value & 0xFF,
      (value >> 8) & 0xFF,
      (value >> 16) & 0xFF,
      (value >> 24) & 0xFF,
    ]);
    void u16(int value) => header.add([value & 0xFF, (value >> 8) & 0xFF]);

    ascii('RIFF');
    u32(36 + dataBytes);
    ascii('WAVE');
    ascii('fmt ');
    u32(16);
    u16(1);
    u16(channels);
    u32(sampleRate);
    u32(byteRate);
    u16(blockAlign);
    u16(bitsPerSample);
    ascii('data');
    u32(dataBytes);

    return header.toBytes();
  }

  /// Turns live STT on/off during an active capture session without stopping
  /// the mic. Used by meeting CC so credits are only used when captions are on.
  Future<bool> setLiveSttEnabled(bool enabled) async {
    _liveSttDesired = enabled;
    if (!isListening.value) return false;

    if (enabled) {
      if (_speechSubscribed) return true;
      if (!_socket.isConnected.value) {
        _captureOnly = true;
        return false;
      }
      await _reattachSpeechChannel();
      if (_speechSubscribed) {
        _captureOnly = false;
        return true;
      }
      return false;
    }

    _retryTimer?.cancel();
    _retryTimer = null;
    isReconnectingCaptions.value = false;
    if (_speechSubscribed) {
      _socket.perform(SpeechKeys.channel, SpeechKeys.stop);
      await Future<void>.delayed(_finalPhraseGrace);
      _socket.unsubscribe(SpeechKeys.channel);
      _speechSubscribed = false;
    }
    _captureOnly = true;
    return true;
  }

  /// True when an active recording should auto-recover from a transient
  /// speech channel error without dropping the microphone or WAV capture.
  bool get shouldAutoRecoverSpeechError =>
      allowBackgroundListening &&
      _liveSttDesired &&
      isListening.value &&
      _speechRetryCount >= 0;

  /// Verifies live STT health (e.g. when returning to foreground during a
  /// long recording) and re-attaches automatically if needed.
  Future<void> ensureLiveStreamHealthy() async {
    if (!isListening.value || !_liveSttDesired || !allowBackgroundListening) {
      return;
    }
    if (_socket.isConnected.value) {
      if (_speechSubscribed) {
        isReconnectingCaptions.value = false;
        return;
      }
      await _reattachSpeechChannel();
      if (!_speechSubscribed) {
        unawaited(_recoverFromSpeechError());
      }
    } else {
      isReconnectingCaptions.value = true;
    }
  }

  /// Re-attaches the live STT channel after a reconnect or recoverable error,
  /// leaving the mic (and the WAV capture) untouched.
  Future<void> _reattachSpeechChannel() async {
    if (!isListening.value || _speechSubscribed || _isReattaching) return;
    if (!_liveSttDesired) return;
    if (!_socket.isConnected.value) {
      if (allowBackgroundListening) {
        isReconnectingCaptions.value = true;
      }
      return;
    }

    _isReattaching = true;
    final epoch = _listenEpoch;
    if (_speechSessionId.isEmpty) {
      _speechSessionId = _newSessionId();
    }
    try {
      final subscribed = await _socket.subscribe(
        SpeechKeys.channel,
        params: {
          SpeechKeys.language: activeRecordingLanguage,
          SpeechKeys.sessionId: _speechSessionId,
        },
      );
      if (epoch != _listenEpoch) {
        if (subscribed) {
          _socket.perform(SpeechKeys.channel, SpeechKeys.stop);
          _socket.unsubscribe(SpeechKeys.channel);
        }
        return;
      }

      if (subscribed) {
        _speechSubscribed = true;
        _captureOnly = false;
        _speechRetryCount = 0;
        _audibleSpeechSeconds = 0.0;
        _lastTranscriptEventAt = DateTime.now();
        _retryTimer?.cancel();
        _retryTimer = null;
        isReconnectingCaptions.value = false;
        debugPrint('🎤 [SpeechService] live STT re-attached after reconnect');
      } else if (allowBackgroundListening && _liveSttDesired && isListening.value) {
        isReconnectingCaptions.value = true;
        unawaited(_recoverFromSpeechError());
      }
    } finally {
      _isReattaching = false;
    }
  }

  Future<void> _recoverFromSpeechError() async {
    if (!isListening.value || !_liveSttDesired) return;
    if (_retryTimer?.isActive == true) return;

    final epoch = _listenEpoch;
    _speechRetryCount++;
    isReconnectingCaptions.value = true;

    if (_speechSubscribed) {
      _speechSubscribed = false;
      _socket.unsubscribe(SpeechKeys.channel);
    }

    final backoffIndex = (_speechRetryCount - 1).clamp(
      0,
      _retryBackoffSeconds.length - 1,
    );
    final delay = Duration(seconds: _retryBackoffSeconds[backoffIndex]);

    _retryTimer = Timer(delay, () async {
      _retryTimer = null;
      if (epoch != _listenEpoch || !isListening.value || !_liveSttDesired) {
        return;
      }
      await _reattachSpeechChannel();
      if (!_speechSubscribed &&
          epoch == _listenEpoch &&
          isListening.value &&
          _liveSttDesired &&
          allowBackgroundListening) {
        unawaited(_recoverFromSpeechError());
      }
    });
  }

  void _flushPcm() {
    if (_pcmBuffer.isEmpty) return;
    if (!_speechSubscribed) {
      // Detached (socket dropped / reconnecting): drop this audio instead of
      // buffering it up - the WAV capture still has it.
      _pcmBuffer.clear();
      return;
    }
    final bytes = _pcmBuffer.takeBytes();
    if (bytes.isEmpty) return;
    _socket.perform(SpeechKeys.channel, SpeechKeys.audio, {
      SpeechKeys.chunk: base64Encode(bytes),
    });
  }

  String _joinSpeech(String committed, String incoming) {
    final next = incoming.trim();
    if (next.isEmpty) return committed;
    if (committed.isEmpty) return next;
    // Exact duplicate only (whitespace-insensitive). A suffix check would
    // falsely drop real English words ("thing" after "something").
    if (_normalizeSpeech(committed) == _normalizeSpeech(next)) {
      return committed;
    }
    if (committed.endsWith(' ') || committed.endsWith('\n')) {
      return '$committed$next';
    }
    return '$committed $next';
  }

  /// Strips whitespace / case so Myanmar spacing variants compare equal.
  String _normalizeSpeech(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'\s+'), '');
  }

  /// True when [a] and [b] are the same hypothesis ignoring spaces/case, or
  /// one is a prefix of the other (growing / shrinking partial).
  bool _sameSpeechHypothesis(String a, String b) {
    final left = _normalizeSpeech(a);
    final right = _normalizeSpeech(b);
    if (left.isEmpty || right.isEmpty) return false;
    return left == right ||
        left.startsWith(right) ||
        right.startsWith(left);
  }

  Future<void> _configureFarFieldAudioSession() async {
    if (Platform.isIOS) {
      try {
        await _audioSessionChannel.invokeMethod<bool>('configureFarField');
        return;
      } catch (error) {
        debugPrint('🎤 [SpeechService] Native iOS audio session skipped: $error');
      }
    }

    try {
      final session = await AudioSession.instance;
      await session.configure(
        AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playAndRecord,
          avAudioSessionCategoryOptions:
              AVAudioSessionCategoryOptions.defaultToSpeaker |
              AVAudioSessionCategoryOptions.allowBluetooth |
              AVAudioSessionCategoryOptions.allowBluetoothA2dp,
          avAudioSessionMode: AVAudioSessionMode.measurement,
        ),
      );
    } catch (error) {
      debugPrint('🎤 [SpeechService] AudioSession configure skipped: $error');
    }
  }

  double _normalizeAmplitude(double db) {
    return ((db + 50) / 50).clamp(0.0, 1.0);
  }
}
