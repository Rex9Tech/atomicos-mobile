// lib/services/media_upload.service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:atomicos_mobile/config/app.config.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/api.service.dart';
import 'package:atomicos_mobile/services/audio_compression.service.dart';
import 'package:atomicos_mobile/services/direct_upload.service.dart';
import 'package:atomicos_mobile/services/log.service.dart';
import 'package:atomicos_mobile/services/speech.service.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

import '../modules/ai/services/recording.service.dart';
import '../modules/auth/auth.dart';

class MediaUploadException implements Exception {
  final String message;
  const MediaUploadException(this.message);

  @override
  String toString() => message;
}

/// Thin seam over `FileDownloader` so unit tests can drive the queue without
/// the native background pipeline.
abstract class UploadTransport {
  void registerCallbacks({
    required String group,
    required void Function(TaskStatusUpdate update) onStatus,
    required void Function(TaskProgressUpdate update) onProgress,
  });

  Future<void> configure();

  Future<void> start();

  Future<bool> enqueue(UploadTask task);

  Future<void> cancelTasksWithIds(List<String> ids);

  Future<TaskRecord?> recordForId(String taskId);

  Future<void> trackTasks(String group);
}

class BackgroundUploaderTransport implements UploadTransport {
  const BackgroundUploaderTransport();

  @override
  void registerCallbacks({
    required String group,
    required void Function(TaskStatusUpdate update) onStatus,
    required void Function(TaskProgressUpdate update) onProgress,
  }) {
    FileDownloader().registerCallbacks(
      group: group,
      taskStatusCallback: onStatus,
      taskProgressCallback: onProgress,
    );
  }

  @override
  Future<void> configure() async {
    // Global FileDownloader config (such as Android foreground mode) is owned
    // by MediaDownloadService. Do not override it here.
  }

  @override
  Future<void> start() async {
    try {
      await FileDownloader().start(autoCleanDatabase: true);
    } catch (error) {
      // Already started by the offline-download stack - safe to continue.
      debugPrint('ℹ️ [MediaUploadService] downloader start skipped: $error');
    }
  }

  @override
  Future<bool> enqueue(UploadTask task) => FileDownloader().enqueue(task);

  @override
  Future<void> cancelTasksWithIds(List<String> ids) =>
      FileDownloader().cancelTasksWithIds(ids);

  @override
  Future<TaskRecord?> recordForId(String taskId) =>
      FileDownloader().database.recordForId(taskId);

  @override
  Future<void> trackTasks(String group) async {
    await FileDownloader().trackTasksInGroup(
      group,
      markDownloadedComplete: false,
    );
    // Flushes updates that were processed while the app was backgrounded.
    await FileDownloader().resumeFromBackground();
  }
}

/// Background upload queue for atom files, recordings, and attachments.
///
/// The picked file is copied into app storage, enqueued with the background
/// downloader (which uploads it even when the app is backgrounded), and when
/// the upload lands a follow-up runs - creating the atom
/// (`from-asset`) or attaching the file to an existing atom - followed by a
/// local notification. No screen ever waits on the network.
class MediaUploadService extends GetxService {
  MediaUploadService({
    UploadTransport? transport,
    DirectUploadService? directUploadService,
    this.directUploadThresholdBytes =
        DirectUploadService.directUploadThresholdBytes,
  }) : _transportOverride = transport,
       _directUploadOverride = directUploadService;

  final UploadTransport? _transportOverride;
  final DirectUploadService? _directUploadOverride;
  final int directUploadThresholdBytes;
  late final UploadTransport _transport;

  late final StorageService _storage;

  /// Test seam: replaces the real follow-up network calls.
  @visibleForTesting
  Future<String?> Function(MediaUploadModel entry, String assetId)?
      debugFollowUpOverride;

  /// Test seam: replaces the direct multipart fallback upload when the native
  /// background uploader exhausts retries.
  @visibleForTesting
  Future<String?> Function(MediaUploadModel entry)? debugDirectUploadOverride;

  final RxMap<String, MediaUploadModel> entries =
      <String, MediaUploadModel>{}.obs;

  final Map<String, double> _lastPersistedProgress = {};
  final Map<String, int> _transientRetries = {};
  final Map<String, Timer> _retryTimers = {};
  Directory? _uploadsDir;
  bool _started = false;
  Future<void> _compressionChain = Future.value();
  bool _isFlushingOfflineRecordings = false;

  static const int maxTransientRecordingRetries = 2;

  @visibleForTesting
  static Duration transientRetryBaseDelay = const Duration(seconds: 3);

  @override
  void onInit() {
    super.onInit();
    _storage = Get.find<StorageService>();
    _transport = _transportOverride ?? const BackgroundUploaderTransport();
  }

  @override
  void onClose() {
    for (final timer in _retryTimers.values) {
      timer.cancel();
    }
    _retryTimers.clear();
    _transientRetries.clear();
    super.onClose();
  }

  /// Must run once at app startup (after the first frame) before uploads
  /// are enqueued. Safe to call again.
  Future<void> initializeUploader() async {
    if (_started) {
      await _ensureDir();
      return;
    }

    _transport.registerCallbacks(
      group: MediaUploadConstants.uploadTaskGroup,
      onStatus: _onTaskStatusUpdate,
      onProgress: _onTaskProgressUpdate,
    );
    await _transport.configure();
    await _transport.start();
    _started = true;

    await _ensureDir();
    _loadIndex();
    await _reconcile();

    // Deliver status updates for tasks that ran (or finished) while the app
    // was not running, so their follow-ups complete now.
    try {
      await _transport.trackTasks(MediaUploadConstants.uploadTaskGroup);
    } catch (error) {
      debugPrint('⚠️ [MediaUploadService] trackTasks skipped: $error');
    }

    await retryPendingFollowUps();
    await _recoverOrphanedRecordingCheckpoint();
    await _flushPendingOfflineRecordings();
  }

  // ============================================================
  // PUBLIC API
  // ============================================================

  List<MediaUploadModel> get orderedEntries {
    final list = entries.values.toList();
    list.sort(
      (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
            a.createdAt ?? DateTime(0),
          ),
    );
    return list;
  }

  int get activeCount => entries.values.where((e) => e.isActive).length;

  int get pendingCount => entries.values
      .where((e) => e.isActive || e.needsFollowUp || e.isFailed)
      .length;

