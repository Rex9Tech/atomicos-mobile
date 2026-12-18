// lib/modules/ai/controllers/ai.controller.dart
import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/routes/app.routes.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../ai.dart';
import '../helpers/ask_with_neuron.helper.dart';
import '../../home/home.dart';

class AiController extends GetxController {
  /// The live instance while the AI workspace page is open. The page owns its
  /// controller (not a GetX route registration) because GetX tears popped
  /// routes down lazily - a fast exit -> re-enter reused the dying instance
  /// and its disposal froze the composer (tester report). Socket events reach
  /// the page through this handle instead of Get.find.
  static AiController? active;

  final AiService _ai = Get.find<AiService>();
  final SpeechService _speech = Get.find<SpeechService>();
  final PermissionService _permissions = Get.find<PermissionService>();
  final RecordingService _recording = Get.find<RecordingService>();

  final RxList<AiMessageModel> messages = <AiMessageModel>[].obs;
  final RxList<AiRoomModel> rooms = <AiRoomModel>[].obs;

  final RxnString currentRoomId = RxnString();
  final RxString currentRoomTitle = AppLocales.ai.title.tr.obs;

  /// The molecule the OPEN conversation belongs to - drives the "Ask {name}"
  /// header; null for plain chats.
  final RxnString currentMoleculeName = RxnString();

  final RxBool isProcessing = false.obs;
  final RxBool isBootstrappingAutoSend = false.obs;
  final RxBool isWorkspaceEmptyLocked = false.obs;
  final RxList<AiPresetModel> slashPresets = <AiPresetModel>[
    ...AiPresetModel.fallbackDefaults,
  ].obs;
  final RxBool forceShowSlashPalette = false.obs;
  bool _pendingAutoSend = false;
  bool _isOpeningEntryContext = false;
  bool _isDisposed = false;
  String? _pendingProfileKey;
  final RxnString activeTtsMessageId = RxnString();
  final RxBool isTtsLoading = false.obs;
  final RxString entryMode = 'auto'.obs;
  final RxString askStage = 'landing'.obs;
  final RxString recordingStage = 'idle'.obs;
  final RxnString currentRecordingId = RxnString();
  final RxnString currentRecordingAtomId = RxnString();
  final RxInt currentRecordingSeconds = 0.obs;
  DateTime? _recordingStartedAt;
  Timer? _recordingTicker;
  final RxnString askSelectedSource = RxnString();
  final RxnString askSubmittedPrompt = RxnString();
  final RxString askDraft = ''.obs;
  final RxString askActionTitle = 'Summary'.obs;
  final RxList<String> askActionLines = <String>[].obs;
  final Rxn<Map<String, dynamic>> askActionData = Rxn<Map<String, dynamic>>();
  final RxBool isRunningAskAction = false.obs;

  // ===== Context + attachments (real data, no placeholders) =====
  final HomeService _home = Get.find<HomeService>();
  final RxList<AtomModel> contextAtoms = <AtomModel>[].obs;
  final RxBool isLoadingContext = false.obs;
  final RxnString contextFilter = RxnString('All');
  final Rxn<AtomModel> contextAtom = Rxn<AtomModel>();

  /// Whole-molecule context (every atom inside it) - one context at a time.
  final Rxn<CategoryModel> contextMolecule = Rxn<CategoryModel>();
  final RxnString attachmentName = RxnString();
  final RxnString attachmentPath = RxnString();
  final searchContextController = TextEditingController();

  Timer? _processingWatchdog;
  int _processingPolls = 0;

  /// Monotonic token for history loads: late/stale responses are dropped so an
  /// older request can never overwrite the room the user just opened.
  int _historyLoadSeq = 0;

  /// How much of an attached atom is sent to the model.
  static const int _contextCharLimit = 4000;

  /// Shared budget when the WHOLE molecule travels as context - every atom
  /// in it gets a fair slice of these many characters; the total count is
  /// always stated and no atom ever silently falls off.
  static const int _moleculeCharLimit = 24000;

  static const int drawerPageLimit = 25;

  // ===== Scalable Spaces & Chatrooms Drawer =====
  final RxList<AiRoomModel> generalRooms = <AiRoomModel>[].obs;
  final RxBool isLoadingGeneralRooms = false.obs;
  final RxBool hasMoreGeneralRooms = false.obs;
  int _generalRoomsPage = 1;

  final Rxn<CategoryModel> activeDrawerSpace = Rxn<CategoryModel>();
  final RxList<AiRoomModel> spaceRooms = <AiRoomModel>[].obs;
  final RxBool isLoadingSpaceRooms = false.obs;
  final RxBool hasMoreSpaceRooms = false.obs;
  int _spaceRoomsPage = 1;
  int _spaceRoomsRequestSeq = 0;

  final TextEditingController drawerSearchController = TextEditingController();
  final RxString drawerSearchQuery = ''.obs;
  final RxList<AiRoomModel> drawerSearchResults = <AiRoomModel>[].obs;
  final RxBool isSearchingDrawer = false.obs;
  Timer? _drawerSearchDebounce;

  bool _isSubmitting = false;
  String _textBeforeListen = '';
  Worker? _liveTextWorker;
  Worker? _voiceLevelWorker;
  Worker? _playbackWorker;

  final RxInt listeningSeconds = 0.obs;
  late final VoiceDictationGuard _dictationGuard = VoiceDictationGuard(
    elapsedSeconds: listeningSeconds,
    onAutoStop: _handleDictationAutoStop,
  );

  RxBool get isRecording => _speech.isListening;
  RxDouble get voiceLevel => _speech.voiceLevel;
  bool get isMeetingWorkspace => entryMode.value == 'meeting';
  bool get isDetailsMode => entryMode.value == 'details';
  bool get hasRecordingPreview =>
      recordingStage.value != 'idle' || _speech.isListening.value;
  bool get isRecordingPaused => recordingStage.value == 'paused';
  bool get isRecordingProcessing => recordingStage.value == 'processing';
  bool get isRecordingComplete => recordingStage.value == 'complete';
  bool get isAskMode {
    if (entryMode.value == 'ask') return true;
    if (entryMode.value == 'meeting' || entryMode.value == 'details') {
      return false;
    }
    final nonWelcome = messages.where((message) => message.id != 'welcome');
    if (nonWelcome.isEmpty) return true;
    return nonWelcome.length == 1 && nonWelcome.first.isUser;
  }

  bool get showAskAttachmentMenu => askStage.value == 'sources';
  bool get showAskSourceResults => askStage.value == 'source_results';
  bool get showAskResultPreview => askStage.value == 'prompt_result';

  // UI controllers - owned here so no StatefulWidget is needed in AiPage.
  final textController = TextEditingController();
  final RxList<String> selectedSlashCommands = <String>[].obs;
  late final SlashCommandInputHelper slashInput = SlashCommandInputHelper(
    textController: textController,
    draft: askDraft,
    selectedCommands: selectedSlashCommands,
  );
  late final FocusNode composerFocusNode = FocusNode(
    onKeyEvent: (_, event) => slashInput.handleKeyEvent(event),
  );
  final scrollController = ScrollController();
  final RxBool showScrollToBottom = false.obs;

