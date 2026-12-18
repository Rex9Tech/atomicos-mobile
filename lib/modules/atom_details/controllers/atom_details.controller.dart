import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/routes/app.routes.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../../ai/ai.dart';
import '../../agenda/controllers/agenda.controller.dart';
import '../../auth/auth.dart';
import 'package:atomicos_mobile/modules/setting/setting.dart';
import '../../home/controllers/home.controller.dart';
import '../../home/data/models/models.dart';
import '../../home/services/home.service.dart';
import '../../molecule/controllers/molecule.controller.dart';

class AtomDetailsController extends GetxController {
  AtomDetailsController({this.initialAtomId});

  final String? initialAtomId;
  AtomDetailsController? _previousActive;

  final HomeService _home = Get.find<HomeService>();
  final CategoryService _categories = Get.find<CategoryService>();
  OfflineCacheService? get _cache =>
      Get.isRegistered<OfflineCacheService>()
          ? Get.find<OfflineCacheService>()
          : null;
  bool get _isOffline =>
      Get.isRegistered<NetworkService>() &&
      !Get.find<NetworkService>().isOnline.value;
  final AudioPlayer _player = AudioPlayer();

  final RxnString atomId = RxnString();

  /// The controller of the currently open details page - the socket router
  /// reloads it when ITS atom changes server-side (audio processing
  /// finishing, molecule assignments, date edits), so the page updates
  /// without leaving it.
  static AtomDetailsController? active;
  final Rxn<AtomModel> atom = Rxn<AtomModel>();
  final RxBool isLoading = false.obs;
  final RxBool hasError = false.obs;
  final RxInt activeTab = 0.obs; // 0 Summary · 1 Transcript · 2 Note · 3 Assets

  // ===== Recording playback (the atom's source audio) =====
  final RxBool isPlaying = false.obs;
  final Rx<Duration> position = Duration.zero.obs;
  final Rx<Duration> bufferedPosition = Duration.zero.obs;
  final Rx<Duration> duration = Duration.zero.obs;
  final RxBool isAudioBuffering = false.obs;
  final RxnDouble scrubbingMs = RxnDouble();
  final RxDouble playbackSpeed = 1.0.obs;
  final RxnString audioUrl = RxnString();

  // ===== Inline Ask composer =====
  final TextEditingController inlineAskController = TextEditingController();
  final RxString inlineAskDraft = ''.obs;
  final RxList<String> selectedInlineSlashCommands = <String>[].obs;
  final RxList<AiPresetModel> inlineSlashPresets = <AiPresetModel>[
    ...AiPresetModel.fallbackDefaults,
  ].obs;
  final RxBool inlineSlashDismissed = false.obs;
  late final SlashCommandInputHelper inlineSlashInput = SlashCommandInputHelper(
    textController: inlineAskController,
    draft: inlineAskDraft,
    selectedCommands: selectedInlineSlashCommands,
  );
  late final FocusNode inlineAskFocusNode = FocusNode(
    onKeyEvent: (_, event) => inlineSlashInput.handleKeyEvent(event),
  );
  final RxInt inlineListeningSeconds = 0.obs;
  final RxBool _inlineListeningFallback = false.obs;
  final RxDouble _inlineVoiceLevelFallback = 0.0.obs;
  final RxBool _inlineDictationActive = false.obs;
  String _inlineTextBeforeListen = '';
  Worker? _inlineLiveTextWorker;
  Worker? _inlineVoiceLevelWorker;
  late final VoiceDictationGuard _inlineDictationGuard = VoiceDictationGuard(
    elapsedSeconds: inlineListeningSeconds,
    onAutoStop: _handleInlineDictationAutoStop,
  );

  SpeechService? get _speech =>
      Get.isRegistered<SpeechService>() ? Get.find<SpeechService>() : null;
  PermissionService? get _permissions =>
      Get.isRegistered<PermissionService>() ? Get.find<PermissionService>() : null;
  bool get isInlineListening =>
      _inlineDictationActive.value &&
      (_speech?.isListening.value ?? _inlineListeningFallback.value);
  double get inlineVoiceLevel =>
      _speech?.voiceLevel.value ?? _inlineVoiceLevelFallback.value;

  static const List<double> _speedSteps = [1.0, 1.25, 1.5, 2.0];

  // ===== Supporting files =====
  final RxBool isUploadingAsset = false.obs;
  Worker? _uploadEntriesWorker;
  final Set<String> _completedUploadTaskIds = <String>{};

  // ===== Note (editable from the details screen) =====
  final RxBool isEditingNote = false.obs;
  final RxBool isSavingNote = false.obs;
  final FocusNode noteFocusNode = FocusNode();
  final RxnString togglingReminderId = RxnString();
  final RxSet<String> selectedProposedIds = <String>{}.obs;
  final RxBool isConfirmingReminders = false.obs;
  final Set<String> _seenProposedIds = <String>{};
  final RxBool isUpdatingShare = false.obs;
  final TextEditingController noteController = TextEditingController();

  // ===== Transcript search =====
  final TextEditingController transcriptSearchController =
      TextEditingController();
  final RxString transcriptQuery = ''.obs;

  void setTranscriptQuery(String value) => transcriptQuery.value = value;

  void clearTranscriptQuery() {
    transcriptSearchController.clear();
    transcriptQuery.value = '';
  }

  // ===== Meeting date (stored on the atom) =====
  final Rxn<DateTime> meetingStartedAt = Rxn<DateTime>();
  final RxBool isSavingDate = false.obs;

  // ===== Delete =====
  final RxBool isDeleting = false.obs;

  /// Supporting files - the raw source recording is excluded (it lives in the
  /// player card instead of the file list).
  List<AtomAssetModel> get attachments => _allAssets
      .where((asset) => !asset.isSourceRecording)
      .toList(growable: false);

  AtomAssetModel? get sourceAudio {
    for (final asset in _allAssets) {
      if (asset.isSourceRecording && asset.url.isNotEmpty) return asset;
    }
    return null;
  }

  List<AtomAssetModel> get _allAssets =>
      atom.value?.assets ?? const <AtomAssetModel>[];

  /// True while the server is still building summary/transcript for this atom.
  /// Details uses this for a processing card instead of empty Note/Assets.
  bool get isAiProcessing {
    final current = atom.value;
    if (current == null) return false;

    final status = current.status.toLowerCase();
    if (status == 'processing') return true;
    if (status == 'completed' || status == 'failed') return false;

    // Audio-backed atoms often arrive with an empty/pending status before
    // summary and transcript land - treat that as processing too.
    if (!_isAudioBacked(current)) return false;
    return current.summaryBlocks.isEmpty && current.transcriptSegments.isEmpty;
  }

  bool get isFailed => atom.value?.status.toLowerCase() == 'failed';

  final RxInt etaTick = 0.obs;
  Timer? _etaTimer;
  Timer? _diarizationPollTimer;
  int _diarizationPollAttempts = 0;
  static const int _maxDiarizationPollAttempts = 45;