  /// Copies [filePath] into app storage and queues the background upload.
  /// Returns immediately - the upload continues without any screen waiting.
  Future<MediaUploadModel> enqueueUpload({
    required String filePath,
    required String filename,
    String? type,
    String folder = 'atoms',
    int? durationSecs,
    String followUpType = MediaUploadConstants.followUpNone,
    String? categoryId,
    String? language,
    String? atomId,
    String? recordingId,
    int? segmentSequenceIndex,
    int? segmentStartedAtSecs,
    int? segmentEndedAtSecs,
    bool segmentIsFinal = false,
    bool deleteSourceAfter = false,
    String? displayName,
  }) async {
    await _ensureDir();

    final source = File(filePath);
    if (!await source.exists()) {
      throw const MediaUploadException('File is no longer available');
    }

    final taskId = _buildTaskId();
    final safeName = _safeFileName(filename);
    final storedDir = Directory(
      '${_uploadsDir!.path}/$taskId',
    );
    await storedDir.create(recursive: true);
    final stored = File('${storedDir.path}/$safeName');
    if (deleteSourceAfter) {
      try {
        await source.rename(stored.path);
      } catch (_) {
        await source.copy(stored.path);
        if (await source.exists()) {
          await source.delete().catchError((_) => source);
        }
      }
    } else {
      await source.copy(stored.path);
    }

    final entry = MediaUploadModel(
      taskId: taskId,
      name: filename,
      displayName: displayName ?? filename,
      type: type,
      folder: folder,
      durationSecs: durationSecs,
      state: MediaUploadConstants.stateQueued,
      followUpType: followUpType,
      categoryId: categoryId,
      language: language,
      atomId: atomId,
      recordingId: recordingId,
      segmentSequenceIndex: segmentSequenceIndex,
      segmentStartedAtSecs: segmentStartedAtSecs,
      segmentEndedAtSecs: segmentEndedAtSecs,
      segmentIsFinal: segmentIsFinal,
      localPath: stored.path,
      sourcePath: deleteSourceAfter ? filePath : null,
      deleteSourceAfter: deleteSourceAfter,
      createdAt: DateTime.now(),
    );
    _setEntry(entry);

    if (_shouldCompressRecordingWav(entry)) {
      unawaited(_queueSerializedWavCompressionAndUpload(taskId));
      return entries[taskId] ?? entry;
    }

    final queued = await _enqueueTask(entry, safeName);
    if (!queued) {
      _setEntry(
        entry.copyWith(
          state: MediaUploadConstants.stateFailed,
          errorMessage: 'Could not queue the upload',
        ),
      );
    }
    return entries[taskId] ?? entry;
  }

  bool _shouldCompressRecordingWav(MediaUploadModel entry) =>
      entry.folder == 'recordings' &&
      entry.localPath.toLowerCase().endsWith('.wav');

  Future<MediaUploadModel?> _compressStoredWavIfNeeded(String taskId) async {
    final current = entries[taskId];
    if (current == null || current.isDone) return null;
    if (!_shouldCompressRecordingWav(current)) return current;

    final file = File(current.localPath);
    if (!await file.exists()) return current;

    final compressedPath =
        await AudioCompressionService.compressWavToM4aIfPossible(
          current.localPath,
        );
    final afterCompress = entries[taskId];
    if (afterCompress == null || afterCompress.isDone) return null;
    if (compressedPath == afterCompress.localPath) return afterCompress;

    final dot = afterCompress.name.lastIndexOf('.');
    final nextName = dot > 0
        ? '${afterCompress.name.substring(0, dot)}.m4a'
        : '${afterCompress.name}.m4a';
    final nextSafeName = _safeFileName(nextName);
    final nextStored = File('${file.parent.path}/$nextSafeName');
    try {
      await File(compressedPath).rename(nextStored.path);
    } catch (_) {
      await File(compressedPath).copy(nextStored.path);
    }
    if (await file.exists()) {
      await file.delete().catchError((_) => file);
    }

    final updated = afterCompress.copyWith(
      name: nextName,
      localPath: nextStored.path,
    );
    _setEntry(updated);
    return updated;
  }

  Future<void> _queueSerializedWavCompressionAndUpload(String taskId) {
    final completer = Completer<void>();
    _compressionChain = _compressionChain.then((_) async {
      try {
        final prepared = await _compressStoredWavIfNeeded(taskId);
        if (prepared == null) return;
        final queued = await _enqueueTask(
          prepared,
          _safeFileName(prepared.name),
        );
        if (!queued && entries[taskId] != null) {
          _setEntry(
            entries[taskId]!.copyWith(
              state: MediaUploadConstants.stateFailed,
              errorMessage: 'Could not queue the upload',
            ),
          );
        }
      } catch (error) {
        debugPrint('⚠️ [MediaUploadService] queued WAV compression failed: $error');
        final current = entries[taskId];
        if (current != null && !current.isDone) {
          final queued = await _enqueueTask(
            current,
            _safeFileName(current.name),
          );
          if (!queued && entries[taskId] != null) {
            _setEntry(
              entries[taskId]!.copyWith(
                state: MediaUploadConstants.stateFailed,
                errorMessage: 'Could not queue the upload',
              ),
            );
          }
        }
      } finally {
        if (!completer.isCompleted) {
          completer.complete();
        }
      }
    });
    return completer.future;
  }

  /// Retries a failed/interrupted upload, or re-runs a pending follow-up.
  Future<void> retryUpload(String taskId) async {
    _retryTimers.remove(taskId)?.cancel();
    _transientRetries.remove(taskId);
    final entry = entries[taskId];
    if (entry == null || entry.isDone) return;

    if (entry.needsFollowUp && entry.hasUploadedAsset) {
      _setEntry(entry.copyWith(state: MediaUploadConstants.stateProcessing));
      await _runFollowUp(entries[taskId]!);
      return;
    }

    final file = File(entry.localPath);
    if (!await file.exists()) {
      _setEntry(
        entry.copyWith(
          state: MediaUploadConstants.stateFailed,
          errorMessage: 'The queued file is no longer available',
        ),
      );
      return;
    }

    _setEntry(
      entry.copyWith(
        state: MediaUploadConstants.stateQueued,
        progress: 0,
        secureRetryDone: false,
        clearErrorMessage: true,
      ),
    );
    if (_shouldCompressRecordingWav(entry)) {
      await _queueSerializedWavCompressionAndUpload(taskId);
      return;
    }

    final queued = await _enqueueTask(
      entries[taskId]!,
      _safeFileName(entry.name),
    );
    if (!queued) {
      _setEntry(
        entries[taskId]!.copyWith(
          state: MediaUploadConstants.stateFailed,
          errorMessage: 'Could not queue the upload',
        ),
      );
    }
  }