  @override
  void onInit() {
    super.onInit();
    active = this;
    scrollController.addListener(_onScroll);

    final args = Get.arguments;
    if (args is Map && args['mode'] != null) {
      entryMode.value = args['mode'].toString();
    }
    final entryAtomId = args is Map ? args['atom_id']?.toString() ?? '' : '';
    final entryMoleculeId =
        args is Map ? args['molecule_id']?.toString() ?? '' : '';
    final entryMoleculeName =
        args is Map ? args['molecule_name']?.toString() : null;
    final entryRoomId = args is Map ? args['room_id']?.toString() ?? '' : '';
    final entryProfileKey =
        args is Map ? args['profile_key']?.toString().trim() ?? '' : '';
    final entryTopicKey =
        args is Map ? args['topic_key']?.toString().trim() ?? '' : '';
    final entryContactName =
        args is Map ? args['contact_name']?.toString().trim() ?? '' : '';
    final entryRoomTitle =
        args is Map ? args['room_title']?.toString().trim() ?? '' : '';
    final entryCreateNew = args is Map && args['create_new'] == true;
    final entryInitialPrompt =
        args is Map ? args['initial_prompt']?.toString().trim() ?? '' : '';
    final entryAutoSend = args is Map && args['auto_send'] == true;
    _pendingAutoSend = entryAutoSend && entryInitialPrompt.isNotEmpty;
    _pendingProfileKey = entryProfileKey.isEmpty ? null : entryProfileKey;

    unawaited(_loadSlashPresets());

    if (_shouldLockAskEntry(
      entryAtomId: entryAtomId,
      entryMoleculeId: entryMoleculeId,
      entryRoomId: entryRoomId,
      entryInitialPrompt: entryInitialPrompt,
    )) {
      isWorkspaceEmptyLocked.value = true;
      if (entryMoleculeName != null && entryMoleculeName.isNotEmpty) {
        currentMoleculeName.value = entryMoleculeName;
      }
      return;
    }

    if (entryInitialPrompt.isNotEmpty && !_pendingAutoSend) {
      slashInput.setText(entryInitialPrompt);
    }

    final combinedAsk = entryAtomId.isNotEmpty && entryMoleculeId.isNotEmpty;
    if (_pendingAutoSend) {
      forceShowSlashPalette.value = false;
      askSubmittedPrompt.value = entryInitialPrompt;
      askStage.value = 'prompt_result';
      isBootstrappingAutoSend.value = true;
      unawaited(
        _bootstrapAutoSend(
          prompt: entryInitialPrompt,
          atomId: entryAtomId,
          atomTitle: args is Map ? args['atom_title']?.toString() : null,
          moleculeId: entryMoleculeId,
          moleculeName: entryMoleculeName,
          topicKey: entryTopicKey,
          contactName: entryContactName,
          roomTitle: entryRoomTitle,
        ),
      );
    } else if (entryCreateNew) {
      _isOpeningEntryContext = true;
      unawaited(
        createNewRoom(
          entryRoomTitle.isEmpty ? null : entryRoomTitle,
          entryMoleculeId.isEmpty ? null : entryMoleculeId,
        ),
      );
    } else if (combinedAsk) {
      _isOpeningEntryContext = true;
      unawaited(
        _openMoleculeAskWithAtom(
          entryMoleculeId,
          entryMoleculeName,
          entryAtomId,
        ),
      );
    } else if (entryAtomId.isNotEmpty) {
      // Opened from an atom: pin that atom as conversation context, so
      // "Ask about this Atom" actually sends its content with the question.
      unawaited(_attachAtomContext(entryAtomId));
    }
    // Fallback for callers that only pass a title.
    if (!_pendingAutoSend && args is Map && args['atom_title'] != null) {
      _seedQuestion(args['atom_title'].toString());
    }
    // Opened from a notification: land on the room it points at (the
    // related molecule's conversation when it has one).
    if (!_pendingAutoSend) {
      if (entryRoomId.isNotEmpty) {
        _isOpeningEntryContext = true;
        unawaited(
          openNotificationRoom(
            roomId: entryRoomId,
            moleculeId: entryMoleculeId.isEmpty ? null : entryMoleculeId,
            moleculeName: entryMoleculeName,
          ),
        );
      } else if (entryMoleculeId.isNotEmpty && !combinedAsk) {
        _isOpeningEntryContext = true;
        // Opened from a molecule: open the molecule's OWN conversation so asks
        // stay in one history per molecule (created on first ask).
        unawaited(
          _openMoleculeAsk(
            entryMoleculeId,
            entryMoleculeName,
          ),
        );
      }
    }
    // Meeting workspace starts idle; the user taps the record control to start
    // a backend session (startRecording) + device mic.
    if (entryMode.value == 'meeting') {
      recordingStage.value = 'idle';
    }
    _playbackWorker = ever(_speech.isPlaying, (playing) {
      if (!playing && !isTtsLoading.value) {
        activeTtsMessageId.value = null;
      }
    });
  }

  bool _shouldLockAskEntry({
    required String entryAtomId,
    required String entryMoleculeId,
    required String entryRoomId,
    String entryInitialPrompt = '',
  }) {
    if (!isAskMode ||
        entryAtomId.isNotEmpty ||
        entryRoomId.isNotEmpty ||
        entryInitialPrompt.isNotEmpty) {
      return false;
    }
    if (!Get.isRegistered<CategoryService>()) return false;
    final categories = Get.find<CategoryService>();
    if (!categories.hasLoaded.value) return false;
    if (entryMoleculeId.isNotEmpty) {
      final molecule = categories.byId(entryMoleculeId);
      if (molecule != null && !molecule.isGeneral && molecule.atomsCount <= 0) {
        return true;
      }
    }
    return !hasWorkspaceAtoms();
  }

  @override
  void onReady() {
    super.onReady();
    if (isWorkspaceEmptyLocked.value) return;
    loadRooms();
    if (!_pendingAutoSend && !_isOpeningEntryContext) {
      loadHistory();
    }
  }

  Future<void> _loadSlashPresets() async {
    final loaded = await _ai.getPresets();
    if (!isClosed && !_isDisposed && loaded.isNotEmpty) {
      slashPresets.assignAll(loaded);
    }
  }

  Future<void> _bootstrapAutoSend({
    required String prompt,
    required String atomId,
    String? atomTitle,
    required String moleculeId,
    String? moleculeName,
    String topicKey = '',
    String contactName = '',
    String roomTitle = '',
  }) async {
    try {
      if (atomId.isNotEmpty) {
        await _attachAtomContext(atomId);
      }
      if (_isDisposed || isClosed) return;

      final fallbackTitle = roomTitle.isNotEmpty
          ? roomTitle
          : (atomTitle?.trim().isNotEmpty ?? false)
              ? atomTitle!.trim()
              : (moleculeName?.trim().isNotEmpty ?? false)
                  ? moleculeName!.trim()
                  : AppLocales.ai.newChat.tr;

      AiRoomModel? resolvedRoom;
      if (topicKey.isNotEmpty) {
        try {
          final response = await _ai.createRoom(
            CreateRoomRequest(
              title: fallbackTitle,
              categoryId: moleculeId.isEmpty ? null : moleculeId,
              topicKey: topicKey,
              atomId: atomId.isEmpty ? null : atomId,
              contactName: contactName.isEmpty ? null : contactName,
            ),
          );
          if (response.success && response.data != null) {
            final room = response.data!;
            resolvedRoom = room;
            if (!rooms.any((r) => r.id == room.id)) {
              rooms.insert(0, room);
            }
            currentRoomId.value = room.id;
            currentRoomTitle.value = room.title;
            await _pinRoomMolecule(room);
            askStage.value = 'prompt_result';
            if (room.messageCount > 0) {
              await loadHistory(room.id, true);
            }
          }
        } catch (error) {
          debugPrint('🤖 [AiController] _bootstrapAutoSend room error: $error');
        }
      } else if (moleculeId.isNotEmpty) {
        resolvedRoom = await _openMoleculeAsk(
          moleculeId,
          moleculeName,
          keepAtomContext: atomId.isNotEmpty,
          seedQuestionIfEmpty: false,
          loadRoomHistory: false,
        );
        if (resolvedRoom != null && resolvedRoom.messageCount > 0) {
          await loadHistory(resolvedRoom.id, true);
        }
      }

      if (_isDisposed || isClosed) return;

      // If the existing topic room is currently busy with an earlier turn, open
      // a fresh thread in the same Space so this explicit send is never dropped.
      if (isProcessing.value) {
        final freshResp = await _ai.createRoom(
          CreateRoomRequest(
            title: fallbackTitle,
            categoryId: moleculeId.isEmpty ? null : moleculeId,
            createNew: true,
          ),
        );
        if (freshResp.success && freshResp.data != null) {
          final freshRoom = freshResp.data!;
          if (!rooms.any((r) => r.id == freshRoom.id)) {
            rooms.insert(0, freshRoom);
          }
          currentRoomId.value = freshRoom.id;
          currentRoomTitle.value = freshRoom.title;
          messages.clear();
          isProcessing.value = false;
          _stopProcessingWatchdog();
        }
      }

      isBootstrappingAutoSend.value = false;
      if (!_isDisposed && !isClosed) {
        await _sendPrompt(prompt);
      }
    } finally {
      isBootstrappingAutoSend.value = false;
    }
  }

  bool get showSlashPalette {
    if (forceShowSlashPalette.value) return true;
    final trimmedLeft = askDraft.value.trimLeft();
    return trimmedLeft.startsWith('/') && !trimmedLeft.contains(RegExp(r'\s'));
  }

  List<AiPresetModel> get filteredSlashPresets {
    final trimmedLeft = askDraft.value.trimLeft();
    if (!trimmedLeft.startsWith('/') || trimmedLeft.contains(RegExp(r'\s'))) {
      return slashPresets;
    }
    final query = trimmedLeft.substring(1).toLowerCase();
    if (query.isEmpty) return slashPresets;
    return slashPresets
        .where(
          (p) =>
              p.command.toLowerCase().contains(query) ||
              p.name.toLowerCase().contains(query) ||
              p.description.toLowerCase().contains(query),
        )
        .toList(growable: false);
  }

  void toggleSlashPalette() {
    forceShowSlashPalette.value = !forceShowSlashPalette.value;
  }

  void closeSlashPalette() {
    forceShowSlashPalette.value = false;
  }

  void selectSlashPreset(AiPresetModel preset) {
    forceShowSlashPalette.value = false;
    slashInput.toggleCommand(
      preset.command,
      stripLeadingSlashQuery: true,
    );
  }

  void removeSlashCommand(String command) {
    slashInput.removeCommand(command);
  }

  @override
  void onClose() {
    _isDisposed = true;
    if (identical(active, this)) active = null;
    _dictationGuard.dispose();
    _liveTextWorker?.dispose();
    _voiceLevelWorker?.dispose();
    _playbackWorker?.dispose();
    _stopRecordingTicker();
    _stopProcessingWatchdog();
    _drawerSearchDebounce?.cancel();
    unawaited(_speech.stopListening());
    unawaited(_speech.stopPlayback());
    composerFocusNode.dispose();
    textController.dispose();
    scrollController.removeListener(_onScroll);
    scrollController.dispose();
    searchContextController.dispose();
    drawerSearchController.dispose();
    super.onClose();
  }

  // ============================================================
  // SOCKET EVENT HANDLER (called by SocketController)
  // ============================================================