  /// True while post-finish multi-speaker diarization is still completing.
  bool get isDiarizing => atom.value?.isDiarizing ?? false;

  /// Client-computed total processing estimate (minutes) scaled by audio
  /// length (~15s per meeting minute, clamped 1..30 min) so long meetings show
  /// calm, transparent expectations without webhook churn.
  int get estimatedTotalProcessingMinutes {
    final secs = atom.value?.durationSecs ?? 60;
    final mins = ((secs / 60.0) * 0.25).ceil();
    return mins.clamp(1, 30);
  }

  /// Elapsed whole minutes since the atom record was created.
  int get processingElapsedMinutes {
    final created = DateTime.tryParse(atom.value?.createdAt ?? '');
    if (created == null) return 0;
    final diff = DateTime.now().toUtc().difference(created.toUtc()).inMinutes;
    return diff < 0 ? 0 : diff;
  }

  /// Remaining minutes on the client-side calm ETA countdown.
  int get estimatedRemainingMinutes {
    final remaining = estimatedTotalProcessingMinutes - processingElapsedMinutes;
    return remaining.clamp(0, 30);
  }

  /// Normalized progress [0.12..0.92] for a calm visual bar while processing.
  double get processingProgress {
    final current = atom.value;
    if (current != null && current.transcriptSegments.isNotEmpty) return 0.78;
    final total = estimatedTotalProcessingMinutes;
    if (total <= 0) return 0.5;
    final ratio = processingElapsedMinutes / total;
    return (0.15 + ratio * 0.72).clamp(0.15, 0.92);
  }

  /// Stage index: 0 preparing, 1 transcribing/diarizing, 2 summarizing.
  int get processingStageIndex {
    final current = atom.value;
    if (current != null && current.transcriptSegments.isNotEmpty) return 2;
    final progress = processingProgress;
    if (progress < 0.30) return 0;
    if (progress < 0.70) return 1;
    return 2;
  }

  /// True when the recording finished with a transcript but the AI summary
  /// genuinely failed / never landed (never shown while AI is still processing).
  bool get isSummaryPending {
    final current = atom.value;
    if (current == null) return false;
    if (isAiProcessing) return false;
    if (!_isAudioBacked(current)) return false;
    return current.summaryBlocks.isEmpty &&
        current.transcriptSegments.isNotEmpty &&
        current.recordingId != null;
  }

  /// Guards the retry action against double-taps while in flight.
  final isRetryingSummary = false.obs;

  /// Re-runs the summary generation for this atom's recording (the job
  /// idempotency-skips when a summary already exists).
  Future<void> retrySummary() async {
    if (!requireOnline()) return;
    final current = atom.value;
    final recordingId = current?.recordingId;
    if (current == null || recordingId == null) return;
    if (isRetryingSummary.value) return;

    isRetryingSummary.value = true;
    try {
      final result = await Get.find<RecordingService>().reprocess(recordingId);
      if (result.success) {
        AppSnackbar.success(result.message);
        await loadAtom();
      } else {
        AppSnackbar.error(result.error ?? result.message);
      }
    } finally {
      isRetryingSummary.value = false;
    }
  }

  bool _isAudioBacked(AtomModel current) {
    final source = current.source.toLowerCase();
    if (source == 'recording' || source == 'meeting') {
      return true;
    }
    return sourceAudio != null || (audioUrl.value?.isNotEmpty ?? false);
  }