  /// Cancels an in-flight upload and removes its entry + files.
  Future<void> cancelUpload(String taskId) async {
    _retryTimers.remove(taskId)?.cancel();
    _transientRetries.remove(taskId);
    final entry = entries[taskId];
    if (entry == null) return;
    try {
      await _transport.cancelTasksWithIds([taskId]);
    } catch (_) {}
    await _cleanupFiles(entry);
    entries.remove(taskId);
    entries.refresh();
    _lastPersistedProgress.remove(taskId);
    _persistIndex();
  }

  /// Runs every follow-up that is still pending (call after app start and
  /// whenever connectivity returns).
  Future<void> retryPendingFollowUps() async {
    for (final entry in entries.values.toList()) {
      if (!entry.needsFollowUp || !entry.hasUploadedAsset) continue;
      _setEntry(entry.copyWith(state: MediaUploadConstants.stateProcessing));
      await _runFollowUp(entries[entry.taskId]!);
    }
  }

  /// Resumes pending follow-ups and retries failed uploads whose local source
  /// file is still on disk when connectivity comes back online.
  Future<void> retryPendingOnReconnect() async {
    await retryPendingFollowUps();
    await _flushPendingOfflineRecordings();
    for (final entry in entries.values.toList()) {
      if (!entry.isFailed) continue;
      if (entry.needsFollowUp && entry.hasUploadedAsset) {
        await retryUpload(entry.taskId);
        continue;
      }
      final canCompressLegacyWav = entry.folder == 'recordings' &&
          entry.localPath.toLowerCase().endsWith('.wav');
      if (entry.terminalFailure && !canCompressLegacyWav) {
        continue;
      }
      if (entry.localPath.isNotEmpty && await File(entry.localPath).exists()) {
        await retryUpload(entry.taskId);
      }
    }
  }

  // ============================================================
  // TASK BUILDING
  // ============================================================

  Future<bool> _enqueueTask(MediaUploadModel entry, String safeName) async {
    if (_shouldUseDirectChunkedUpload(entry)) {
      unawaited(_runDirectChunkedQueueEntry(entry));
      return true;
    }

    final task = _buildTask(entry, safeName);
    try {
      return await _transport.enqueue(task);
    } catch (error) {
      debugPrint('❌ [MediaUploadService] enqueue failed: $error');
      return false;
    }
  }

  bool _shouldUseDirectChunkedUpload(MediaUploadModel entry) {
    if (entry.localPath.isEmpty) return false;
    if (_directUploadOverride == null &&
        debugDirectUploadOverride == null &&
        !Get.isRegistered<ApiService>()) {
      return false;
    }
    try {
      final file = File(entry.localPath);
      if (!file.existsSync()) return false;
      final sizeBytes = file.lengthSync();
      // Supporting files attached from the Files tab upload directly so
      // inline processing stays responsive and never stalls in iOS background
      // URLSession tasks.
      if (entry.followUpType == MediaUploadConstants.followUpAttachToAtom &&
          entry.folder != 'recordings') {
        return true;
      }
      // Short recordings (< 10 MB) upload fast in the foreground instead of
      // waiting on iOS BGURLSession scheduling. Keep injected UploadTransport
      // test suites deterministic when DirectUploadService isn't overridden.
      final allowShortRecordingDirect =
          _transportOverride == null ||
          _directUploadOverride != null ||
          debugDirectUploadOverride != null;
      if (allowShortRecordingDirect &&
          entry.folder == 'recordings' &&
          sizeBytes > 0 &&
          sizeBytes < directUploadThresholdBytes) {
        return true;
      }
      return sizeBytes > directUploadThresholdBytes;
    } catch (_) {
      return false;
    }
  }

  Future<void> _runDirectChunkedQueueEntry(MediaUploadModel entry) async {
    _setEntry(
      entry.copyWith(
        state: MediaUploadConstants.stateUploading,
        clearErrorMessage: true,
      ),
    );
    final result = await _tryDirectMultipartUpload(
      entries[entry.taskId] ?? entry,
    );
    final current = entries[entry.taskId] ?? entry;
    final assetId = result.assetId ?? '';
    if (assetId.isNotEmpty) {
      _setEntry(
        current.copyWith(
          assetId: assetId,
          state: MediaUploadConstants.stateProcessing,
          progress: 1,
          clearErrorMessage: true,
        ),
      );
      await _runFollowUp(entries[current.taskId]!);
      return;
    }

    // Fall back to the background downloader when the server returns 501 or
    // when a short (< 10 MB) live recording hits a foreground transport/5xx blip.
    final isShortRecordingRetry =
        _directUploadOverride == null &&
        debugDirectUploadOverride == null &&
        current.folder == 'recordings' &&
        entries.containsKey(current.taskId) &&
        (result.statusCode == null || result.statusCode! >= 500);
    if (result.statusCode == HttpStatus.notImplemented || isShortRecordingRetry) {
      final queued = await _enqueueBackgroundTaskOnly(
        current,
        _safeFileName(current.name),
      );
      if (queued) return;
    }

    final statusCode = result.statusCode;
    final detail = result.error?.trim() ?? '';
    final failureReason = detail.isNotEmpty
        ? 'Direct chunked upload failed (${statusCode ?? 'network'}): $detail'
        : 'Direct chunked upload failed (${statusCode ?? 'network'})';
    await _failEntry(
      current,
      failureReason,
      statusCode: statusCode,
      allowDirectFallback: false,
      stackTrace: result.stackTrace,
    );
  }

  Future<bool> _enqueueBackgroundTaskOnly(
    MediaUploadModel entry,
    String safeName,
  ) async {
    final task = _buildTask(entry, safeName);
    try {
      return await _transport.enqueue(task);
    } catch (error) {
      debugPrint('❌ [MediaUploadService] enqueue failed: $error');
      return false;
    }
  }