  /// Called by [SocketController] when an AI-related notification arrives.
  /// Reloads history only if the event belongs to the current room.
  Future<void> onSocketEvent(
    EWsEventType eventType,
    String? roomId, {
    String? messageId,
  }) async {
    switch (eventType) {
      case EWsEventType.ttsReady:
        if (roomId == null || roomId.isEmpty || roomId == currentRoomId.value) {
          await loadHistory(currentRoomId.value ?? roomId);
        }
        _clearTtsQueue(messageId);
      case EWsEventType.ttsFailed:
        _clearTtsQueue(messageId);
      case EWsEventType.aiResponseReady:
      case EWsEventType.aiResponseFailed:
        if (roomId == null || roomId.isEmpty || roomId == currentRoomId.value) {
          await loadHistory(currentRoomId.value);
        }
      default:
        return;
    }
  }

  void _clearTtsQueue(String? messageId) {
    if (messageId != null && activeTtsMessageId.value != messageId) return;
    isTtsLoading.value = false;
    if (!_speech.isPlaying.value) {
      activeTtsMessageId.value = null;
    }
  }

  // ============================================================
  // HISTORY & MESSAGES
  // ============================================================
  Future<void> loadHistory([
    String? roomId,
    bool keepChatStage = false,
  ]) async {
    // Room-less calls (page open, post-delete fallback) target the room the
    // user is currently on; only with nothing selected do they defer to the
    // server's default room. Previously a late room-less load could clobber
    // the conversation the user had just opened with another room's history.
    final targetRoomId = roomId ?? currentRoomId.value;
    final seq = ++_historyLoadSeq;
    debugPrint(
      '🤖 [AiController] loadHistory room=${targetRoomId ?? "(default)"} seq=$seq',
    );

    if (isMeetingWorkspace) {
      messages.clear();
      isProcessing.value = false;
      return;
    }

    try {
      final result = await _ai.getHistory(roomId: targetRoomId);
      // A newer load superseded this one - drop the stale response.
      if (_isDisposed || seq != _historyLoadSeq) return;
      if (result.success) {
        if (_isSubmitting) return;
        if (result.records.isEmpty) {
          final hasOptimistic = messages.any(
            (m) => m.id.startsWith('optimistic_'),
          );
          if (isProcessing.value && hasOptimistic) return;
          if (keepChatStage) {
            messages.clear();
            isProcessing.value = false;
            _stopProcessingWatchdog();
            return;
          }
          resetAskFlow();
          messages.assignAll([
            AiMessageModel(
              id: 'welcome',
              role: EChatRole.assistant.name,
              content: AppLocales.ai.defaultGreeting.tr,
              createdAt: AppDateTime.toUtcIso(DateTime.now())!,
            ),
          ]);
        } else {
          // Derive room context from the message data itself
          final rId = result.records.first.roomId;
          if (rId != null && rId.isNotEmpty) {
            currentRoomId.value = rId;
          }
          messages.assignAll(result.records);
        }

        isProcessing.value = result.records.any((m) => m.isProcessing);
        if (!isProcessing.value) _stopProcessingWatchdog();
        scrollToBottom();
      }
    } catch (e) {
      debugPrint('🤖 [AiController] Error loading history: $e');
    }
  }

  String _lastAssistantContent() {
    for (var i = messages.length - 1; i >= 0; i--) {
      final message = messages[i];
      if (!message.isUser && message.content.trim().isNotEmpty) {
        return message.content.trim();
      }
    }
    return '';
  }

  Future<void> sendMessage(String text) async {
    final clean = text.trim();
    if (clean.isEmpty || _isSubmitting || isProcessing.value) return;

    _isSubmitting = true;

    // Optimistic user message
    final optimisticMessage = AiMessageModel(
      id: 'optimistic_${DateTime.now().millisecondsSinceEpoch}',
      role: EChatRole.user.name,
      content: clean,
      createdAt: AppDateTime.toUtcIso(DateTime.now())!,
    );

    messages.removeWhere((m) => m.id == 'welcome');
    messages.add(optimisticMessage);
    isProcessing.value = true;
    _startProcessingWatchdog();

    try {
      final isSlashCommand = clean.startsWith('/');
      final profileKey = isSlashCommand ? null : _pendingProfileKey;
      _pendingProfileKey = null;
      Map<String, dynamic>? calendarSnapshot;
      if (Get.isRegistered<DeviceCalendarService>()) {
        calendarSnapshot = await Get.find<DeviceCalendarService>()
            .buildAiCalendarSnapshot()
            .timeout(const Duration(milliseconds: 1200), onTimeout: () => null);
      }
      final context = await _composeContext();
      final response = await _ai.chat(
        AiChatRequest(
          message: clean,
          roomId: currentRoomId.value,
          profileKey: profileKey,
          context: context.isEmpty ? null : context,
          atomId: contextAtom.value?.id,
          atomTitle: contextAtom.value?.title,
          calendarSnapshot: calendarSnapshot,
        ),
      );
      if (response.success && response.data != null) {
        final message = response.data!;
        final roomId = response.meta?[AiKeys.roomId]?.toString() ??
            message.roomId;

        if (roomId != null && roomId.isNotEmpty) {
          currentRoomId.value = roomId;
        }

        final idx = messages.indexOf(optimisticMessage);
        final rawMessages = response.meta?[AiKeys.messages];
        if (rawMessages is List && rawMessages.isNotEmpty) {
          final parsed = rawMessages
              .whereType<Map>()
              .map((m) =>
                  AiMessageModel.fromJson(Map<String, dynamic>.from(m)))
              .toList();
          if (idx != -1) {
            if (parsed.length == 1) {
              messages[idx] = parsed.first;
            } else {
              final updated = List<AiMessageModel>.from(messages)
                ..removeAt(idx)
                ..insertAll(idx, parsed);
              messages.assignAll(updated);
            }
          } else {
            messages.addAll(parsed);
          }
        } else if (message.content.trim().isNotEmpty) {
          if (message.role == EChatRole.user.name) {
            if (idx != -1) {
              messages[idx] = message;
            } else {
              messages.add(message);
            }
          } else {
            messages.add(message);
          }
        }
        // Sent - the attachment has been delivered, keep the context for follow-ups.
        clearAskAttachment();
      } else {
        messages.remove(optimisticMessage);
        final rawError = response.meta?[AiKeys.insufficientCredits] == true;
        AppSnackbar.error(
          response.error ?? AppLocales.ai.aiSendMessageFailed.tr,
          onTap: rawError ? AppRoutes.toPayment : null,
        );
        isProcessing.value = false;
        _stopProcessingWatchdog();
      }
    } catch (e) {
      messages.remove(optimisticMessage);
      AppSnackbar.error(AppLocales.ai.aiResponseFailed.tr);
      isProcessing.value = false;
      _stopProcessingWatchdog();
    } finally {
      _isSubmitting = false;
    }
  }

  /// Re-runs the last turn after a failure: drops the failed exchange locally
  /// and resends the same user prompt. No-op while another answer is in
  /// flight.
  Future<void> retryLastTurn() async {
    if (isProcessing.value || _isSubmitting) return;
    final userIndex = messages.lastIndexWhere((m) => m.isUser);
    if (userIndex < 0) return;
    final prompt = messages[userIndex].content;
    messages.removeRange(userIndex, messages.length);
    await sendMessage(prompt);
  }

  /// Hidden context sent alongside the question - attached molecule digest
  /// and/or atom digest and/or file name. Travels in its own field so the
  /// chat UI and stored history only ever show what the user actually typed.
  Future<String> _composeContext() async {
    final parts = <String>[];
    final molecule = contextMolecule.value;
    if (molecule != null && !molecule.isGeneral) {
      final digest = await _moleculeSnippet(molecule);
      parts.add('Context - Space "${molecule.name}":\n$digest');
    }
    final atom = contextAtom.value;
    if (atom != null) {
      final snippet = _contextSnippet(atom);
      final note = atom.note?.trim() ?? '';
      final payload = <String, Object?>{
        'id': atom.id,
        'title': atom.title,
        'source': atom.source,
        'link': '/atoms/${atom.id}',
        if (note.isNotEmpty) 'note': note,
        'content': snippet,
      };
      parts.add(
        'Context - atom:\n'
        '${Toon.encode(payload)}',
      );
    }
    final attachment = attachmentName.value;
    if (attachment != null && attachment.isNotEmpty) {
      parts.add('Attached file: $attachment');
    }
    return parts.join('\n\n');
  }