  @override
  void onInit() {
    super.onInit();
    _previousActive = active;
    active = this;

    final args = Get.arguments;
    final argAtomId = args is Map
        ? args['atom_id']?.toString()
        : (args is String ? args : null);
    final id = initialAtomId?.trim().isNotEmpty == true
        ? initialAtomId!.trim()
        : argAtomId?.trim().isNotEmpty == true
        ? argAtomId!.trim()
        : Get.parameters['atom_id']?.trim();
    if (id != null && id.isNotEmpty) {
      atomId.value = id;
      loadAtom();
    } else {
      hasError.value = true;
    }

    // The category chip / picker need the current user's list - silent
    // refresh keeps whatever is already loaded on failure.
    unawaited(_categories.refresh());
    unawaited(_loadInlineSlashPresets());

    _player.playingStream.listen((value) => isPlaying.value = value);
    _player.positionStream.listen((value) => position.value = value);
    _player.bufferedPositionStream.listen(
      (value) => bufferedPosition.value = value,
    );
    _player.processingStateStream.listen((state) {
      isAudioBuffering.value =
          state == ProcessingState.loading ||
          state == ProcessingState.buffering;
    });
    _player.durationStream.listen(
      (value) => duration.value = value ?? Duration.zero,
    );

    _etaTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (isAiProcessing) etaTick.value++;
    });

    ever<AtomModel?>(atom, _syncProposedSelection);
    _syncProposedSelection(atom.value);

    if (Get.isRegistered<MediaUploadService>()) {
      final uploads = Get.find<MediaUploadService>();
      _completedUploadTaskIds.addAll(
        uploads.entries.values
            .where((e) => e.atomId == atomId.value && e.isDone)
            .map((e) => e.taskId),
      );
      _uploadEntriesWorker = ever<Map<String, MediaUploadModel>>(
        uploads.entries,
        _onUploadEntriesChanged,
      );
    }
  }

  void _onUploadEntriesChanged(Map<String, MediaUploadModel> next) {
    final currentId = atomId.value;
    if (currentId == null || currentId.isEmpty) return;

    var completedNew = false;
    for (final entry in next.values) {
      if (entry.atomId != currentId) continue;
      if (entry.followUpType != MediaUploadConstants.followUpAttachToAtom) {
        continue;
      }
      if (entry.folder == 'recordings') continue;
      if (entry.isDone && _completedUploadTaskIds.add(entry.taskId)) {
        completedNew = true;
      }
    }
    if (completedNew) {
      unawaited(loadAtom());
    }
  }

  void _syncProposedSelection(AtomModel? next) {
    final proposedIds =
        next?.proposedReminders
            .map((item) => item[ApiKeys.id]?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toSet() ??
        <String>{};

    if (proposedIds.isEmpty) {
      selectedProposedIds.clear();
      _seenProposedIds.clear();
      return;
    }

    selectedProposedIds.removeWhere((id) => !proposedIds.contains(id));
    for (final id in proposedIds) {
      if (_seenProposedIds.add(id)) {
        selectedProposedIds.add(id);
      }
    }
  }

  @override
  void onClose() {
    _etaTimer?.cancel();
    _uploadEntriesWorker?.dispose();
    _stopDiarizationPolling();
    _inlineDictationGuard.dispose();
    _inlineLiveTextWorker?.dispose();
    _inlineVoiceLevelWorker?.dispose();
    if (_inlineDictationActive.value) {
      _inlineDictationActive.value = false;
      final speech = _speech;
      if (speech != null) {
        unawaited(speech.stopListening(finalPhraseGrace: Duration.zero));
      }
    }
    if (active == this) {
      active = (_previousActive != null && !_previousActive!.isClosed)
          ? _previousActive
          : null;
    }
    _player.dispose();
    noteController.dispose();
    noteFocusNode.dispose();
    transcriptSearchController.dispose();
    inlineAskFocusNode.dispose();
    inlineAskController.dispose();
    super.onClose();
  }

  /// Loads (or reloads) the atom. Hydrates cached atom immediately for instant
  /// and offline viewing, then updates silently from the server when online.
  Future<void> loadAtom() async {
    final id = atomId.value;
    if (id == null) return;

    if (atom.value == null) {
      final cached = _cache?.getCachedAtom(id);
      if (cached != null) {
        atom.value = cached;
        _syncAudioSource();
        resolveMeetingDate();
      }
    }

    final soft = atom.value != null;
    final wasProcessing = soft && isAiProcessing;

    if (!soft) {
      isLoading.value = true;
    }
    hasError.value = false;

    if (_isOffline) {
      if (!soft) {
        hasError.value = true;
      }
      isLoading.value = false;
      return;
    }

    try {
      final result = await _home.getAtom(id);
      if (result.success && result.data != null) {
        final next = result.data!;
        atom.value = next;
        _cache?.upsertAtom(next);
        _syncAudioSource();
        resolveMeetingDate();
        unawaited(_handleNextMeeting(next));
        _syncDiarizationPolling();
        if (wasProcessing) {
          _selectContentTabWhenReady(next);
        }
      } else if (!soft) {
        hasError.value = true;
      }
    } catch (error) {
      debugPrint('📝 [AtomDetailsController] loadAtom error: $error');
      if (!soft) {
        hasError.value = true;
      }
    } finally {
      if (!soft) {
        isLoading.value = false;
      }
    }
  }

  void _syncDiarizationPolling() {
    if (!isDiarizing || isAiProcessing) {
      _stopDiarizationPolling();
      return;
    }
    if (_diarizationPollTimer != null) return;
    _diarizationPollAttempts = 0;
    _diarizationPollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (isClosed || !isDiarizing) {
        _stopDiarizationPolling();
        return;
      }
      _diarizationPollAttempts++;
      if (_diarizationPollAttempts > _maxDiarizationPollAttempts) {
        _stopDiarizationPolling();
        return;
      }
      unawaited(loadAtom());
    });
  }

  void _stopDiarizationPolling() {
    _diarizationPollTimer?.cancel();
    _diarizationPollTimer = null;
    _diarizationPollAttempts = 0;
  }

  /// After AI finishes, land on Summary (or Transcript) instead of empty Note.
  void _selectContentTabWhenReady(AtomModel next) {
    if (next.summaryBlocks.isNotEmpty) {
      activeTab.value = 0;
    } else if (next.transcriptSegments.isNotEmpty) {
      activeTab.value = 1;
    }
  }

  void selectTab(int index) => activeTab.value = index;

  /// PUT /v1/atoms/:id - rename this atom from the details menu.
  Future<bool> renameAtom(String title) async {
    if (!requireOnline()) return false;
    final id = atomId.value;
    final clean = title.trim();
    if (id == null || id.isEmpty || clean.isEmpty) return false;
    try {
      final result = await _home.renameAtom(atomId: id, title: clean);
      if (result.success && result.data != null) {
        atom.value = result.data;
        _syncAudioSource();
        if (result.data!.id.isNotEmpty) {
          MoleculeController.active?.updateAtomLocal(result.data!);
          if (Get.isRegistered<HomeController>()) {
            Get.find<HomeController>().updateAtomLocal(result.data!);
          }
        }
        AppSnackbar.success(AppLocales.atom.renamed.tr);
        return true;
      }
      AppSnackbar.error(result.error ?? AppLocales.atom.renameFailed.tr);
    } catch (error) {
      debugPrint('📝 [AtomDetailsController] rename error: $error');
      AppSnackbar.error(AppLocales.atom.renameFailed.tr);
    }
    return false;
  }

  /// PUT /v1/atoms/:id - sets (or clears, with null) this atom's category
  /// from the details menu / category chip.
  Future<bool> updateCategory(String? categoryId) async {
    if (!requireOnline()) return false;
    final id = atomId.value;
    if (id == null || id.isEmpty) return false;
    final previousCategoryId = atom.value?.categoryId;
    try {
      final result = await _home.setCategory(
        atomId: id,
        categoryId: categoryId,
      );
      if (result.success && result.data != null) {
        atom.value = result.data;
        if (result.data!.id.isNotEmpty) {
          MoleculeController.active?.updateAtomLocal(result.data!);
          if (Get.isRegistered<HomeController>()) {
            Get.find<HomeController>().updateAtomLocal(
              result.data!,
              previousCategoryId: previousCategoryId,
            );
          }
        }
        if (previousCategoryId != categoryId) {
          _categories.adjustAtomCount(previousCategoryId, -1);
          _categories.adjustAtomCount(categoryId, 1);
        }
        AppSnackbar.success(AppLocales.category.updated.tr);
        return true;
      }
      AppSnackbar.error(
        result.error ?? AppLocales.atom.moleculeUpdateFailed.tr,
      );
    } catch (error) {
      debugPrint('🏷️ [AtomDetailsController] category error: $error');
      AppSnackbar.error(AppLocales.atom.moleculeUpdateFailed.tr);
    }
    return false;
  }

  // ===== Note (editable on the details screen) =====

  void startEditingNote() {
    noteController.text = atom.value?.note ?? '';
    isEditingNote.value = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!isClosed && isEditingNote.value) {
        noteFocusNode.requestFocus();
      }
    });
  }

  void cancelEditingNote() {
    noteFocusNode.unfocus();
    isEditingNote.value = false;
  }

  /// PUT /v1/atoms/:id - persists the note typed on the details screen
  /// (an empty input clears it server-side).
  Future<bool> saveNote() async {
    final id = atomId.value;
    if (id == null || id.isEmpty || isSavingNote.value) return false;
    isSavingNote.value = true;
    try {
      final result = await _home.saveNote(
        atomId: id,
        note: noteController.text.trim(),
      );
      if (result.success && result.data != null) {
        atom.value = result.data;
        noteFocusNode.unfocus();
        isEditingNote.value = false;
        AppSnackbar.success(AppLocales.atom.noteSaved.tr);
        return true;
      }
      AppSnackbar.error(result.error ?? AppLocales.atom.noteSaveFailed.tr);
    } catch (error) {
      debugPrint('📝 [AtomDetailsController] note save error: $error');
      AppSnackbar.error(AppLocales.atom.noteSaveFailed.tr);
    } finally {
      isSavingNote.value = false;
    }
    return false;
  }

  /// Meeting date shown on the details header: the atom's own meeting date
  /// (persisted server-side) when set, else its creation date. Device
  /// calendars are never involved.
  void resolveMeetingDate() {
    final iso = atom.value?.meetingStartedAt;
    final parsed =
        (iso == null || iso.isEmpty) ? null : DateTime.tryParse(iso)?.toLocal();
    meetingStartedAt.value = parsed ?? _fallbackMeetingDate();
  }

  DateTime? _fallbackMeetingDate() {
    final iso = atom.value?.createdAt;
    if (iso == null || iso.isEmpty) return null;
    return DateTime.tryParse(iso)?.toLocal();
  }

  /// Reconciles all confirmed reminders on [next] with the device calendar:
  /// creates/updates events for active reminders, deletes any
  /// dismissed/completed ones, and offers to connect if disconnected.
  Future<bool> _handleNextMeeting(
    AtomModel next, {
    bool promptIfDisconnected = false,
  }) async {
    if (!Get.isRegistered<DeviceCalendarService>()) return false;
    final device = Get.find<DeviceCalendarService>();
    if (!device.isSupported) return false;

    final now = DateTime.now();
    DateTime? earliestStart;
    var hasSyncedLink = device.nextMeetingLinkFor(next.id) != null;
    for (final reminder in next.confirmedReminders) {
      if (reminder[AtomKeys.completed] == true) continue;
      final rid = reminder[ApiKeys.id]?.toString() ?? '';
      if (rid.isNotEmpty && device.reminderLinkFor(next.id, rid) != null) {
        hasSyncedLink = true;
      }
      final dueRaw = reminder[AtomKeys.dueAt]?.toString().trim() ?? '';
      final remindRaw = reminder[AtomKeys.remindAt]?.toString().trim() ?? '';
      final dueIso = dueRaw.isNotEmpty ? dueRaw : remindRaw;
      final parsed = DateTime.tryParse(dueIso)?.toLocal();
      if (parsed == null ||
          parsed.isBefore(now.subtract(const Duration(minutes: 15)))) {
        continue;
      }
      if (earliestStart == null || parsed.isBefore(earliestStart)) {
        earliestStart = parsed;
      }
    }

    if (await device.isConnected()) {
      final firstStart = earliestStart;
      final hadNoLinks = !hasSyncedLink && firstStart != null;
      final result = await device.syncRemindersForAtom(
        atomId: next.id,
        atomTitle: next.title,
        reminders: next.reminders,
        description: AppLocales.calendar.nextMeetingEventDescription.tr,
      );
      var showedToast = false;
      if (hadNoLinks && result == CalendarSyncResult.synced) {
        AppSnackbar.success(
          AppLocales.calendar.nextMeetingAdded.trParams({
            'date': _formatNextMeeting(firstStart),
          }),
        );
        showedToast = true;
      }
      await refreshCalendarConsumers();
      _refreshExternalSchedules(updatedAtom: next);
      return showedToast;
    }

    if (earliestStart != null && (!hasSyncedLink || promptIfDisconnected)) {
      return _promptNextMeetingConnect(
        next,
        earliestStart,
        device,
        forcePrompt: promptIfDisconnected,
      );
    }
    return false;
  }

  void _refreshExternalSchedules({
    AtomModel? updatedAtom,
    String? deletedAtomId,
  }) {
    if (Get.isRegistered<HomeController>()) {
      final homeCtrl = Get.find<HomeController>();
      if (deletedAtomId != null && deletedAtomId.isNotEmpty) {
        homeCtrl.removeAtomLocal(deletedAtomId);
      }
      unawaited(homeCtrl.refreshUpcomingMeetings());
    }
    final agenda = AgendaController.active ??
        (Get.isRegistered<AgendaController>()
            ? Get.find<AgendaController>()
            : null);
    if (agenda != null) {
      if (updatedAtom != null) {
        agenda.syncAtomLocal(updatedAtom);
      } else if (deletedAtomId != null && deletedAtomId.isNotEmpty) {
        agenda.removeAtomLocal(deletedAtomId);
      }
      unawaited(agenda.refreshUpcomingMeetings());
    }
  }

  Future<bool> _promptNextMeetingConnect(
    AtomModel next,
    DateTime start,
    DeviceCalendarService device, {
    bool forcePrompt = false,
  }) async {
    final context = Get.context;
    if (context == null) return false;

    final storage = Get.find<StorageService>();
    final prompts = storage.getNextMeetingPrompts();
    if (!forcePrompt && prompts[next.id] == true) return false; // asked once per atom
    prompts[next.id] = true;
    storage.setNextMeetingPrompts(prompts);

    final shouldConnect = await AppDialog.confirm(
      context: context,
      title: AppLocales.calendar.connectTitle.tr,
      message: AppLocales.calendar.nextMeetingConnectMessage.trParams({
        'date': _formatNextMeeting(start),
      }),
      confirmLabel: AppLocales.calendar.connectAction.tr,
      cancelLabel: AppLocales.calendar.notNow.tr,
    );
    if (!shouldConnect) return false;

    final connected = await connectDeviceCalendarFlow(
      showSuccessSnackbar: false,
    );
    if (connected) {
      final syncResult = await device.syncRemindersForAtom(
        atomId: next.id,
        atomTitle: next.title,
        reminders: next.reminders,
        description: AppLocales.calendar.nextMeetingEventDescription.tr,
      );
      var showedToast = false;
      if (syncResult == CalendarSyncResult.synced) {
        AppSnackbar.success(
          AppLocales.calendar.nextMeetingAdded.trParams({
            'date': _formatNextMeeting(start),
          }),
        );
        showedToast = true;
      }
      await refreshCalendarConsumers();
      _refreshExternalSchedules(updatedAtom: next);
      return showedToast;
    }
    return false;
  }

  static String _formatNextMeeting(DateTime time) =>
      '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')} '
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  /// Persists the picked date on the ATOM (server) - this is the update the
  /// whole app sees; nothing is written to any device calendar.
  ///
  /// Meeting timestamps are fixed once recorded and cannot be edited.
  Future<bool> saveMeetingDate(DateTime value) {
    if (atom.value?.isMeeting == true) return Future.value(false);
    final iso = AppDateTime.toUtcIso(value);
    if (iso == null) return Future.value(false);
    return _writeMeetingDate(iso);
  }

  /// Clears the atom's meeting date (the chip falls back to the atom's own
  /// creation date).
  Future<bool> clearMeetingDate() {
    if (atom.value?.isMeeting == true) return Future.value(false);
    return _writeMeetingDate(null);
  }

  Future<bool> _writeMeetingDate(String? iso) async {
    final current = atom.value;
    final atomId = current?.id ?? '';
    if (atomId.isEmpty || current?.isMeeting == true) return false;

    isSavingDate.value = true;
    try {
      final result = await _home.setMeetingDate(
        atomId: atomId,
        meetingStartedAt: iso,
      );
      if (result.success && result.data != null) {
        atom.value = result.data;
        resolveMeetingDate();
        AppSnackbar.success(
          iso == null
              ? AppLocales.calendar.dateCleared.tr
              : AppLocales.calendar.dateSaved.tr,
        );
        return true;
      }
      AppSnackbar.error(result.error ?? AppLocales.calendar.syncFailed.tr);
    } catch (error) {
      debugPrint('📅 [AtomDetailsController] meeting date error: $error');
      AppSnackbar.error(AppLocales.calendar.syncFailed.tr);
    } finally {
      isSavingDate.value = false;
    }
    return false;
  }

  final RxList<String> aiSpeakerSuggestions = <String>[].obs;
  final RxBool isLoadingSpeakerSuggestions = false.obs;
  String? _loadedSpeakerSuggestionsAtomId;

  /// Fetches AI-extracted speaker names/roles from the atom's transcript once
  /// per atom (cached server-side).
  Future<void> loadSpeakerSuggestions() async {
    final id = atom.value?.id ?? '';
    if (id.isEmpty ||
        isLoadingSpeakerSuggestions.value ||
        _loadedSpeakerSuggestionsAtomId == id) {
      return;
    }

    isLoadingSpeakerSuggestions.value = true;
    try {
      final names = await _home.getSpeakerSuggestions(id);
      if (atom.value?.id == id) {
        aiSpeakerSuggestions.assignAll(names);
        _loadedSpeakerSuggestionsAtomId = id;
      }
    } finally {
      isLoadingSpeakerSuggestions.value = false;
    }
  }

  /// Signed-in owner's display name for quick "That's me" speaker labeling.
  String? get currentOwnerDisplayName {
    if (!Get.isRegistered<AuthController>()) return null;
    final name = Get.find<AuthController>().currentUser.value?.name?.trim();
    return (name != null && name.isNotEmpty) ? name : null;
  }

  /// Smart speaker-name suggestions: AI-extracted names/roles from the
  /// transcript, signed-in user's name + "Me", and existing custom speakers
  /// already present in this transcript.
  List<String> suggestedSpeakerNames(String currentSpeaker) {
    final suggestions = <String>[];
    final seen = <String>{currentSpeaker.trim().toLowerCase()};

    void addCandidate(String? raw) {
      final cleaned = raw?.trim() ?? '';
      if (cleaned.length < 2 || cleaned.length > 32) return;
      if (AtomModel.isPlaceholderSpeaker(cleaned)) return;
      final key = cleaned.toLowerCase();
      if (seen.add(key)) {
        suggestions.add(cleaned);
      }
    }

    // 0. Synced contacts attached from calendar / workspace contacts
    final current = atom.value;
    if (current != null) {
      for (final contact in current.contacts) {
        addCandidate(contact.displayName);
      }
    }

    // 1. AI-extracted names/roles directly from the transcript
    for (final name in aiSpeakerSuggestions) {
      addCandidate(name);
    }

    // 2. Already-renamed custom speakers in this transcript (helps merge turns)
    if (current != null) {
      for (final seg in current.transcriptSegments) {
        if (seg is Map) {
          addCandidate(seg['speaker']?.toString());
        }
      }
    }

    // 3. Current user's name + "Me"
    if (Get.isRegistered<AuthController>()) {
      final userName = Get.find<AuthController>().currentUser.value?.name;
      if (userName != null && userName.trim().isNotEmpty) {
        addCandidate(userName);
        final firstWord = userName.trim().split(RegExp(r'\s+')).first;
        if (firstWord.length >= 2) addCandidate(firstWord);
      }
    }
    addCandidate(AppLocales.atom.meLabel.tr);

    return suggestions.take(8).toList();
  }

  /// Assigns a speaker across matching turns (or a single segment), persists
  /// Contact/Owner identity on the server, and enrolls their voice sample.
  Future<bool> renameSpeaker({
    required String oldSpeaker,
    required String newSpeaker,
    int? segmentIndex,
    bool applyToAll = true,
    bool isOwner = false,
    String? email,
    String? contactId,
  }) async {
    if (!requireOnline()) return false;
    final current = atom.value;
    if (current == null) return false;
    final routeId = atomId.value ?? '';
    final id = routeId.isNotEmpty ? routeId : current.id;
    final trimmed = newSpeaker.trim();
    if (id.isEmpty || trimmed.isEmpty) return false;

    try {
      final result = await _home.assignSpeaker(
        atomId: id,
        oldSpeaker: oldSpeaker,
        newSpeaker: trimmed,
        isOwner: isOwner,
        email: email,
        contactId: contactId,
        segmentIndex: segmentIndex,
        applyToAll: applyToAll,
      );
      if (result.success && result.data != null) {
        final updated = result.data!;
        atom.value = updated;
        _cache?.upsertAtom(updated);
        _refreshExternalSchedules(updatedAtom: updated);
        AppSnackbar.success(AppLocales.atom.speakerRenamed.tr);
        return true;
      }
      AppSnackbar.error(result.error ?? result.message);
    } catch (error) {
      debugPrint('🎙️ [AtomDetailsController] renameSpeaker error: $error');
      AppSnackbar.error(ApiService.sanitizeTransportMessage(error.toString()));
    }
    return false;
  }

  /// Soft-deletes this atom on the server; returns false when the delete
  /// did not go through.
  Future<bool> deleteAtom() async {
    if (!requireOnline()) return false;
    final id = atom.value?.id ?? '';
    if (id.isEmpty || isDeleting.value) return false;
    isDeleting.value = true;
    try {
      final result = await _home.deleteAtom(id);
      if (!result.success) {
        AppSnackbar.error(AppLocales.atom.deleteFailed.tr);
        return false;
      }
      if (Get.isRegistered<DeviceCalendarService>()) {
        await Get.find<DeviceCalendarService>().removeAllReminderEventsForAtom(
          id,
        );
      }
      _refreshExternalSchedules(deletedAtomId: id);
      return true;
    } catch (error) {
      debugPrint('🗑️ [AtomDetailsController] deleteAtom error: $error');
      AppSnackbar.error(AppLocales.atom.deleteFailed.tr);
      return false;
    } finally {
      isDeleting.value = false;
    }
  }

  /// Keeps the player's source url + duration in sync with the loaded atom.
  void _syncAudioSource() {
    final asset = sourceAudio;
    final url = asset?.url ?? '';
    if (audioUrl.value != url) {
      audioUrl.value = url.isEmpty ? null : url;
    }
    final secs = atom.value?.durationSecs ?? 0;
    if (!isPlaying.value && _player.position == Duration.zero && secs > 0) {
      duration.value = Duration(seconds: secs);
    }
  }

  // ===== Playback =====

  Future<void> togglePlayback() async {
    final url = audioUrl.value;
    if (url == null || url.isEmpty) return;
    try {
      if (_player.playing) {
        await _player.pause();
        return;
      }
      if (_player.audioSource == null) {
        await _player.setAudioSource(_atomAudioSource(url));
      }
      unawaited(_player.play());
    } catch (error) {
      debugPrint('▶️ [AtomDetailsController] playback error: $error');
      AppSnackbar.error(AppLocales.atom.playFailed.tr);
    }
  }

  /// just_audio_background (initialized in main) requires every audio source to
  /// carry a MediaItem tag - an untagged source (plain `setUrl`) fails with
  /// "type 'Null' is not a subtype of type 'MediaItem'" and the recording never
  /// plays. That was the atom-details play bug.
  AudioSource _atomAudioSource(String url) {
    final title = (atom.value?.title ?? '').trim();
    return AudioSource.uri(
      Uri.parse(url),
      tag: MediaItem(
        id: atomId.value ?? url,
        title: title.isEmpty ? 'Recording' : title,
        album: 'AtomicOS',
      ),
    );
  }

  Future<void> skip(int seconds) async {
    if (audioUrl.value == null) return;
    final total = duration.value;
    var target = _player.position + Duration(seconds: seconds);
    if (target < Duration.zero) target = Duration.zero;
    if (total > Duration.zero && target > total) target = total;
    await _player.seek(target);
  }

  void beginScrub(double ms) {
    scrubbingMs.value = ms;
  }

  void updateScrub(double ms) {
    scrubbingMs.value = ms;
  }

  Future<void> endScrub(double ms) async {
    await seekTo(Duration(milliseconds: ms.round()));
    scrubbingMs.value = null;
  }

  /// Seeks directly to [target] when the user releases the audio scrubber.
  Future<void> seekTo(Duration target) async {
    final url = audioUrl.value;
    if (url == null || url.isEmpty) return;
    try {
      if (_player.audioSource == null) {
        await _player.setAudioSource(_atomAudioSource(url));
      }
      final total = duration.value;
      var clamped = target;
      if (clamped < Duration.zero) clamped = Duration.zero;
      if (total > Duration.zero && clamped > total) clamped = total;
      await _player.seek(clamped);
    } catch (error) {
      debugPrint('⏩ [AtomDetailsController] seek error: $error');
    }
  }

  void updateInlineAskDraft(String value) {
    inlineSlashDismissed.value = false;
    inlineSlashInput.handleTextChanged(value);
  }

  bool get showInlineSlashPalette =>
      !inlineSlashDismissed.value &&
      SlashCommandInputHelper.shouldShowPalette(inlineAskDraft.value);

  List<AiPresetModel> get filteredInlineSlashPresets =>
      SlashCommandInputHelper.filterByDraft<AiPresetModel>(
        draftText: inlineAskDraft.value,
        presets: inlineSlashPresets,
        commandOf: (p) => p.command,
        nameOf: (p) => p.name,
        descriptionOf: (p) => p.description,
      );

  void selectInlineSlashPreset(AppSlashPresetItem preset) {
    inlineSlashDismissed.value = true;
    inlineSlashInput.toggleCommand(
      preset.command,
      stripLeadingSlashQuery: true,
    );
  }

  void closeInlineSlashPalette() {
    inlineSlashDismissed.value = true;
  }

  Future<void> _loadInlineSlashPresets() async {
    if (_isOffline || !Get.isRegistered<AiService>()) return;
    try {
      final presets = await Get.find<AiService>().getPresets();
      if (presets.isNotEmpty) {
        inlineSlashPresets.assignAll(presets);
      }
    } catch (_) {}
  }

  void removeInlineSlashCommand(String command) {
    inlineSlashInput.removeCommand(command);
  }

  void appendInlineAskSuggestion(String suggestion) {
    final clean = suggestion.trim();
    if (clean.isEmpty) return;

    if (clean.startsWith('/')) {
      inlineSlashInput.toggleCommand(clean);
      return;
    }

    final current = inlineSlashInput.cleanText.trim();
    String next;
    if (current.isEmpty) {
      next = clean;
    } else if (current.toLowerCase().contains(clean.toLowerCase())) {
      return;
    } else {
      next = '$current\n$clean';
    }

    inlineSlashInput.setText(next);
  }

  void submitInlineAsk() {
    if (!requireOnline()) return;
    if (_inlineDictationActive.value) {
      unawaited(stopInlineListening());
    }
    final current = atom.value;
    final prompt = inlineSlashInput.buildOutgoingPrompt();
    if (current == null || prompt.isEmpty) return;

    inlineSlashInput.clearAll();

    AppRoutes.toAi(
      mode: 'ask',
      atomId: current.id,
      atomTitle: current.title,
      moleculeId: current.categoryId,
      topicKey: 'atom:${current.id}',
      roomTitle: current.title,
      initialPrompt: prompt,
      autoSend: true,
    );
  }

  Future<void> toggleInlineListening() async {
    if (_inlineDictationActive.value && (_speech?.isListenSessionActive ?? false)) {
      await stopInlineListening();
    } else {
      await _startInlineListening();
    }
  }

  Future<void> _startInlineListening() async {
    final speech = _speech;
    if (speech == null) return;
    if (!requireOnline()) return;

    _inlineTextBeforeListen = inlineSlashInput.cleanText;
    _inlineLiveTextWorker?.dispose();
    _inlineLiveTextWorker = ever<String>(speech.liveText, (text) {
      _inlineDictationGuard.noteSpeechActivity();
      inlineSlashInput.setText(text);
    });

    final result = await speech.startListening(seed: inlineSlashInput.cleanText);
    if (result == ESpeechListenResult.started) {
      _inlineDictationActive.value = true;
      _inlineDictationGuard.start();
      _inlineVoiceLevelWorker?.dispose();
      _inlineVoiceLevelWorker = ever<double>(speech.voiceLevel, (level) {
        if (level > 0.12) _inlineDictationGuard.noteSpeechActivity();
      });
      return;
    }

    _inlineDictationGuard.stop();
    _inlineLiveTextWorker?.dispose();
    _inlineLiveTextWorker = null;
    _inlineVoiceLevelWorker?.dispose();
    _inlineVoiceLevelWorker = null;

    switch (result) {
      case ESpeechListenResult.disconnected:
      case ESpeechListenResult.capturedOffline:
        AppSnackbar.error(AppLocales.ai.aiTranscriptionFailed.tr);
      case ESpeechListenResult.permissionDenied:
        await _permissions?.promptMicrophoneSettings();
      case ESpeechListenResult.failed:
        AppSnackbar.error(AppLocales.ai.aiStartRecordingFailed.tr);
      case ESpeechListenResult.alreadyListening:
      case ESpeechListenResult.started:
      case ESpeechListenResult.cancelled:
        break;
    }
  }

  Future<void> stopInlineListening() async {
    _inlineDictationActive.value = false;
    _inlineDictationGuard.stop();
    final stopFuture = _speech?.stopListening(finalPhraseGrace: Duration.zero);
    _inlineLiveTextWorker?.dispose();
    _inlineLiveTextWorker = null;
    _inlineVoiceLevelWorker?.dispose();
    _inlineVoiceLevelWorker = null;
    if (stopFuture != null) {
      await stopFuture;
    }
  }

  Future<void> cancelInlineListening() async {
    _inlineDictationActive.value = false;
    _inlineDictationGuard.stop();
    _inlineLiveTextWorker?.dispose();
    _inlineLiveTextWorker = null;
    _inlineVoiceLevelWorker?.dispose();
    _inlineVoiceLevelWorker = null;
    inlineSlashInput.setText(_inlineTextBeforeListen);
    await _speech?.cancelListening();
  }

  void _handleInlineDictationAutoStop(String reason) {
    unawaited(stopInlineListening());
    if (reason == 'max_duration') {
      AppSnackbar.info(AppLocales.ai.voiceMaxDurationReached.tr);
    }
  }

  /// Cycles playback speed through 1x → 1.25x → 1.5x → 2x → 1x.
  Future<void> cyclePlaybackSpeed() async {
    final idx = _speedSteps.indexOf(playbackSpeed.value);
    final next = _speedSteps[(idx + 1) % _speedSteps.length];
    playbackSpeed.value = next;
    try {
      await _player.setSpeed(next);
    } catch (error) {
      debugPrint('⏩ [AtomDetailsController] speed error: $error');
    }
  }

  // ===== Supporting files =====

  /// Picks a document/file via the system file browser, uploads it, and
  /// attaches it to this atom (`POST /v1/assets/uploads` -> `POST /v1/atoms/:id/assets`).
  Future<void> addAttachment() => addAttachmentFromFiles();

  Future<void> addAttachmentFromFiles() async {
    if (isUploadingAsset.value) return;
    final id = atomId.value;
    if (id == null || id.isEmpty) return;

    final picked = await FilePickerPlatform.instance.pickFile(
      type: FileType.custom,
      allowedExtensions: MediaUploadHelper.attachmentAllowedExtensions,
    );
    if (picked == null) return;
    final path = picked.path;
    if (path == null || path.isEmpty) {
      AppSnackbar.info(AppLocales.common.noFilePath.tr);
      return;
    }
    final validationError = MediaUploadHelper.validatePickedFile(
      path: path,
      name: picked.name,
      allowAudio: false,
    );
    if (validationError != null) {
      AppSnackbar.error(validationError);
      return;
    }

    await _enqueueAttachment(atomId: id, filePath: path, filename: picked.name);
  }

  /// Picks a photo from the device Photo Library (essential on iOS, where the
  /// system Files picker does not browse Photos).
  Future<void> addAttachmentFromPhotos() async {
    if (isUploadingAsset.value) return;
    final id = atomId.value;
    if (id == null || id.isEmpty) return;

    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      final path = picked.path;
      if (path.isEmpty) {
        AppSnackbar.info(AppLocales.common.noFilePath.tr);
        return;
      }
      final validationError = MediaUploadHelper.validatePickedFile(
        path: path,
        name: picked.name,
        allowAudio: false,
      );
      if (validationError != null) {
        AppSnackbar.error(validationError);
        return;
      }

      await _enqueueAttachment(
        atomId: id,
        filePath: path,
        filename: picked.name,
      );
    } catch (error) {
      debugPrint('📎 [AtomDetailsController] addAttachmentFromPhotos error: $error');
      AppSnackbar.error(AppLocales.atom.attachFailed.tr);
    }
  }

  List<MediaUploadModel> get pendingAttachmentUploads {
    final currentId = atomId.value;
    if (currentId == null ||
        currentId.isEmpty ||
        !Get.isRegistered<MediaUploadService>()) {
      return const <MediaUploadModel>[];
    }
    final list = Get.find<MediaUploadService>().entries.values
        .where(
          (entry) =>
              entry.atomId == currentId &&
              entry.followUpType ==
                  MediaUploadConstants.followUpAttachToAtom &&
              entry.folder != 'recordings' &&
              !entry.isDone,
        )
        .toList();
    list.sort(
      (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
        a.createdAt ?? DateTime(0),
      ),
    );
    return list;
  }

  Future<void> retryAttachmentUpload(String taskId) async {
    if (!Get.isRegistered<MediaUploadService>()) return;
    await Get.find<MediaUploadService>().retryUpload(taskId);
  }

  Future<void> removeAttachmentUpload(String taskId) async {
    if (!Get.isRegistered<MediaUploadService>()) return;
    await Get.find<MediaUploadService>().cancelUpload(taskId);
  }

  Future<void> _enqueueAttachment({
    required String atomId,
    required String filePath,
    required String filename,
  }) async {
    try {
      // Queue directly into the Files tab so progress and retries render
      // inline like Smart Notes instead of firing transient background toasts.
      final entry = await Get.find<MediaUploadService>().enqueueUpload(
        filePath: filePath,
        filename: filename,
        type: AssetKeys.typeAttachment,
        folder: 'atoms',
        followUpType: MediaUploadConstants.followUpAttachToAtom,
        atomId: atomId,
      );
      if (entry.isFailed) {
        AppSnackbar.error(
          entry.errorMessage ?? AppLocales.create.uploadStartFailed.tr,
        );
      }
    } catch (error) {
      debugPrint('📎 [AtomDetailsController] addAttachment error: $error');
      AppSnackbar.error(AppLocales.atom.attachFailed.tr);
    }
  }

  Future<void> toggleReminder(String reminderId, bool completed) async {
    final id = atomId.value;
    final previous = atom.value;
    if (id == null || id.isEmpty || togglingReminderId.value != null) return;

    if (previous != null) {
      atom.value = previous.withReminderCompleted(reminderId, completed);
    }
    togglingReminderId.value = reminderId;
    try {
      final result = await _home.toggleReminder(
        atomId: id,
        reminderId: reminderId,
        completed: completed,
      );
      if (result.success && result.data != null) {
        final updated = result.data!;
        atom.value = updated;
        _cache?.upsertAtom(updated);
        if (Get.isRegistered<DeviceCalendarService>()) {
          await Get.find<DeviceCalendarService>().syncRemindersForAtom(
            atomId: updated.id,
            atomTitle: updated.title,
            reminders: updated.reminders,
            description: AppLocales.calendar.nextMeetingEventDescription.tr,
          );
        }
        _refreshExternalSchedules(updatedAtom: updated);
      } else {
        atom.value = previous;
        AppSnackbar.error(
          result.message.isNotEmpty
              ? result.message
              : AppLocales.user.updateFailed.tr,
        );
      }
    } catch (_) {
      atom.value = previous;
      AppSnackbar.error(AppLocales.user.updateFailed.tr);
    } finally {
      togglingReminderId.value = null;
    }
  }

  void toggleProposedSelection(String reminderId) {
    if (selectedProposedIds.contains(reminderId)) {
      selectedProposedIds.remove(reminderId);
    } else {
      selectedProposedIds.add(reminderId);
    }
  }

  Future<void> confirmSelectedReminders() async {
    final current = atom.value;
    final id = atomId.value;
    if (current == null || id == null || id.isEmpty) return;
    if (isConfirmingReminders.value) return;

    final allProposedIds = current.proposedReminders
        .map((item) => item[ApiKeys.id]?.toString() ?? '')
        .where((rid) => rid.isNotEmpty)
        .toList(growable: false);
    if (allProposedIds.isEmpty) return;

    final confirmIds = allProposedIds
        .where(selectedProposedIds.contains)
        .toList(growable: false);
    final dismissIds = allProposedIds
        .where((rid) => !selectedProposedIds.contains(rid))
        .toList(growable: false);

    await _submitConfirmReminders(
      atomId: id,
      confirmIds: confirmIds,
      dismissIds: dismissIds,
      successMessage: confirmIds.isEmpty
          ? AppLocales.atom.remindersDismissed.tr
          : AppLocales.atom.remindersConfirmed.tr,
    );
  }

  Future<void> dismissAllProposedReminders() async {
    final current = atom.value;
    final id = atomId.value;
    if (current == null || id == null || id.isEmpty) return;
    if (isConfirmingReminders.value) return;

    final allProposedIds = current.proposedReminders
        .map((item) => item[ApiKeys.id]?.toString() ?? '')
        .where((rid) => rid.isNotEmpty)
        .toList(growable: false);
    if (allProposedIds.isEmpty) return;

    await _submitConfirmReminders(
      atomId: id,
      confirmIds: const [],
      dismissIds: allProposedIds,
      successMessage: AppLocales.atom.remindersDismissed.tr,
    );
  }

  Future<void> _submitConfirmReminders({
    required String atomId,
    required List<String> confirmIds,
    required List<String> dismissIds,
    required String successMessage,
  }) async {
    isConfirmingReminders.value = true;
    try {
      final result = await _home.confirmReminders(
        atomId: atomId,
        confirmIds: confirmIds,
        dismissIds: dismissIds,
      );
      if (result.success && result.data != null) {
        final updated = result.data!;
        atom.value = updated;
        _cache?.upsertAtom(updated);
        final showedCalendarToast = await _handleNextMeeting(
          updated,
          promptIfDisconnected: confirmIds.isNotEmpty,
        );
        _refreshExternalSchedules(updatedAtom: updated);
        if (!showedCalendarToast) {
          AppSnackbar.success(successMessage);
        }
      } else {
        AppSnackbar.error(
          result.message.isNotEmpty
              ? result.message
              : AppLocales.user.updateFailed.tr,
        );
      }
    } catch (_) {
      AppSnackbar.error(AppLocales.user.updateFailed.tr);
    } finally {
      isConfirmingReminders.value = false;
    }
  }

  Future<bool> editReminder({
    required String reminderId,
    required String title,
    DateTime? dueAtLocal,
  }) async {
    final id = atomId.value;
    final cleanTitle = title.trim();
    if (id == null || id.isEmpty || cleanTitle.isEmpty) return false;
    final target = atom.value?.reminders.firstWhereOrNull(
      (r) => r[ApiKeys.id]?.toString() == reminderId,
    );
    if (target != null && target[AtomKeys.completed] == true) {
      return false;
    }

    try {
      final result = await _home.updateReminder(
        atomId: id,
        reminderId: reminderId,
        status: AtomReminderStatuses.confirmed,
        title: cleanTitle,
        dueAtUtc: dueAtLocal != null ? AppDateTime.toUtcIso(dueAtLocal) : null,
      );
      if (result.success && result.data != null) {
        final updated = result.data!;
        atom.value = updated;
        _cache?.upsertAtom(updated);
        await _handleNextMeeting(updated);
        _refreshExternalSchedules(updatedAtom: updated);
        AppSnackbar.success(AppLocales.atom.remindersConfirmed.tr);
        return true;
      }
      AppSnackbar.error(
        result.message.isNotEmpty
            ? result.message
            : AppLocales.user.updateFailed.tr,
      );
    } catch (_) {
      AppSnackbar.error(AppLocales.user.updateFailed.tr);
    }
    return false;
  }

  Future<void> dismissReminder(String reminderId) async {
    final id = atomId.value;
    if (id == null || id.isEmpty) return;

    try {
      final result = await _home.updateReminder(
        atomId: id,
        reminderId: reminderId,
        status: AtomReminderStatuses.dismissed,
      );
      if (result.success && result.data != null) {
        final updated = result.data!;
        atom.value = updated;
        _cache?.upsertAtom(updated);
        if (Get.isRegistered<DeviceCalendarService>()) {
          await Get.find<DeviceCalendarService>().removeReminderEvent(
            id,
            reminderId,
          );
        }
        _refreshExternalSchedules(updatedAtom: updated);
        AppSnackbar.success(AppLocales.atom.remindersDismissed.tr);
      } else {
        AppSnackbar.error(
          result.message.isNotEmpty
              ? result.message
              : AppLocales.user.updateFailed.tr,
        );
      }
    } catch (_) {
      AppSnackbar.error(AppLocales.user.updateFailed.tr);
    }
  }

  Future<FollowUpDraftModel?> generateFollowUpDraft() async {
    final id = atomId.value;
    if (id == null || id.isEmpty) return null;

    try {
      final result = await _home.generateFollowUpDraft(atomId: id);
      if (result.success && result.data != null) {
        return result.data;
      }
      AppSnackbar.error(
        result.message.isNotEmpty
            ? result.message
            : AppLocales.atom.loadFailed.tr,
      );
      return null;
    } catch (_) {
      AppSnackbar.error(AppLocales.atom.loadFailed.tr);
      return null;
    }
  }

  Future<void> enableShare() async {
    final id = atomId.value;
    if (id == null || id.isEmpty || isUpdatingShare.value) return;

    isUpdatingShare.value = true;
    try {
      final result = await _home.enableShare(atomId: id);
      if (result.success && result.data != null) {
        atom.value = result.data;
        AppSnackbar.success(AppLocales.atom.shareEnabled.tr);
      } else {
        AppSnackbar.error(
          result.message.isNotEmpty
              ? result.message
              : AppLocales.user.updateFailed.tr,
        );
      }
    } catch (_) {
      AppSnackbar.error(AppLocales.user.updateFailed.tr);
    } finally {
      isUpdatingShare.value = false;
    }
  }

  Future<void> revokeShare() async {
    final id = atomId.value;
    if (id == null || id.isEmpty || isUpdatingShare.value) return;

    isUpdatingShare.value = true;
    try {
      final result = await _home.revokeShare(atomId: id);
      if (result.success && result.data != null) {
        atom.value = result.data;
        AppSnackbar.success(AppLocales.atom.shareRevoked.tr);
      } else {
        AppSnackbar.error(
          result.message.isNotEmpty
              ? result.message
              : AppLocales.user.updateFailed.tr,
        );
      }
    } catch (_) {
      AppSnackbar.error(AppLocales.user.updateFailed.tr);
    } finally {
      isUpdatingShare.value = false;
    }
  }
}