  UploadTask _buildTask(MediaUploadModel entry, String safeName) {
    final base = AppConfig.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
    final token = _currentToken();

    final cleanTitle = AssetModel.cleanTitle(
      title: entry.displayName,
      name: entry.name,
      type: entry.type,
    );
    final fields = <String, String>{
      if ((entry.type ?? '').isNotEmpty) AssetKeys.type: entry.type!,
      if (entry.folder.isNotEmpty) AssetKeys.folder: entry.folder,
      if (cleanTitle.isNotEmpty) AssetKeys.title: cleanTitle,
      if (entry.durationSecs != null)
        AssetKeys.durationSecs: entry.durationSecs!.toString(),
    };

    return UploadTask(
      taskId: entry.taskId,
      url: '$base${ServerRoutes.uploadAsset}',
      filename: safeName,
      directory: '${MediaUploadConstants.uploadsDirName}/${entry.taskId}',
      baseDirectory: BaseDirectory.applicationSupport,
      httpRequestMethod: 'POST',
      fileField: AssetKeys.file,
      fields: fields,
      headers: {
        if (token.isNotEmpty)
          AuthHeaders.authorization: '${AppConstants.bearerPrefix}$token',
        // Sessions are platform-scoped server-side (active_session:<id>:<platform>);
        // without X-Platform the request resolves to 'web' and the session check
        // 401s ("Active session not found") even with a valid token.
        AuthHeaders.platform: AppConstants.currentPlatform,
        AuthHeaders.accept: AppConstants.contentTypeJson,
      },
      group: MediaUploadConstants.uploadTaskGroup,
      updates: Updates.statusAndProgress,
      retries: 3,
      displayName: entry.displayName.isNotEmpty ? entry.displayName : entry.name,
      metaData: jsonEncode({
        MediaUploadConstants.metaTaskId: entry.taskId,
      }),
    );
  }

  bool _looksOffline(String raw) {
    final lower = raw.toLowerCase();
    return lower.contains('socketexception') ||
        lower.contains('handshakeexception') ||
        lower.contains('connection') ||
        lower.contains('network') ||
        lower.contains('timeout') ||
        lower.contains('getaddrinfo') ||
        lower.contains('failed host lookup');
  }

  /// Maps transport/HTTP noise onto copy a user can act on. The raw message is
  /// still logged for support.
  String _friendlyUploadFailure(String raw, {int? statusCode}) {
    if (statusCode == 413) {
      return AppLocales.media.uploadFailedTooLarge.tr;
    }
    if (statusCode == 422) {
      return AppLocales.media.uploadFailedRejected.tr;
    }
    if (_looksOffline(raw)) {
      return AppLocales.media.uploadFailedConnection.tr;
    }
    return AppLocales.media.uploadFailedRetry.tr;
  }

  String _currentToken() {
    try {
      var token = '';
      if (Get.isRegistered<AuthController>()) {
        token = Get.find<AuthController>().authToken.value;
      }
      if (token.isEmpty) {
        token = _storage.getToken() ?? '';
      }
      return token;
    } catch (_) {
      return '';
    }
  }

  // ============================================================
  // CALLBACKS
  // ============================================================

  void _onTaskProgressUpdate(TaskProgressUpdate update) {
    final entry = entries[update.task.taskId];
    if (entry == null || entry.isDone || entry.needsFollowUp) return;

    final progress = update.progress.clamp(0.0, 1.0);
    _setEntry(
      entry.copyWith(
        state: entry.isFailed
            ? MediaUploadConstants.stateUploading
            : entry.state == MediaUploadConstants.stateQueued
                ? MediaUploadConstants.stateUploading
                : entry.state,
        progress: progress,
      ),
      persistProgress: _shouldPersistProgress(entry.taskId, progress),
    );

  }

  Future<void> _onTaskStatusUpdate(TaskStatusUpdate update) async {
    final entry = entries[update.task.taskId];
    if (entry == null || entry.isDone) return;

    switch (update.status) {
      case TaskStatus.enqueued:
        if (entry.isFailed || entry.needsFollowUp) return;
        _setEntry(
          entry.copyWith(
            state: MediaUploadConstants.stateQueued,
            clearErrorMessage: true,
          ),
        );
      case TaskStatus.running:
        if (entry.needsFollowUp) return;
        _setEntry(
          entry.copyWith(
            state: MediaUploadConstants.stateUploading,
            clearErrorMessage: true,
          ),
        );
      case TaskStatus.complete:
        await _handleUploadComplete(entry, update.responseBody);
      case TaskStatus.canceled:
        await _handleCanceled(entry);
      case TaskStatus.failed:
      case TaskStatus.notFound:
        await _failEntry(
          entry,
          update.exception?.description ??
              'Upload failed (${update.status.name})',
          statusCode: update.responseStatusCode,
        );
      default:
        break;
    }
  }

  Future<void> _handleUploadComplete(
    MediaUploadModel entry,
    String? responseBody,
  ) async {
    final assetId = _extractAssetId(responseBody);
    if (assetId.isEmpty) {
      _setEntry(
        entry.copyWith(
          state: MediaUploadConstants.stateNeedsFollowUp,
          errorMessage:
              'Uploaded, but the server response could not be read. Tap retry.',
        ),
      );
      return;
    }

    _retryTimers.remove(entry.taskId)?.cancel();
    _transientRetries.remove(entry.taskId);
    _setEntry(
      entry.copyWith(
        assetId: assetId,
        state: MediaUploadConstants.stateProcessing,
        progress: 1,
        clearErrorMessage: true,
      ),
    );
    await _runFollowUp(entries[entry.taskId]!);
  }