  /// The whole molecule for the model - serialized as TOON (compact tabular
  /// LLM format; far fewer tokens than JSON at the same information). The
  /// total atom count is always spelled out, and EVERY atom contributes its
  /// digest: when the combined content exceeds the shared budget, each atom
  /// gets a fair slice instead of the atoms past the budget falling off.
  Future<String> _moleculeSnippet(CategoryModel molecule) async {
    try {
      final result = await _home.getAtoms(categoryId: molecule.id, limit: 100);
      final atoms = result.records;
      final total = result.pagination?.totalCount ?? atoms.length;
      if (atoms.isEmpty) {
        return 'The Space "${molecule.name}" has 0 notes so far - '
            'it is empty.';
      }

      final header = atoms.length < total
          ? 'The Space "${molecule.name}" contains $total notes in '
                'total; the first ${atoms.length} of them follow.'
          : 'The Space "${molecule.name}" contains $total note'
                '${total == 1 ? '' : 's'}; every note follows.';

      // Notes ride along in the payload, so they must fit the budget too:
      // long notes made the skeleton exceed _moleculeCharLimit on its own,
      // which starved every atom's content (rows went out empty). Cap each
      // note so the skeleton stays small and the water-filling below can
      // always give every atom real content.
      final noteCap =
          (12000 ~/ (atoms.isEmpty ? 1 : atoms.length)).clamp(120, 1500).toInt();
      String capNote(String? note) {
        final trimmed = (note ?? '').trim();
        if (trimmed.isEmpty) return '';
        return trimmed.length <= noteCap
            ? trimmed
            : '${trimmed.substring(0, noteCap)}…';
      }

      List<Map<String, Object?>> rows(List<String> bodies) => [
        for (var i = 0; i < atoms.length; i++)
          {
            'id': atoms[i].id,
            'title': atoms[i].title,
            'source': atoms[i].source,
            'link': '/atoms/${atoms[i].id}',
            if (capNote(atoms[i].note).isNotEmpty) 'note': capNote(atoms[i].note),
            'content': bodies[i],
          },
      ];

      final snippets = [for (final atom in atoms) _contextSnippet(atom)];

      // Two passes: measure the TOON skeleton with empty bodies, then spend
      // the remaining budget trimming each atom's content to its fair share.
      final skeleton = Toon.encode({'atoms': rows(List.filled(atoms.length, ''))});
      final shares = _allocateContextShares(
        [for (final snippet in snippets) snippet.length],
        _moleculeCharLimit - header.length - skeleton.length - atoms.length * 2,
      );
      final bodies = [
        for (var i = 0; i < snippets.length; i++)
          _trimToShare(snippets[i], shares[i] < 0 ? 0 : shares[i]),
      ];

      return '$header\n\n${Toon.encode({'atoms': rows(bodies)})}';
    } catch (error) {
      debugPrint('🤖 [AiController] molecule snippet error: $error');
      return '(could not load this Space\'s notes)';
    }
  }

  /// Water-filling split of [budget] characters across body [lengths]: any
  /// body that fits its equal share keeps its full text, and the space it
  /// leaves rolls over to the longer bodies. Every non-empty body gets at
  /// least 1 character whenever any budget remains, so no atom is ever
  /// silently dropped from the context.
  List<int> _allocateContextShares(List<int> lengths, int budget) {
    final shares = List<int>.filled(lengths.length, 0);
    var remaining = budget;
    var pending = <int>[
      for (var i = 0; i < lengths.length; i++)
        if (lengths[i] > 0) i,
    ];

    while (pending.isNotEmpty && remaining > 0) {
      var share = remaining ~/ pending.length;
      if (share < 1) share = 1;
      final stillPending = <int>[];
      for (final index in pending) {
        if (lengths[index] <= share) {
          shares[index] = lengths[index];
          remaining -= lengths[index];
        } else {
          stillPending.add(index);
        }
      }
      if (stillPending.length == pending.length) {
        // Every remaining body is longer than the equal share - hand each
        // the same slice and stop.
        for (final index in stillPending) {
          shares[index] = share;
        }
        break;
      }
      pending = stillPending;
    }
    return shares;
  }

  /// [body] shortened to [share] characters, ellipsis included.
  String _trimToShare(String body, int share) {
    if (body.length <= share) return body;
    if (share <= 1) return '…';
    return '${body.substring(0, share - 1)}…';
  }

  /// Short, model-friendly digest of an atom used as conversation context:
  /// user note, summary blocks, transcript, and attached document text, clearly
  /// labeled and trimmed to a sane length with the user's note prioritized first.
  String _contextSnippet(AtomModel atom) {
    final sections = <String>[];
    final note = atom.note?.trim() ?? '';
    if (note.isNotEmpty) {
      sections.add('Note: $note');
    }

    final summaryParts = <String>[];
    for (final block in atom.summaryBlocks) {
      _collectStrings(block, summaryParts);
    }
    final summaryText = summaryParts
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' ');
    if (summaryText.isNotEmpty) {
      sections.add('Summary: $summaryText');
    }