  Future<void> _runFollowUp(MediaUploadModel entry) async {
    final assetId = entry.assetId ?? '';
    if (assetId.isEmpty) return;

    try {
      String? atomId;

      if (debugFollowUpOverride != null) {
        atomId = await debugFollowUpOverride!(entry, assetId);
      } else if (entry.followUpType ==
          MediaUploadConstants.followUpAtomFromAsset) {
        atomId = await _createAtomFromAsset(entry, assetId);
      } else if (entry.followUpType ==
          MediaUploadConstants.followUpAttachToAtom) {
        final target = entry.atomId ?? '';
        if (target.isEmpty) {
          throw const MediaUploadException('Missing atom to attach to');
        }
        await _attachAssetToAtom(target, assetId);
        atomId = target;
      } else if (entry.followUpType ==
          MediaUploadConstants.followUpRegisterRecordingSegment) {
        await _registerRecordingSegment(entry, assetId);
        atomId = entry.atomId;
      }

      final done = entries[entry.taskId]!.copyWith(
        state: MediaUploadConstants.stateDone,
        atomId: atomId ?? entry.atomId,
        progress: 1,
        clearErrorMessage: true,
      );
      _retryTimers.remove(entry.taskId)?.cancel();
      _transientRetries.remove(entry.taskId);
      _setEntry(done);
      _lastPersistedProgress.remove(entry.taskId);
      await _cleanupFiles(done);
    } catch (error) {
      debugPrint('⚠️ [MediaUploadService] follow-up failed: $error');
      _setEntry(
        entries[entry.taskId]!.copyWith(
          state: MediaUploadConstants.stateNeedsFollowUp,
          errorMessage: AppLocales.media.uploadPendingAttach.tr,
        ),
      );
    }
  }

  Future<String?> _createAtomFromAsset(
    MediaUploadModel entry,
    String assetId,
  ) async {
    final api = Get.find<ApiService>();
    final body = <String, dynamic>{
      AtomKeys.assetId: assetId,
      if ((entry.categoryId ?? '').isNotEmpty)
        CategoryKeys.categoryId: entry.categoryId!,
      if ((entry.language ?? '').isNotEmpty)
        AtomKeys.language: entry.language!,
    };
    final response =
        await api.post(ServerRoutes.atomFromAsset, body, showLoading: false);
    final parsed = api.parseResponse<Map<String, dynamic>>(response, (data) {
      final record = data is Map && data[AtomKeys.atom] is Map
          ? data[AtomKeys.atom]
          : data;
      return record is Map
          ? Map<String, dynamic>.from(record)
          : <String, dynamic>{};
    });
    if (!parsed.success) {
      throw MediaUploadException(parsed.error ?? parsed.message);
    }
    final id = parsed.data?['id']?.toString() ?? '';
    return id.isEmpty ? null : id;
  }

  Future<void> _attachAssetToAtom(String atomId, String assetId) async {
    final api = Get.find<ApiService>();
    final response = await api.post(
      ServerRoutes.atomAssets(atomId),
      {AtomKeys.assetId: assetId},
      showLoading: false,
    );
    if (!response.isOk) {
      throw const MediaUploadException('Could not attach the file');
    }
  }

  Future<void> _registerRecordingSegment(
    MediaUploadModel entry,
    String assetId,
  ) async {
    final recordingId = entry.recordingId ?? '';
    final sequenceIndex = entry.segmentSequenceIndex;
    if (recordingId.isEmpty || sequenceIndex == null) {
      throw const MediaUploadException('Missing recording segment metadata');
    }

    final hasOtherPendingSegments = entries.values.any(
      (other) =>
          other.taskId != entry.taskId &&
          other.recordingId == recordingId &&
          other.followUpType ==
              MediaUploadConstants.followUpRegisterRecordingSegment &&
          !other.isDone,
    );
    final shouldFinalize = !hasOtherPendingSegments &&
        (entry.segmentIsFinal ||
            entries.values.any(
              (other) =>
                  other.recordingId == recordingId &&
                  other.followUpType ==
                      MediaUploadConstants.followUpRegisterRecordingSegment &&
                  other.segmentIsFinal,
            ));

    final result = await Get.find<RecordingService>().registerSegment(
      recordingId,
      assetId: assetId,
      sequenceIndex: sequenceIndex,
      durationSecs: entry.durationSecs,
      startedAtSecs: entry.segmentStartedAtSecs,
      endedAtSecs: entry.segmentEndedAtSecs,
      isFinal: shouldFinalize,
    );
    if (!result.success) {
      throw MediaUploadException(result.error ?? result.message);
    }
  }

  Future<void> _failEntry(
    MediaUploadModel entry,
    String message, {
    int? statusCode,
    bool allowDirectFallback = true,
    StackTrace? stackTrace,
  }) async {
    // Stale-session 401s are recoverable: the task captured its Authorization
    // header at enqueue time (see _buildTask), but the server only honors the
    // user's LATEST token (the "active session" rule) - signing in again on
    // any device rotates it, leaving older queued uploads on a dead token.
    // Re-enqueue once with the token the app holds right now instead of
    // parking the upload until someone taps retry.
    final staleSession =
        statusCode == 401 && !entry.secureRetryDone && !entry.hasUploadedAsset;
    if (staleSession) {
      final retried = entry.copyWith(
        state: MediaUploadConstants.stateQueued,
        progress: 0,
        secureRetryDone: true,
        clearErrorMessage: true,
      );
      _setEntry(retried);
      final queued = await _enqueueTask(retried, _safeFileName(retried.name));
      if (queued) {
        debugPrint(
          '♻️ [MediaUploadService] re-queued ${entry.taskId} with the current session token',
        );
        return;
      }
    }

    var effectiveStatus = statusCode;
    var isTerminal = _isTerminalStatus(effectiveStatus);
    var diagnosticMessage = message;
    var effectiveStackTrace = stackTrace;

    final canDirectFallback =
        allowDirectFallback &&
        (!isTerminal || effectiveStatus == 413) &&
        !entry.hasUploadedAsset &&
        entry.localPath.isNotEmpty &&
        await File(entry.localPath).exists();
    if (canDirectFallback) {
      final direct = await _tryDirectMultipartUpload(entry);
      final assetId = direct.assetId ?? '';
      if (assetId.isNotEmpty) {
        debugPrint(
          '♻️ [MediaUploadService] direct fallback succeeded for ${entry.taskId} ($assetId)',
        );
        _retryTimers.remove(entry.taskId)?.cancel();
        _transientRetries.remove(entry.taskId);
        _setEntry(
          entry.copyWith(
            assetId: assetId,
            state: MediaUploadConstants.stateProcessing,
            progress: 1,
            clearErrorMessage: true,
          ),
        );
        await _runFollowUp(entries[entry.taskId]!);
        return;
      }
      if (direct.statusCode != null) {
        effectiveStatus = direct.statusCode;
        isTerminal = _isTerminalStatus(effectiveStatus) || effectiveStatus == 400;
      }
      final detail = direct.error?.trim() ?? '';
      if (detail.isNotEmpty) {
        diagnosticMessage = '$message ($detail)';
      }
      effectiveStackTrace ??= direct.stackTrace;
    }

    final retryAttempt = _transientRetries[entry.taskId] ?? 0;
    final canAutoRetry = !isTerminal &&
        (entry.recordingId?.trim().isNotEmpty ?? false) &&
        entry.followUpType == MediaUploadConstants.followUpAttachToAtom &&
        entry.localPath.isNotEmpty &&
        await File(entry.localPath).exists() &&
        retryAttempt < maxTransientRecordingRetries;
    if (canAutoRetry) {
      final nextAttempt = retryAttempt + 1;
      _transientRetries[entry.taskId] = nextAttempt;
      _retryTimers.remove(entry.taskId)?.cancel();
      final delay = transientRetryBaseDelay * nextAttempt;
      debugPrint(
        '♻️ [MediaUploadService] transient recording upload error on ${entry.taskId} '
        '(status: ${effectiveStatus ?? '-'}), scheduling auto-retry #$nextAttempt',
      );
      _setEntry(
        entry.copyWith(
          state: MediaUploadConstants.stateQueued,
          statusCode: effectiveStatus,
          clearErrorMessage: true,
        ),
      );
      _retryTimers[entry.taskId] = Timer(delay, () {
        _retryTimers.remove(entry.taskId);
        final current = entries[entry.taskId];
        if (current == null || current.isDone) return;
        unawaited(_enqueueTask(current, _safeFileName(current.name)));
      });
      return;
    }

    debugPrint(
      '⚠️ [MediaUploadService] upload ${entry.taskId} failed: $diagnosticMessage '
      '(status: ${effectiveStatus ?? '-'}, terminal: $isTerminal)',
    );
    final failureMessage = staleSession
        ? AppLocales.media.uploadSessionRenewed.tr
        : _friendlyUploadFailure(message, statusCode: effectiveStatus);
    _setEntry(
      entry.copyWith(
        state: MediaUploadConstants.stateFailed,
        errorMessage: failureMessage,
        statusCode: effectiveStatus,
        terminalFailure: isTerminal,
      ),
    );
    _reportRecordingUploadFailure(
      entry,
      diagnosticMessage,
      statusCode: effectiveStatus,
      terminal: isTerminal,
    );
    _reportUploadFailureLog(
      entry,
      diagnosticMessage,
      statusCode: effectiveStatus,
      stackTrace: effectiveStackTrace,
    );
    if (isTerminal) {
      _triggerRecordingReprocessFallback(entry);
    }
  }

  void _reportUploadFailureLog(
    MediaUploadModel entry,
    String diagnosticMessage, {
    int? statusCode,
    StackTrace? stackTrace,
  }) {
    if (_looksOffline(diagnosticMessage) || !Get.isRegistered<LogService>()) {
      return;
    }
    final isRecording = entry.recordingId?.trim().isNotEmpty ?? false;
    unawaited(
      Get.find<LogService>().logError(
        'Upload failure: $diagnosticMessage',
        stackTrace: stackTrace,
        metadata: LogMetadata(
          component: 'MediaUploadService',
          action: isRecording ? 'recording_upload' : 'file_upload',
          endpoint: ServerRoutes.uploadAsset,
          statusCode: statusCode,
          errorType: entry.followUpType,
        ),
        severity: LogConstants.severityError,
      ),
    );
  }

  bool _isTerminalStatus(int? statusCode) =>
      statusCode == 403 ||
      statusCode == 404 ||
      statusCode == 413 ||
      statusCode == 422;