    final transcriptParts = <String>[];
    for (final segment in atom.transcriptSegments) {
      _collectStrings(segment, transcriptParts);
    }
    final transcriptText = transcriptParts
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' ');
    if (transcriptText.isNotEmpty) {
      sections.add('Transcript: $transcriptText');
    }

    // Attached documents (PDF/DOCX/text) ship their extracted text from the
    // backend - include it so the AI can read uploaded files too.
    final assetParts = <String>[];
    for (final asset in atom.assets) {
      final text = asset.extractedText?.trim() ?? '';
      if (text.isNotEmpty) assetParts.add(text);
    }
    if (assetParts.isNotEmpty) {
      sections.add('Attachment: ${assetParts.join(' ')}');
    }

    final text = sections.join('\n');
    if (text.length <= _contextCharLimit) return text;
    return '${text.substring(0, _contextCharLimit)}…';
  }

  /// Loads the atom handed over by the details screen and pins it as context.
  /// The composer shows it as a chip and [_composeMessage] sends its content.
  Future<void> _attachAtomContext(String atomId) async {
    try {
      final result = await _home.getAtom(atomId);
      if (!result.success || result.data == null) return;
      contextAtom.value = result.data;
      _seedQuestion(result.data!.title);
    } catch (error) {
      debugPrint('🤖 [AiController] attachAtomContext error: $error');
    }
  }

  void _seedQuestion(String title) {
    if (title.isEmpty || textController.text.trim().isNotEmpty) return;
    final seeded = AppLocales.ai.seedQuestion.trParams({'title': title});
    textController.text = seeded;
    textController.selection = TextSelection.fromPosition(
      TextPosition(offset: seeded.length),
    );
  }

  /// Ask-about-atom through the neuron picker: the atom stays pinned while
  /// the chosen neuron's own conversation opens. Ordered on purpose - the
  /// atom attaches first and the molecule open is told to keep it.
  Future<void> _openMoleculeAskWithAtom(
    String moleculeId,
    String? name,
    String atomId,
  ) async {
    await _attachAtomContext(atomId);
    await _openMoleculeAsk(moleculeId, name, keepAtomContext: true);
  }

  /// Loads the molecule handed over by the molecule screen and opens ITS own
  /// conversation - asking about a molecule must land in that molecule's
  /// history, not in whatever room was last active.
  Future<AiRoomModel?> _openMoleculeAsk(
    String moleculeId,
    String? name, {
    bool keepAtomContext = false,
    bool seedQuestionIfEmpty = true,
    bool loadRoomHistory = true,
  }) async {
    final categories = Get.find<CategoryService>();
    var molecule = categories.byId(moleculeId);
    if (molecule == null) {
      try {
        await categories.refresh();
      } catch (_) {}
      molecule = categories.byId(moleculeId);
    }
    molecule ??= (name != null && name.isNotEmpty)
        ? CategoryModel(id: moleculeId, name: name)
        : null;
    if (molecule == null) return null;
    return openMoleculeChat(
      molecule,
      keepAtomContext: keepAtomContext,
      seedQuestionIfEmpty: seedQuestionIfEmpty,
      loadRoomHistory: loadRoomHistory,
    );
  }

  /// Opens the molecule's home conversation, creating it on the first ask.
  /// The server get-or-creates one room per molecule, so the thread persists
  /// across asks. Quiet on purpose: this runs from onInit (no snackbars).
  /// [keepAtomContext] preserves an atom pinned by the ask flow - the
  /// question is about that atom, asked inside its neuron.
  Future<AiRoomModel?> openMoleculeChat(
    CategoryModel molecule, {
    bool keepAtomContext = false,
    bool seedQuestionIfEmpty = true,
    bool loadRoomHistory = true,
  }) async {
    try {
      if (molecule.isGeneral) {
        final response = await _ai.createRoom(
          CreateRoomRequest(title: molecule.name, categoryId: null),
        );
        if (response.success && response.data != null) {
          final room = response.data!;
          if (!rooms.any((r) => r.id == room.id)) {
            rooms.insert(0, room);
          }
          contextMolecule.value = null;
          currentMoleculeName.value = null;
          if (!keepAtomContext) {
            contextAtom.value = null;
          }
          selectRoom(
            room,
            keepAtomContext: keepAtomContext,
            loadRoomHistory: loadRoomHistory,
          );
          return room;
        }
        return null;
      }

      final response = await _ai.createRoom(
        CreateRoomRequest(title: molecule.name, categoryId: molecule.id),
      );
      if (response.success && response.data != null) {
        final room = response.data!;
        if (!rooms.any((r) => r.id == room.id)) {
          rooms.insert(0, room);
        }
        contextMolecule.value = molecule;
        if (!keepAtomContext) {
          contextAtom.value = null;
        }
        selectRoom(
          room,
          keepAtomContext: keepAtomContext,
          loadRoomHistory: loadRoomHistory,
        );
        // Only a brand-new molecule chat gets the suggested question; a
        // returning thread shows its history instead. (With an atom pinned,
        // the atom's own question is already seeded.)
        if (seedQuestionIfEmpty && !keepAtomContext && room.messageCount == 0) {
          _seedQuestion(molecule.name);
        }
        return room;
      }
    } catch (error) {
      debugPrint('🤖 [AiController] openMoleculeChat error: $error');
    }
    return null;
  }

  /// Opens the room a notification points at: a tap on "Your AI response is
  /// ready" lands in the related molecule's conversation, history included.
  Future<void> openNotificationRoom({
    required String roomId,
    String? moleculeId,
    String? moleculeName,
  }) async {
    if (roomId.isEmpty) return;

    AiRoomModel? room;
    for (final r in rooms) {
      if (r.id == roomId) {
        room = r;
        break;
      }
    }
    room ??= AiRoomModel(
      id: roomId,
      title: (moleculeName == null || moleculeName.isEmpty)
          ? AppLocales.ai.title.tr
          : moleculeName,
      messageCount: 0,
      createdAt: AppDateTime.toUtcIso(DateTime.now())!,
      updatedAt: AppDateTime.toUtcIso(DateTime.now())!,
      processing: false,
      categoryId: moleculeId,
    );
    selectRoom(room);
  }

  /// Pins (or clears) the molecule context for a room: a molecule's room
  /// carries its molecule so every question in the thread stays grounded in
  /// it; plain chats drop any stale molecule instead of leaking it into
  /// another conversation.
  Future<void> _pinRoomMolecule(AiRoomModel room) async {
    try {
      final categoryId = room.categoryId;
      if (room.isGeneral || categoryId == null || categoryId.isEmpty) {
        contextMolecule.value = null;
        currentMoleculeName.value = null;
        return;
      }
      final categories = Get.find<CategoryService>();
      var molecule = categories.byId(categoryId);
      if (molecule == null) {
        await categories.refresh();
        molecule = categories.byId(categoryId);
      }
      if (molecule != null && molecule.isGeneral) {
        contextMolecule.value = null;
        currentMoleculeName.value = null;
        return;
      }
      final resolved =
          molecule ?? CategoryModel(id: categoryId, name: room.title);
      contextMolecule.value = resolved;
      currentMoleculeName.value = resolved.name;
    } catch (error) {
      debugPrint('🤖 [AiController] pinRoomMolecule skipped: $error');
    }
  }

  // ===== Processing watchdog: never leave the composer stuck =====

  void _startProcessingWatchdog() {
    _stopProcessingWatchdog();
    _processingPolls = 0;
    _processingWatchdog = Timer.periodic(const Duration(seconds: 6), (timer) {
      if (!isProcessing.value) {
        timer.cancel();
        return;
      }
      _processingPolls++;
      if (_processingPolls > 6) {
        timer.cancel();
        isProcessing.value = false;
        AppSnackbar.warning(AppLocales.ai.stillWorking.tr);
        return;
      }
      // The reply may have landed without a socket event reaching us.
      unawaited(loadHistory(currentRoomId.value));
    });
  }

  void _stopProcessingWatchdog() {
    _processingWatchdog?.cancel();
    _processingWatchdog = null;
  }

  /// Lets the user bail out of a stuck turn without leaving the UI blocked.
  void stopProcessing() {
    if (!isProcessing.value) return;
    isProcessing.value = false;
    _stopProcessingWatchdog();
  }

  // ============================================================
  // ROOM MANAGEMENT
  // ============================================================
  Future<void> loadRooms() async {
    try {
      final response = await _ai.getRooms(limit: drawerPageLimit);
      if (response.success) {
        rooms.assignAll(response.records);
      }
    } catch (e) {
      debugPrint('🤖 [AiController] Error loading rooms: $e');
    }
  }

  /// Initializes drawer data with bounded pagination so large workspaces
  /// (50+ Spaces, 500+ chatrooms) load instantaneously.
  Future<void> openWorkspaceDrawer() async {
    activeDrawerSpace.value = null;
    spaceRooms.clear();
    drawerSearchController.clear();
    drawerSearchQuery.value = '';
    drawerSearchResults.clear();

    final futures = <Future<void>>[
      loadGeneralRooms(reset: true),
      if (Get.isRegistered<CategoryService>())
        Get.find<CategoryService>().refresh(),
    ];
    await Future.wait(futures);
  }

  Future<void> loadGeneralRooms({bool reset = false}) async {
    if (isLoadingGeneralRooms.value) return;
    isLoadingGeneralRooms.value = true;
    try {
      final nextPage = reset ? 1 : _generalRoomsPage + 1;
      final response = await _ai.getRooms(
        page: nextPage,
        limit: drawerPageLimit,
        scope: 'general',
      );
      if (_isDisposed) return;
      if (response.success) {
        final filtered = response.records
            .where((r) => r.isGeneral)
            .toList(growable: false);
        if (reset) {
          generalRooms.assignAll(filtered);
        } else {
          final existingIds = generalRooms.map((r) => r.id).toSet();
          generalRooms.addAll(
            filtered.where((r) => !existingIds.contains(r.id)),
          );
        }
        _generalRoomsPage = nextPage;
        final pag = response.pagination;
        hasMoreGeneralRooms.value = pag != null
            ? pag.hasNextPage
            : response.records.length >= drawerPageLimit;
      }
    } catch (e) {
      debugPrint('🤖 [AiController] Error loading general rooms: $e');
    } finally {
      isLoadingGeneralRooms.value = false;
    }
  }

  Future<void> openDrawerSpace(CategoryModel space) async {
    activeDrawerSpace.value = space;
    spaceRooms.clear();
    hasMoreSpaceRooms.value = false;
    await loadSpaceRooms(space.id, reset: true);
  }

  void closeDrawerSpace() {
    _spaceRoomsRequestSeq++;
    activeDrawerSpace.value = null;
    spaceRooms.clear();
    hasMoreSpaceRooms.value = false;
    isLoadingSpaceRooms.value = false;
  }

  Future<void> loadSpaceRooms(String categoryId, {bool reset = false}) async {
    if (categoryId.isEmpty || (!reset && isLoadingSpaceRooms.value)) return;
    final seq = ++_spaceRoomsRequestSeq;
    isLoadingSpaceRooms.value = true;
    try {
      final nextPage = reset ? 1 : _spaceRoomsPage + 1;
      final response = await _ai.getRooms(
        page: nextPage,
        limit: drawerPageLimit,
        categoryId: categoryId,
      );
      if (_isDisposed ||
          seq != _spaceRoomsRequestSeq ||
          activeDrawerSpace.value?.id != categoryId) {
        return;
      }
      if (response.success) {
        final filtered = response.records
            .where((r) => r.categoryId == categoryId && !r.isGeneral)
            .toList(growable: false);
        if (reset) {
          spaceRooms.assignAll(filtered);
        } else {
          final existingIds = spaceRooms.map((r) => r.id).toSet();
          spaceRooms.addAll(
            filtered.where((r) => !existingIds.contains(r.id)),
          );
        }
        _spaceRoomsPage = nextPage;
        final pag = response.pagination;
        hasMoreSpaceRooms.value = pag != null
            ? pag.hasNextPage
            : response.records.length >= drawerPageLimit;
      }
    } catch (e) {
      debugPrint('🤖 [AiController] Error loading space rooms: $e');
    } finally {
      if (seq == _spaceRoomsRequestSeq) {
        isLoadingSpaceRooms.value = false;
      }
    }
  }

  void updateDrawerSearch(String query) {
    drawerSearchQuery.value = query.trim();
    _drawerSearchDebounce?.cancel();
    final clean = drawerSearchQuery.value;
    if (clean.isEmpty) {
      drawerSearchResults.clear();
      isSearchingDrawer.value = false;
      return;
    }
    _drawerSearchDebounce = Timer(
      const Duration(milliseconds: 260),
      () => _performDrawerSearch(clean),
    );
  }

  Future<void> _performDrawerSearch(String query) async {
    isSearchingDrawer.value = true;
    try {
      final response = await _ai.getRooms(
        page: 1,
        limit: drawerPageLimit,
        search: query,
      );
      if (!isClosed && drawerSearchQuery.value == query && response.success) {
        drawerSearchResults.assignAll(response.records);
      }
    } catch (e) {
      debugPrint('🤖 [AiController] Error searching rooms: $e');
    } finally {
      isSearchingDrawer.value = false;
    }
  }

  Future<void> startNewGeneralChat() async {
    contextMolecule.value = null;
    currentMoleculeName.value = null;
    await createNewRoom(AppLocales.ai.newChat.tr, null);
  }

  Future<void> startNewSpaceChat(CategoryModel space) async {
    if (space.isGeneral) {
      await startNewGeneralChat();
      return;
    }
    await createNewRoom(space.name, space.id);
  }

  Future<bool> moveRoomToSpace(
    AiRoomModel room,
    CategoryModel? targetSpace,
  ) async {
    final targetId = (targetSpace == null || targetSpace.isGeneral)
        ? null
        : targetSpace.id;
    try {
      final response = await _ai.moveRoomSpace(room.id, targetId);
      if (!response.success) {
        AppSnackbar.error(
          response.error ?? AppLocales.user.updateFailed.tr,
        );
        return false;
      }

      final updated =
          response.data ??
          room.copyWith(
            categoryId: targetId,
            clearCategoryId: targetId == null,
            categoryName: targetSpace?.name,
            clearCategoryName: targetId == null,
            isGeneral: targetId == null,
          );

      _replaceRoomInLists(updated);

      if (Get.isRegistered<CategoryService>()) {
        final cats = Get.find<CategoryService>();
        if (!room.isGeneral && (room.categoryId?.isNotEmpty ?? false)) {
          cats.adjustRoomCount(room.categoryId, -1);
        }
        if (targetId != null) {
          cats.adjustRoomCount(targetId, 1);
        }
      }

      if (currentRoomId.value == room.id) {
        unawaited(_pinRoomMolecule(updated));
      }
      return true;
    } catch (e) {
      debugPrint('🤖 [AiController] Error moving room: $e');
      return false;
    }
  }

  Future<CategoryModel?> quickCreateSpace(String rawName) async {
    final name = rawName.trim();
    if (name.isEmpty || !Get.isRegistered<CategoryService>()) return null;
    try {
      final response = await Get.find<CategoryService>().create(name);
      if (response.success && response.data != null && response.data!.id.isNotEmpty) {
        return response.data!;
      }
      if (response.error != null && response.error!.isNotEmpty) {
        AppSnackbar.error(response.error!);
      }
    } catch (e) {
      debugPrint('🤖 [AiController] Error creating space: $e');
    }
    return null;
  }

  void _replaceRoomInLists(AiRoomModel updated) {
    final idx = rooms.indexWhere((r) => r.id == updated.id);
    if (idx != -1) rooms[idx] = updated;

    final gIdx = generalRooms.indexWhere((r) => r.id == updated.id);
    if (updated.isGeneral) {
      if (gIdx != -1) {
        generalRooms[gIdx] = updated;
      } else {
        generalRooms.insert(0, updated);
      }
    } else if (gIdx != -1) {
      generalRooms.removeAt(gIdx);
    }

    final activeSpaceId = activeDrawerSpace.value?.id;
    final sIdx = spaceRooms.indexWhere((r) => r.id == updated.id);
    if (activeSpaceId != null && updated.categoryId == activeSpaceId) {
      if (sIdx != -1) {
        spaceRooms[sIdx] = updated;
      } else {
        spaceRooms.insert(0, updated);
      }
    } else if (sIdx != -1) {
      spaceRooms.removeAt(sIdx);
    }

    final qIdx = drawerSearchResults.indexWhere((r) => r.id == updated.id);
    if (qIdx != -1) drawerSearchResults[qIdx] = updated;
  }

  void selectRoom(
    AiRoomModel room, {
    bool keepAtomContext = false,
    bool loadRoomHistory = true,
  }) {
    // Choosing a conversation must open the CHAT for it - this used to force
    // entryMode 'details', so picking a conversation landed on the
    // atom-details canvas instead of the conversation itself. The details
    // canvas is only for the Ask-with-atom flow.
    entryMode.value = 'ask';
    resetAskFlow();
    if (!keepAtomContext) {
      contextAtom.value = null;
      contextAtoms.clear();
    }
    currentRoomId.value = room.id;
    currentRoomTitle.value = room.title;
    // A molecule's room carries its molecule: re-pin it so questions in this
    // thread keep the whole molecule as context (plain chats drop any stale
    // molecule instead of leaking it into another conversation).
    unawaited(_pinRoomMolecule(room));
    // Drop the previous room's bubbles so the new thread never flashes stale
    // messages while the history request is in flight.
    messages.clear();
    // resetAskFlow() parks the ask surface on the 'landing' hero, which kept
    // rendering (as "new conversation") even after the room's history loaded.
    // Raise the stage to the conversation view so the thread shows; an empty
    // room's loadHistory() falls back to landing + welcome on its own.
    askStage.value = 'prompt_result';
    if (loadRoomHistory) {
      loadHistory(room.id);
    }
  }

  Future<void> createNewRoom([String? title, String? categoryId]) async {
    try {
      entryMode.value = 'ask';
      final cats = Get.isRegistered<CategoryService>()
          ? Get.find<CategoryService>()
          : null;
      String? scopedCategoryId;
      String spaceName = '';

      if (categoryId != null && categoryId.isNotEmpty) {
        final explicit = cats?.byId(categoryId);
        if (explicit != null && explicit.isGeneral) {
          scopedCategoryId = null;
        } else {
          scopedCategoryId = categoryId;
          spaceName = explicit?.name.trim() ?? '';
        }
      } else {
        final ctxSpace = contextMolecule.value;
        if (ctxSpace != null && !ctxSpace.isGeneral) {
          scopedCategoryId = ctxSpace.id;
          spaceName = ctxSpace.name.trim();
        }
      }

      final roomTitle = title ??
          (spaceName.isNotEmpty ? spaceName : AppLocales.ai.newChat.tr);
      final response = await _ai.createRoom(
        CreateRoomRequest(
          title: roomTitle,
          categoryId: scopedCategoryId,
          createNew: true,
        ),
      );
      if (response.success && response.data != null) {
        final newRoom = response.data!;
        rooms.insert(0, newRoom);
        if (newRoom.isGeneral) {
          generalRooms.insert(0, newRoom);
        } else {
          if (activeDrawerSpace.value?.id == newRoom.categoryId) {
            spaceRooms.insert(0, newRoom);
          }
          cats?.adjustRoomCount(newRoom.categoryId, 1);
        }
        selectRoom(newRoom);
      }
    } catch (e) {
      debugPrint('🤖 [AiController] Error creating room: $e');
    }
  }

  Future<void> renameRoom(String roomId, String newTitle) async {
    final clean = newTitle.trim();
    if (clean.isEmpty) return;
    try {
      final response = await _ai.renameRoom(roomId, clean);
      if (response.success) {
        final index = rooms.indexWhere((r) => r.id == roomId);
        if (index != -1) {
          _replaceRoomInLists(rooms[index].copyWith(title: clean));
        } else {
          final gIndex = generalRooms.indexWhere((r) => r.id == roomId);
          if (gIndex != -1) {
            _replaceRoomInLists(generalRooms[gIndex].copyWith(title: clean));
          } else {
            final sIndex = spaceRooms.indexWhere((r) => r.id == roomId);
            if (sIndex != -1) {
              _replaceRoomInLists(spaceRooms[sIndex].copyWith(title: clean));
            }
          }
        }
        if (currentRoomId.value == roomId) {
          currentRoomTitle.value = clean;
        }
      }
    } catch (e) {
      debugPrint('🤖 [AiController] Error renaming room: $e');
    }
  }

  Future<void> deleteRoom(String roomId) async {
    try {
      final existing =
          rooms.firstWhereOrNull((r) => r.id == roomId) ??
          generalRooms.firstWhereOrNull((r) => r.id == roomId) ??
          spaceRooms.firstWhereOrNull((r) => r.id == roomId) ??
          drawerSearchResults.firstWhereOrNull((r) => r.id == roomId);
      final response = await _ai.deleteRoom(roomId);
      if (response.success) {
        rooms.removeWhere((r) => r.id == roomId);
        generalRooms.removeWhere((r) => r.id == roomId);
        spaceRooms.removeWhere((r) => r.id == roomId);
        drawerSearchResults.removeWhere((r) => r.id == roomId);
        if (existing != null &&
            !existing.isGeneral &&
            (existing.categoryId?.isNotEmpty ?? false) &&
            Get.isRegistered<CategoryService>()) {
          Get.find<CategoryService>().adjustRoomCount(existing.categoryId, -1);
        }
        if (currentRoomId.value == roomId) {
          currentRoomId.value = null;
          currentRoomTitle.value = AppLocales.ai.title.tr;
          currentMoleculeName.value = null;
          loadHistory();
        }
      }
    } catch (e) {
      debugPrint('🤖 [AiController] Error deleting room: $e');
    }
  }

  Future<void> clearHistory() async {
    try {
      final response = await _ai.clearHistory(roomId: currentRoomId.value);
      if (response.success) {
        loadHistory(currentRoomId.value);
        AppSnackbar.success(AppLocales.ai.aiHistoryCleared.tr);
      }
    } catch (e) {
      AppSnackbar.error(AppLocales.ai.aiClearHistoryFailed.tr);
    }
  }

  // ============================================================
  // UI HELPERS
  // ============================================================
  void _onScroll() {
    if (!scrollController.hasClients) return;
    final pos = scrollController.position;
    final distanceFromBottom = pos.maxScrollExtent - pos.pixels;
    final shouldShow = pos.maxScrollExtent > 80 && distanceFromBottom > 120;
    if (showScrollToBottom.value != shouldShow) {
      showScrollToBottom.value = shouldShow;
    }
  }

  void scrollToBottom({bool force = false, bool jump = false}) {
    if (!force && showScrollToBottom.value) return;

    void performScroll() {
      if (!scrollController.hasClients) return;
      final target = scrollController.position.maxScrollExtent;
      if (jump) {
        scrollController.jumpTo(target);
      } else {
        scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      performScroll();
      // Tall Markdown replies can settle height one frame later; do a gentle
      // follow-up pass when forced or near the bottom so the tail never clips.
      Future<void>.delayed(const Duration(milliseconds: 90), () {
        if (!isClosed && (force || !showScrollToBottom.value)) {
          performScroll();
        }
      });
    });
  }

  void handleSend() {
    unawaited(_sendPrompt(slashInput.buildOutgoingPrompt()));
  }

  Future<void> _sendPrompt(String rawPrompt) async {
    if (isRecording.value || activeTtsMessageId.value != null) return;
    if (!requireOnline()) return;
    final text = rawPrompt.trim();
    if (text.isEmpty || isProcessing.value) return;
    if (isMeetingWorkspace) {
      slashInput.setText(text);
      return;
    }
    askSubmittedPrompt.value = text;
    askStage.value = 'prompt_result';
    // A new turn clears the previous action result - actions are explicit now.
    askActionData.value = null;
    askActionLines.clear();
    forceShowSlashPalette.value = false;
    slashInput.clearAll();
    scrollToBottom(force: true);
    await sendMessage(text);
  }

  void toggleAskAttachmentMenu() {
    askStage.value = showAskAttachmentMenu ? 'landing' : 'sources';
  }

  void closeAskAttachmentMenu() {
    if (askStage.value != 'landing') {
      askStage.value = 'landing';
    }
  }

  /// Composer "+" menu: real capture paths only.
  /// Photo/Files pick an actual file; Add Atom opens the context picker.
  void selectAskAttachment(String label) {
    switch (label) {
      case 'Add Atom':
        openContextPicker();
        break;
      case 'Photo':
        unawaited(pickAskAttachment(imagesOnly: true));
        break;
      default:
        unawaited(pickAskAttachment());
        break;
    }
  }

  Future<void> pickAskAttachment({bool imagesOnly = false}) async {
    try {
      final file = await FilePickerPlatform.instance.pickFile(
        type: imagesOnly ? FileType.image : FileType.custom,
        allowedExtensions:
            imagesOnly ? null : MediaUploadHelper.attachmentAllowedExtensions,
      );
      if (file == null) return;
      final path = file.path;
      if (path != null && path.isNotEmpty) {
        final validationError = MediaUploadHelper.validatePickedFile(
          path: path,
          name: file.name,
          allowAudio: false,
        );
        if (validationError != null) {
          AppSnackbar.error(validationError);
          return;
        }
      }
      attachmentName.value = file.name;
      attachmentPath.value = path;
      AppSnackbar.info(
        AppLocales.ai.attachedFile.trParams({'name': file.name}),
      );
    } catch (e) {
      AppSnackbar.error(AppLocales.ai.filePickerFailed.tr);
    }
  }

  void clearAskAttachment() {
    attachmentName.value = null;
    attachmentPath.value = null;
  }

  // ===== Context picker (real atoms, not a placeholder) =====

  void openContextPicker() {
    askStage.value = 'source_results';
    loadContextAtoms();
  }

  Future<void> loadContextAtoms([String? query]) async {
    isLoadingContext.value = true;
    try {
      final result = await _home.getAtoms(search: query, limit: 30);
      contextAtoms.assignAll(result.records);
    } catch (e) {
      debugPrint('🤖 [AiController] loadContextAtoms error: $e');
    } finally {
      isLoadingContext.value = false;
    }
  }

  void setContextFilter(String filter) {
    contextFilter.value = filter;
  }

  void attachContextAtom(AtomModel atom) {
    contextAtom.value = atom;
    // One context at a time: a specific atom replaces any whole molecule.
    contextMolecule.value = null;
    AppSnackbar.success(
      AppLocales.ai.usingAsContext.trParams({'name': atom.title}),
    );
  }

  void clearContextAtom() {
    contextAtom.value = null;
  }

  /// Pins the WHOLE non-General Space as context for the chat.
  void attachContextMolecule(CategoryModel molecule) {
    if (molecule.isGeneral) {
      contextMolecule.value = null;
      currentMoleculeName.value = null;
      contextAtom.value = null;
      return;
    }
    contextMolecule.value = molecule;
    contextAtom.value = null;
    AppSnackbar.success(
      AppLocales.ai.usingMoleculeAsContext.trParams({'name': molecule.name}),
    );
  }

  void clearContextMolecule() {
    contextMolecule.value = null;
  }

  /// Atoms for the picker after applying the source filter chip.
  List<AtomModel> get filteredContextAtoms {
    final filter = (contextFilter.value ?? 'All').toLowerCase();
    if (filter == 'all') return contextAtoms;
    return contextAtoms
        .where((atom) => _matchesContextFilter(atom, filter))
        .toList();
  }

  bool _matchesContextFilter(AtomModel atom, String filter) {
    final source = atom.source.toLowerCase();
    switch (filter) {
      case 'meetings':
        return source == 'meeting' || source == 'asset';
      case 'links':
        return source == 'url';
      case 'notes':
        return source == 'note' || source == 'share';
      default:
        return true;
    }
  }

  void applyPromptSuggestion(String prompt) {
    askStage.value = 'landing';
    slashInput.setText(prompt);
  }

  void updateAskDraft(String value) {
    slashInput.handleTextChanged(value);
    final trimmedLeft = askDraft.value.trimLeft();
    if (trimmedLeft.startsWith('/') && trimmedLeft.contains(RegExp(r'\s'))) {
      forceShowSlashPalette.value = false;
    }
  }

  void selectAskSearchResult(String source, {String? suggestedPrompt}) {
    askSelectedSource.value = source;
    askStage.value = 'landing';
    if (suggestedPrompt != null) {
      applyPromptSuggestion(suggestedPrompt);
    }
  }

  void resetAskFlow() {
    askStage.value = 'landing';
    askSelectedSource.value = null;
    askSubmittedPrompt.value = null;
    askDraft.value = '';
    askActionTitle.value = 'Summary';
    askActionLines.clear();
    askActionData.value = null;
    clearAskAttachment();
  }

  Future<void> runAskAction(String label, {String? prompt}) async {
    if (!requireOnline()) return;
    final promptText = prompt?.trim() ?? '';
    final submittedText = askSubmittedPrompt.value?.trim() ?? '';
    final draftText = askDraft.value.trim();
    final inputText = slashInput.cleanText.trim();
    // Prefer what the assistant just said - actions operate on the answer.
    final lastReply = _lastAssistantContent();
    final sourceText = promptText.isNotEmpty
        ? promptText
        : lastReply.isNotEmpty
        ? lastReply
        : submittedText.isNotEmpty
        ? submittedText
        : draftText.isNotEmpty
        ? draftText
        : inputText;

    final categoryId = contextMolecule.value?.id;
    final atomId = contextAtom.value?.id;
    final hasNeuronOrAtomContext =
        (categoryId != null && categoryId.isNotEmpty) ||
        (atomId != null && atomId.isNotEmpty) ||
        (currentMoleculeName.value?.isNotEmpty ?? false);

    if (sourceText.isEmpty && !hasNeuronOrAtomContext) {
      AppSnackbar.warning(AppLocales.ai.addPromptFirst.tr);
      return;
    }

    askActionTitle.value = label;
    isRunningAskAction.value = true;
    askStage.value = 'prompt_result';
    scrollToBottom(force: true);

    final roomId = currentRoomId.value;
    final lower = label.trim().toLowerCase();

    try {
      late final ApiResponse<Map<String, dynamic>> response;
      if (lower == 'summary' ||
          label == AppLocales.ai.resultSummary.tr) {
        response = await _ai.summarize(
          sourceText,
          atomId: atomId,
          categoryId: categoryId,
          roomId: roomId,
          actionLabel: label,
        );
      } else if (lower == 'generate tasks' ||
          lower == 'tasks' ||
          label == AppLocales.ai.actionTasks.tr) {
        response = await _ai.generateTasks(
          sourceText,
          atomId: atomId,
          categoryId: categoryId,
          roomId: roomId,
          actionLabel: label,
        );
      } else if (lower == 'decisions' ||
          label == AppLocales.ai.resultDecisions.tr) {
        response = await _ai.extractDecisions(
          sourceText,
          atomId: atomId,
          categoryId: categoryId,
          roomId: roomId,
          actionLabel: label,
        );
      } else {
        response = await _ai.generateReport(
          sourceText,
          atomId: atomId,
          categoryId: categoryId,
          roomId: roomId,
          actionLabel: label,
        );
      }

      if (!response.success) {
        AppSnackbar.error(response.error ?? response.message);
        return;
      }

      final data = response.data ?? const <String, dynamic>{};
      final lines = _extractResultLines(data);
      final markdown = (data['markdown']?.toString().trim().isNotEmpty ?? false)
          ? data['markdown'].toString().trim()
          : (lines.isNotEmpty
                ? lines.join('\n\n')
                : AppLocales.ai.noStructuredResult.tr);

      final nowIso = AppDateTime.toUtcIso(DateTime.now())!;
      final userMsgId =
          data['user_message_id']?.toString() ??
          'cmd_user_${DateTime.now().millisecondsSinceEpoch}';
      final assistantMsgId =
          data['assistant_message_id']?.toString() ??
          'cmd_ai_${DateTime.now().millisecondsSinceEpoch}';

      messages.removeWhere((m) => m.id == 'welcome');
      messages.add(
        AiMessageModel(
          id: userMsgId,
          role: EChatRole.user.name,
          content: label,
          createdAt: nowIso,
        ),
      );
      messages.add(
        AiMessageModel(
          id: assistantMsgId,
          role: EChatRole.assistant.name,
          content: markdown,
          createdAt: nowIso,
        ),
      );

      // Result is now persisted in chat history - no need for a separate
      // ephemeral card below the thread.
      askActionData.value = null;
      askActionLines.clear();
      scrollToBottom(force: true);
    } catch (e) {
      AppSnackbar.error(AppLocales.ai.runFailed.tr);
    } finally {
      isRunningAskAction.value = false;
    }
  }

  void setRecordingStage(String value) {
    recordingStage.value = value;
  }

  void cycleRecordingStage() {
    switch (recordingStage.value) {
      case 'recording':
        pauseRecording();
        break;
      case 'paused':
        finishRecording();
        break;
      case 'processing':
        break;
      case 'complete':
        resetRecording();
        break;
      default:
        startRecording();
        break;
    }
  }

  // ============================================================
  // RECORDING SESSION (backend lifecycle)
  // ============================================================
  Future<void> startRecording() async {
    if (currentRecordingId.value != null) return;

    // Ask which language to transcribe before the mic goes live; dismissing
    // keeps the current selection.
    await showRecordingLanguageSheet();

    final result = await _recording.start(
      AppLocales.ai.title.tr,
      language: _speech.activeRecordingLanguage,
    );
    if (!result.success || result.data == null) {
      AppSnackbar.error(
        result.error ?? AppLocales.ai.aiStartRecordingFailed.tr,
      );
      return;
    }

    currentRecordingId.value = result.data!.id;
    currentRecordingAtomId.value = null;
    _recordingStartedAt = DateTime.now();
    currentRecordingSeconds.value = 0;
    _recordingSecondsTicker();

    await startListening();
    setRecordingStage('recording');
  }

  Future<void> pauseRecording() async {
    final id = currentRecordingId.value;
    if (id == null) return;

    await stopListening();
    _stopRecordingTicker();

    await _recording.updateRecording(
      id,
      status: 'paused',
      durationSecs: _elapsedSeconds(),
    );
    setRecordingStage('paused');
  }

  Future<void> resumeRecording() async {
    final id = currentRecordingId.value;
    if (id == null) return;

    await _recording.updateRecording(id, status: 'recording');
    _recordingStartedAt = DateTime.now().subtract(
      Duration(seconds: currentRecordingSeconds.value),
    );
    _recordingSecondsTicker();

    await startListening();
    setRecordingStage('recording');
  }

  Future<void> finishRecording() async {
    final id = currentRecordingId.value;
    if (id == null) return;

    await stopListening();
    _stopRecordingTicker();
    setRecordingStage('processing');

    final result = await _recording.finish(
      id,
      durationSecs: _elapsedSeconds(),
      language: _speech.activeRecordingLanguage,
    );
    if (result.success && result.data != null) {
      final atomId = result.data!.atomId;
      currentRecordingAtomId.value = atomId;
      currentRecordingId.value = null;
      setRecordingStage('complete');
      if (atomId != null && atomId.isNotEmpty) {
        // File it under a molecule (dismiss = leave uncategorized; failures
        // never block the finish).
        try {
          final picked = await showMoleculePickerSheet();
          if (picked != null && picked.isNotEmpty) {
            await _home.setCategory(atomId: atomId, categoryId: picked);
            await Get.find<CategoryService>().refresh();
          }
        } catch (_) {}
        AppSnackbar.success(AppLocales.ai.recordingSaved.tr);
        AppRoutes.toAtomDetail(atomId: atomId);
      }
    } else {
      AppSnackbar.error(result.error ?? AppLocales.ai.aiResponseFailed.tr);
      setRecordingStage('paused');
    }
  }

  void resetRecording() {
    currentRecordingId.value = null;
    currentRecordingAtomId.value = null;
    currentRecordingSeconds.value = 0;
    _recordingStartedAt = null;
    _stopRecordingTicker();
    setRecordingStage('idle');
  }

  void _recordingSecondsTicker() {
    _stopRecordingTicker();
    _recordingTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      currentRecordingSeconds.value = _elapsedSeconds();
    });
  }

  void _stopRecordingTicker() {
    _recordingTicker?.cancel();
    _recordingTicker = null;
  }

  int _elapsedSeconds() {
    final startedAt = _recordingStartedAt;
    if (startedAt == null) return currentRecordingSeconds.value;
    return DateTime.now().difference(startedAt).inSeconds.clamp(0, 1 << 31);
  }

  // ============================================================
  // LIVE SPEECH
  // ============================================================
  Future<void> toggleListening() async {
    if (_speech.isListenSessionActive) {
      await stopListening();
    } else {
      await startListening();
    }
  }

  Future<void> startListening() async {
    if (isProcessing.value || activeTtsMessageId.value != null) return;

    _textBeforeListen = slashInput.cleanText;
    _liveTextWorker?.dispose();
    _liveTextWorker = ever(_speech.liveText, _setInputText);

    final result = await _speech.startListening(seed: slashInput.cleanText);
    if (result == ESpeechListenResult.started) {
      recordingStage.value = 'recording';
      _dictationGuard.start();
      _voiceLevelWorker?.dispose();
      _voiceLevelWorker = ever<double>(_speech.voiceLevel, (level) {
        if (level > 0.12) _dictationGuard.noteSpeechActivity();
      });
      return;
    }

    _dictationGuard.stop();
    _liveTextWorker?.dispose();
    _liveTextWorker = null;
    _voiceLevelWorker?.dispose();
    _voiceLevelWorker = null;

    switch (result) {
      case ESpeechListenResult.disconnected:
      case ESpeechListenResult.capturedOffline:
        AppSnackbar.error(AppLocales.ai.aiTranscriptionFailed.tr);
      case ESpeechListenResult.permissionDenied:
        await _permissions.promptMicrophoneSettings();
      case ESpeechListenResult.failed:
        AppSnackbar.error(AppLocales.ai.aiStartRecordingFailed.tr);
      case ESpeechListenResult.alreadyListening:
      case ESpeechListenResult.started:
      case ESpeechListenResult.cancelled:
        break;
    }
  }

  Future<void> stopListening() async {
    _dictationGuard.stop();
    final stopFuture = _speech.stopListening(finalPhraseGrace: Duration.zero);
    _liveTextWorker?.dispose();
    _liveTextWorker = null;
    _voiceLevelWorker?.dispose();
    _voiceLevelWorker = null;
    if (isMeetingWorkspace) {
      if (recordingStage.value == 'recording') {
        recordingStage.value = 'paused';
      }
    } else {
      recordingStage.value = 'idle';
    }
    await stopFuture;
  }

  Future<void> cancelListening() async {
    _dictationGuard.stop();
    _liveTextWorker?.dispose();
    _liveTextWorker = null;
    _voiceLevelWorker?.dispose();
    _voiceLevelWorker = null;
    _setInputText(_textBeforeListen);
    recordingStage.value = 'idle';
    await _speech.cancelListening();
  }

  void _handleDictationAutoStop(String reason) {
    if (_isDisposed) return;
    unawaited(stopListening());
    if (reason == 'max_duration') {
      AppSnackbar.info(AppLocales.ai.voiceMaxDurationReached.tr);
    }
  }

  void _setInputText(String text) {
    _dictationGuard.noteSpeechActivity();
    slashInput.setText(text);
  }

  // ============================================================
  // TEXT-TO-SPEECH
  // ============================================================
  Future<void> speakMessage(AiMessageModel msg) async {
    if (activeTtsMessageId.value == msg.id && _speech.isPlaying.value) {
      await stopSpeaking();
      return;
    }

    await stopSpeaking();

    final audioUrl = msg.audioUrl;
    if (audioUrl != null) {
      activeTtsMessageId.value = msg.id;
      try {
        await _speech.playUrl(audioUrl);
      } catch (e) {
        debugPrint('🤖 [AiController] Error playing TTS: $e');
        AppSnackbar.error(AppLocales.ai.aiTtsFailed.tr);
        activeTtsMessageId.value = null;
      }
      return;
    }

    if (msg.content.trim().isEmpty) {
      AppSnackbar.error(AppLocales.ai.aiTtsEmpty.tr);
      return;
    }

    activeTtsMessageId.value = msg.id;
    isTtsLoading.value = true;

    try {
      final response = await _speech.textToSpeech(msg.id);
      if (!response.success) {
        AppSnackbar.error(response.error ?? response.message);
        activeTtsMessageId.value = null;
        isTtsLoading.value = false;
        return;
      }

      if (activeTtsMessageId.value != msg.id) {
        isTtsLoading.value = false;
        return;
      }

      if (response.message.isNotEmpty) {
        AppSnackbar.info(response.message);
      }
    } catch (e) {
      debugPrint('🤖 [AiController] Error queueing TTS: $e');
      AppSnackbar.error(AppLocales.ai.aiTtsFailed.tr);
      activeTtsMessageId.value = null;
      isTtsLoading.value = false;
    }
  }

  Future<void> stopSpeaking() async {
    await _speech.stopPlayback();
    isTtsLoading.value = false;
    activeTtsMessageId.value = null;
  }

  List<String> _extractResultLines(Map<String, dynamic> data) {
    final lines = <String>[];
    _collectStrings(data, lines);
    return lines
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .take(6)
        .toList();
  }

  void _collectStrings(dynamic value, List<String> output) {
    if (value == null) return;
    if (value is String) {
      output.add(value);
      return;
    }
    if (value is num || value is bool) {
      output.add(value.toString());
      return;
    }
    if (value is List) {
      for (final item in value) {
        _collectStrings(item, output);
      }
      return;
    }
    if (value is Map) {
      for (final entry in value.entries) {
        if (entry.value is String) {
          output.add(entry.value.toString());
        } else {
          _collectStrings(entry.value, output);
        }
      }
    }
  }
}