  Future<({String? assetId, int? statusCode, String? error, StackTrace? stackTrace})>
      _tryDirectMultipartUpload(
    MediaUploadModel entry,
  ) async {
    try {
      if (debugDirectUploadOverride != null) {
        final assetId = await debugDirectUploadOverride!(entry);
        if (assetId != null && assetId.isNotEmpty) {
          return (assetId: assetId, statusCode: 200, error: null, stackTrace: null);
        }
        return (assetId: null, statusCode: null, error: null, stackTrace: null);
      }

      if (_directUploadOverride == null && !Get.isRegistered<ApiService>()) {
        return (assetId: null, statusCode: null, error: null, stackTrace: null);
      }

      final safeName = _safeFileName(entry.name);
      final cleanTitle = AssetModel.cleanTitle(
        title: entry.displayName,
        name: entry.name,
        type: entry.type,
      );

      final uploader = _directUploadOverride ??
          DirectUploadService(api: Get.find<ApiService>());
      final s3Direct = await uploader.uploadFile(
        filePath: entry.localPath,
        filename: safeName,
        type: entry.type,
        title: cleanTitle.isNotEmpty ? cleanTitle : null,
        durationSecs: entry.durationSecs,
        onProgress: (fraction) {
          final current = entries[entry.taskId];
          if (current == null || current.isDone) return;
          final clamped = fraction.clamp(0.0, 0.99);
          _setEntry(
            current.copyWith(
              state: MediaUploadConstants.stateUploading,
              progress: clamped,
              clearErrorMessage: true,
            ),
            persistProgress: _shouldPersistProgress(entry.taskId, clamped),
          );
        },
      );
      if (s3Direct.success) {
        return (
          assetId: s3Direct.asset!.id,
          statusCode: s3Direct.statusCode ?? 200,
          error: null,
          stackTrace: null,
        );
      }
      if (s3Direct.canceled) {
        return (
          assetId: null,
          statusCode: s3Direct.statusCode,
          error: s3Direct.error,
          stackTrace: null,
        );
      }
      final file = File(entry.localPath);
      final fileBytes = await file.exists() ? await file.length() : 0;
      final canProxyFallback = s3Direct.unsupported ||
          (!_isTerminalStatus(s3Direct.statusCode) &&
              s3Direct.statusCode != 401 &&
              fileBytes > 0 &&
              fileBytes <= 80 * 1024 * 1024);
      if (!canProxyFallback) {
        return (
          assetId: null,
          statusCode: s3Direct.statusCode,
          error: s3Direct.error,
          stackTrace: s3Direct.stackTrace,
        );
      }

      if (!Get.isRegistered<ApiService>()) {
        return (
          assetId: null,
          statusCode: s3Direct.statusCode,
          error: s3Direct.error,
          stackTrace: s3Direct.stackTrace,
        );
      }

      final form = FormData({
        AssetKeys.file: MultipartFile(
          File(entry.localPath),
          filename: safeName,
        ),
        if ((entry.type ?? '').isNotEmpty) AssetKeys.type: entry.type!,
        if (entry.folder.isNotEmpty) AssetKeys.folder: entry.folder,
        if (cleanTitle.isNotEmpty) AssetKeys.title: cleanTitle,
        if (entry.durationSecs != null)
          AssetKeys.durationSecs: entry.durationSecs!.toString(),
      });

      final response = await Get.find<ApiService>().postMultipart<dynamic>(
        ServerRoutes.uploadAsset,
        form,
        showLoading: false,
      );

      if (!response.isOk) {
        final proxyError = (response.statusText?.trim().isNotEmpty ?? false)
            ? response.statusText!.trim()
            : 'HTTP ${response.statusCode ?? 'unknown'}';
        final combinedError = [s3Direct.error, proxyError]
            .whereType<String>()
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .join(' | ');
        return (
          assetId: null,
          statusCode: response.statusCode,
          error: combinedError.isEmpty ? proxyError : combinedError,
          stackTrace: s3Direct.stackTrace,
        );
      }

      var assetId = _extractAssetIdFromDecoded(response.body);
      if (assetId.isEmpty) {
        assetId = _extractAssetId(response.bodyString);
      }
      return (
        assetId: assetId.isEmpty ? null : assetId,
        statusCode: response.statusCode,
        error: null,
        stackTrace: null,
      );
    } catch (error, stackTrace) {
      debugPrint(
        '⚠️ [MediaUploadService] direct fallback failed for ${entry.taskId}: $error',
      );
      return (
        assetId: null,
        statusCode: null,
        error: error.toString(),
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _handleCanceled(MediaUploadModel entry) async {
    _triggerRecordingReprocessFallback(entry);
    await _cleanupFiles(entry);
    entries.remove(entry.taskId);
    entries.refresh();
    _lastPersistedProgress.remove(entry.taskId);
    _persistIndex();
  }

  void _reportRecordingUploadFailure(
    MediaUploadModel entry,
    String rawReason, {
    int? statusCode,
    bool? terminal,
  }) {
    final recordingId = entry.recordingId?.trim() ?? '';
    if (recordingId.isEmpty ||
        entry.followUpType != MediaUploadConstants.followUpAttachToAtom) {
      return;
    }
    if (!Get.isRegistered<RecordingService>()) return;

    unawaited(() async {
      try {
        int? fileSizeBytes;
        if (entry.localPath.isNotEmpty) {
          final file = File(entry.localPath);
          if (await file.exists()) {
            fileSizeBytes = await file.length();
          }
        }
        await Get.find<RecordingService>().reportUploadFailed(
          recordingId,
          reason: rawReason,
          statusCode: statusCode,
          fileSizeBytes: fileSizeBytes,
          durationSecs: entry.durationSecs,
          terminal: terminal,
        );
      } catch (error) {
        debugPrint(
          '⚠️ [MediaUploadService] reportUploadFailed skipped ($recordingId): $error',
        );
      }
    }());
  }

  Future<void> _recoverOrphanedRecordingCheckpoint() async {
    final checkpoint = _storage.getActiveRecordingCheckpoint();
    if (checkpoint == null || checkpoint.isEmpty) return;

    final audioPath = checkpoint['audio_path']?.toString().trim() ?? '';
    if (audioPath.isNotEmpty) {
      await SpeechService.repairWavHeaderIfNeeded(audioPath);
    }

    final pending = _storage.getPendingRecordings().toList();
    pending.add(checkpoint);
    _storage.savePendingRecordings(pending);
    _storage.clearActiveRecordingCheckpoint();
  }

  Future<void> _flushPendingOfflineRecordings() async {
    if (_isFlushingOfflineRecordings || !Get.isRegistered<RecordingService>()) {
      return;
    }
    final pending = _storage.getPendingRecordings();
    if (pending.isEmpty) return;

    _isFlushingOfflineRecordings = true;
    try {
      final recordingService = Get.find<RecordingService>();
      final remaining = <Map<String, dynamic>>[];

      for (final item in pending) {
        try {
          var recId = item['recording_id']?.toString().trim() ?? '';
          final title = item['title']?.toString().trim() ?? '';
          final rawLanguage = item['language']?.toString().trim();
          final language =
              (rawLanguage != null && rawLanguage.isNotEmpty) ? rawLanguage : null;
          final audioPath = item['audio_path']?.toString().trim() ?? '';
          final durationSecs = (item['duration_secs'] as num?)?.toInt() ?? 0;
          final transcript = item['transcript']?.toString() ?? '';
          final note = item['note']?.toString() ?? '';
          final rawContacts = item['contacts'];
          final contacts = rawContacts is List
              ? rawContacts
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList(growable: false)
              : null;

          final hasAudioFile = audioPath.isNotEmpty && await File(audioPath).exists();
          if (hasAudioFile) {
            await SpeechService.repairWavHeaderIfNeeded(audioPath);
          }

          if (recId.isEmpty) {
            final started = await recordingService.start(
              title.isEmpty ? AppLocales.recording.liveMeeting.tr : title,
              language: language,
              contacts: contacts,
            );
            if (!started.success || (started.data?.id ?? '').isEmpty) {
              remaining.add(item);
              continue;
            }
            recId = started.data!.id;
          }

          final finished = await recordingService.finish(
            recId,
            durationSecs: durationSecs,
            hasAudio: hasAudioFile,
            language: language,
            transcript: transcript,
            note: note,
            contacts: contacts,
          );
          final atomId = finished.data?.atomId ?? '';
          if (!finished.success || atomId.isEmpty) {
            remaining.add({...item, 'recording_id': recId});
            continue;
          }

          if (hasAudioFile) {
            await enqueueUpload(
              filePath: audioPath,
              filename: 'recording.wav',
              type: AssetKeys.typeGeneral,
              folder: 'recordings',
              durationSecs: durationSecs,
              displayName: AppLocales.media.voiceRecording.tr,
              followUpType: MediaUploadConstants.followUpAttachToAtom,
              atomId: atomId,
              recordingId: recId,
              deleteSourceAfter: true,
            );
          }
        } catch (error) {
          debugPrint('⚠️ [MediaUploadService] offline recording sync deferred: $error');
          remaining.add(item);
        }
      }

      _storage.savePendingRecordings(remaining);
    } finally {
      _isFlushingOfflineRecordings = false;
    }
  }

  void _triggerRecordingReprocessFallback(MediaUploadModel entry) {
    final recordingId = entry.recordingId?.trim() ?? '';
    if (recordingId.isEmpty ||
        entry.followUpType != MediaUploadConstants.followUpAttachToAtom) {
      return;
    }
    unawaited(() async {
      try {
        await Get.find<ApiService>().post(
          ServerRoutes.recordingReprocess(recordingId),
          const <String, dynamic>{},
          showLoading: false,
        );
      } catch (error) {
        debugPrint(
          '♻️ [MediaUploadService] recording reprocess fallback failed ($recordingId): $error',
        );
      }
    }());
  }

  // ============================================================
  // RECONCILE / INDEX
  // ============================================================

  Future<void> _reconcile() async {
    for (final entry in entries.values.toList()) {
      if (entry.isDone) continue;
      try {
        final record = await _transport.recordForId(entry.taskId);
        if (record == null) {
          if (entry.state == MediaUploadConstants.stateQueued ||
              entry.state == MediaUploadConstants.stateUploading) {
            _setEntry(
              entry.copyWith(
                state: MediaUploadConstants.stateFailed,
                errorMessage: AppLocales.media.uploadInterrupted.tr,
              ),
            );
          }
          continue;
        }

        switch (record.status) {
          case TaskStatus.complete:
            if (!entry.hasUploadedAsset &&
                entry.state != MediaUploadConstants.stateProcessing) {
              // Response body is replayed by trackTasks when available;
              // if not, the entry stays retryable.
            }
          case TaskStatus.failed:
          case TaskStatus.notFound:
            if (!entry.isFailed) {
              _failEntry(
                entry,
                record.exception?.description ?? 'Upload failed',
              );
            }
          default:
            break;
        }
      } catch (error) {
        debugPrint('⚠️ [MediaUploadService] reconcile skip: $error');
      }
    }
  }

  void _loadIndex() {
    final raw = _storage.getMediaUploadsIndex();
    if (raw == null || raw.isEmpty) return;

    final loaded = <String, MediaUploadModel>{};
    raw.forEach((key, value) {
      if (value is! Map) return;
      final entry = MediaUploadModel.fromJson(
        Map<String, dynamic>.from(value),
      );
      if (entry.taskId.isEmpty) return;
      loaded[entry.taskId] = entry;
    });
    entries.assignAll(loaded);
  }

  void _persistIndex() {
    final index = entries.map(
      (taskId, entry) => MapEntry(taskId, entry.toJson()),
    );
    _storage.saveMediaUploadsIndex(index);
  }

  void _setEntry(MediaUploadModel entry, {bool persistProgress = true}) {
    entries[entry.taskId] = entry;
    entries.refresh();
    if (persistProgress) {
      _persistIndex();
    }
  }

  bool _shouldPersistProgress(String taskId, double progress) {
    final last = _lastPersistedProgress[taskId] ?? -1;
    if ((progress - last).abs() < 0.1 && progress < 1) return false;
    _lastPersistedProgress[taskId] = progress;
    return true;
  }

  // ============================================================
  // FILES
  // ============================================================

  Future<void> _ensureDir() async {
    final support = await getApplicationSupportDirectory();
    _uploadsDir = Directory(
      '${support.path}/${MediaUploadConstants.uploadsDirName}',
    );
    if (!await _uploadsDir!.exists()) {
      await _uploadsDir!.create(recursive: true);
    }
  }

  Future<void> _cleanupFiles(MediaUploadModel entry) async {
    try {
      if (entry.localPath.isNotEmpty) {
        final file = File(entry.localPath);
        if (await file.exists()) {
          await file.delete();
        }
        final dir = file.parent;
        if (await dir.exists()) {
          await dir.delete(recursive: true);
        }
      }
      if (entry.deleteSourceAfter && (entry.sourcePath ?? '').isNotEmpty) {
        final source = File(entry.sourcePath!);
        if (await source.exists()) {
          await source.delete();
        }
      }
    } catch (error) {
      debugPrint('⚠️ [MediaUploadService] cleanup skipped: $error');
    }
  }

  String _buildTaskId() {
    final micros = DateTime.now().microsecondsSinceEpoch;
    final salt = Random().nextInt(0x7fffffff);
    return 'upload_${micros}_$salt';
  }

  /// Keeps the original extension (the downloader derives the mime type from
  /// it) and replaces anything exotic so the multipart filename stays safe.
  String _safeFileName(String filename) {
    var name = filename.trim();
    if (name.isEmpty) return 'file';

    final dot = name.lastIndexOf('.');
    var ext = '';
    if (dot > 0 && dot < name.length - 1 && name.length - dot <= 8) {
      ext = name.substring(dot);
      name = name.substring(0, dot);
    }

    final sanitized = name
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final base = sanitized.isEmpty ? 'file' : sanitized;
    final trimmed = base.length > 60 ? base.substring(0, 60) : base;
    return '$trimmed$ext';
  }

  /// Extracts the asset id from the upload endpoint's JSON response.
  String _extractAssetId(String? responseBody) {
    if (responseBody == null || responseBody.isEmpty) return '';
    try {
      return _extractAssetIdFromDecoded(jsonDecode(responseBody));
    } catch (_) {
      return '';
    }
  }

  String _extractAssetIdFromDecoded(dynamic decoded) {
    if (decoded is! Map) return '';
    final data = decoded['data'];
    if (data is Map) {
      final id = data['id'];
      if (id != null && id.toString().isNotEmpty) return id.toString();
      final asset = data['asset'];
      if (asset is Map && asset['id'] != null) {
        return asset['id'].toString();
      }
    }
    final directId = decoded['id'];
    if (directId != null && directId.toString().isNotEmpty) {
      return directId.toString();
    }
    return '';
  }
}
