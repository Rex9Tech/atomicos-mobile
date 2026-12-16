// lib/modules/home/widgets/voice_command_sheet.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/modules/ai/components/voice_level_bars.dart';
import 'package:atomicos_mobile/modules/ai/services/ai.service.dart';
import 'package:atomicos_mobile/routes/app.routes.dart';
import 'package:atomicos_mobile/services/services.dart';

/// Pure trigger parser for hands-free Global Voice Command execution.
class VoiceCommandParser {
  const VoiceCommandParser._();

  static final RegExp _triggerRegex = RegExp(
    r'[\s,]*\b(?:atom(?:ic)?(?:\s+os)?\s+go)\b[.!?\s]*$',
    caseSensitive: false,
  );

  static bool containsExecuteTrigger(String text) =>
      _triggerRegex.hasMatch(text.trim());

  static String stripExecuteTrigger(String text) =>
      text.replaceFirst(_triggerRegex, '').replaceAll(RegExp(r'\s+'), ' ').trim();
}

Future<void> showVoiceCommandSheet(BuildContext context) {
  return Get.bottomSheet<void>(
    const VoiceCommandSheet(),
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    isDismissible: true,
  );
}

/// Floating neumorphic hands-free Voice Command sheet opened via long-press on
/// the Home AI Brain FAB or from the Speed Dial.
///
/// Auto-executes after [silenceDelay] of silence once speech is captured, or
/// immediately when the user says `"Atom go"`. Also lets the user tap `Go`
/// or `Cancel` at any time.
class VoiceCommandSheet extends StatefulWidget {
  const VoiceCommandSheet({
    super.key,
    this.silenceDelay = const Duration(seconds: 3),
    this.maxIdleDuration = const Duration(seconds: 45),
    this.speechService,
    this.aiService,
    this.onExecuteCommand,
  });

  final Duration silenceDelay;
  final Duration maxIdleDuration;
  final SpeechService? speechService;
  final AiService? aiService;
  final Future<void> Function(VoiceCommandResult)? onExecuteCommand;

  @override
  State<VoiceCommandSheet> createState() => _VoiceCommandSheetState();
}

class _VoiceCommandSheetState extends State<VoiceCommandSheet> {
  SpeechService? get _speech =>
      widget.speechService ??
      (Get.isRegistered<SpeechService>() ? Get.find<SpeechService>() : null);
  AiService? get _ai =>
      widget.aiService ??
      (Get.isRegistered<AiService>() ? Get.find<AiService>() : null);
  PermissionService? get _permissions => Get.isRegistered<PermissionService>()
      ? Get.find<PermissionService>()
      : null;

  Worker? _textWorker;
  Timer? _elapsedTimer;
  Timer? _silenceTimer;
  Timer? _idleTimer;

  String _transcript = '';
  int _elapsedSeconds = 0;
  bool _executing = false;
  bool _closed = false;
  String? _statusOverride;

  @override
  void initState() {
    super.initState();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _closed) return;
      setState(() => _elapsedSeconds++);
    });
    _idleTimer = Timer(widget.maxIdleDuration, _handleIdleTimeout);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startCapture());
  }

  @override
  void dispose() {
    _closed = true;
    _cancelTimers();
    _textWorker?.dispose();
    final speech = _speech;
    if (speech != null && speech.isListenSessionActive) {
      unawaited(speech.stopListening());
    }
    super.dispose();
  }

  void _cancelTimers() {
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
    _silenceTimer?.cancel();
    _silenceTimer = null;
    _idleTimer?.cancel();
    _idleTimer = null;
  }

  Future<void> _startCapture() async {
    final speech = _speech;
    if (!mounted || _closed || speech == null) return;

    _textWorker?.dispose();
    _textWorker = ever<String>(speech.liveText, _onTranscriptUpdate);

    final result = await speech.startListening(seed: '');
    if (!mounted || _closed) return;

    if (result == ESpeechListenResult.started) {
      return;
    }

    switch (result) {
      case ESpeechListenResult.disconnected:
      case ESpeechListenResult.capturedOffline:
        AppSnackbar.error(AppLocales.ai.aiTranscriptionFailed.tr);
        _closeSheet();
      case ESpeechListenResult.permissionDenied:
        _closeSheet();
        await _permissions?.promptMicrophoneSettings();
      case ESpeechListenResult.failed:
        AppSnackbar.error(AppLocales.ai.aiStartRecordingFailed.tr);
        _closeSheet();
      case ESpeechListenResult.alreadyListening:
      case ESpeechListenResult.started:
        break;
    }
  }

  void _onTranscriptUpdate(String raw) {
    if (!mounted || _closed || _executing) return;

    if (VoiceCommandParser.containsExecuteTrigger(raw)) {
      final clean = VoiceCommandParser.stripExecuteTrigger(raw);
      setState(() => _transcript = clean);
      if (clean.isNotEmpty) {
        unawaited(_execute());
      } else {
        unawaited(_cancel());
      }
      return;
    }

    final trimmed = raw.trim();
    setState(() => _transcript = raw);
    if (trimmed.isEmpty) return;

    _idleTimer?.cancel();
    _idleTimer = null;
    _silenceTimer?.cancel();
    _silenceTimer = Timer(widget.silenceDelay, () {
      if (mounted && !_closed && !_executing && _transcript.trim().isNotEmpty) {
        unawaited(_execute());
      }
    });
  }

  void _handleIdleTimeout() {
    if (!mounted || _closed || _executing) return;
    if (_transcript.trim().isEmpty) {
      unawaited(_cancel());
    }
  }

  Future<void> _cancel() async {
    if (_closed) return;
    _cancelTimers();
    _textWorker?.dispose();
    _textWorker = null;
    await _speech?.stopListening();
    if (mounted) _closeSheet();
  }

  Future<void> _execute() async {
    if (_executing || _closed) return;
    final clean = VoiceCommandParser.stripExecuteTrigger(_transcript);
    if (clean.isEmpty) return;

    _executing = true;
    _cancelTimers();
    _textWorker?.dispose();
    _textWorker = null;

    if (mounted) {
      setState(() {
        _transcript = clean;
        _statusOverride = AppLocales.ai.voiceCommandUnderstanding.tr;
      });
    }

    await _speech?.stopListening();

    final result = await (_ai?.routeVoiceCommand(clean) ??
        Future.value(VoiceCommandResult(action: AiVoiceCommandAction.ask, prompt: clean)));

    if (!mounted || _closed) return;

    if (result.isNavigation && (result.label ?? '').isNotEmpty) {
      setState(() => _statusOverride = result.label);
      await Future.delayed(const Duration(milliseconds: 380));
      if (!mounted || _closed) return;
    }

    if (widget.onExecuteCommand != null) {
      await widget.onExecuteCommand!(result);
      return;
    }

    _closeSheet();
    _dispatchNavigation(result);
  }

  void _dispatchNavigation(VoiceCommandResult result) {
    switch (result.action) {
      case AiVoiceCommandAction.startRecording:
        AppRoutes.toLiveActivity();
      case AiVoiceCommandAction.openReminders:
        AppRoutes.toAgenda(initialTab: 'reminders');
      case AiVoiceCommandAction.openContacts:
        AppRoutes.toAgenda(initialTab: 'people');
      case AiVoiceCommandAction.openSearch:
        AppRoutes.toSearch();
      case AiVoiceCommandAction.openSpace:
        final targetId = result.targetId ?? '';
        if (targetId.isNotEmpty) {
          AppRoutes.toMolecule(moleculeId: targetId);
        } else if (result.route != null) {
          unawaited(AppRoutes.handleDeepLink(result.route));
        }
      case AiVoiceCommandAction.openContact:
        AppRoutes.toAgenda(initialTab: 'people', contactId: result.targetId);
      case AiVoiceCommandAction.openAtom:
        final atomId = result.targetId ?? '';
        if (atomId.isNotEmpty) {
          AppRoutes.toAtomDetail(atomId: atomId);
        } else if (result.route != null) {
          unawaited(AppRoutes.handleDeepLink(result.route));
        }
      default:
        AppRoutes.toAi(
          mode: 'ask',
          initialPrompt: result.prompt,
          autoSend: true,
          profileKey: result.profileKey,
        );
    }
  }

  void _closeSheet() {
    if (_closed) return;
    _closed = true;
    if (Get.isBottomSheetOpen == true) {
      Get.back<void>();
    }
  }

  String _formatElapsed(int seconds) {
    final m = seconds ~/ 60;
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final cleanDraft = _transcript.trim();
    final canGo = cleanDraft.isNotEmpty && !_executing;
    final statusLabel =
        _statusOverride ?? AppLocales.ai.voiceCommandListening.tr;
    final speech = _speech;

    return AppBottomSheet(
      padding: EdgeInsets.fromLTRB(
        Design.spacing.lg,
        Design.spacing.sm,
        Design.spacing.lg,
        Design.spacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppNeumoSurface(
                circle: true,
                soft: true,
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(4),
                color: colors.neumoTinted,
                child: ClipOval(
                  child: Image.asset(
                    Design.media.mascotHero,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      Design.icons.mic,
                      size: 20,
                      color: colors.primary,
                    ),
                  ),
                ),
              ),
              SizedBox(width: Design.spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocales.home.voiceCommand.tr,
                      style: context.typo.headline4.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.typo.caption.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              AppNeumoSurface(
                depth: ENeumoDepth.inset,
                radius: 999,
                padding: EdgeInsets.symmetric(
                  horizontal: Design.spacing.sm + 2,
                  vertical: Design.spacing.xs,
                ),
                child: Text(
                  _formatElapsed(_elapsedSeconds),
                  style: context.typo.caption.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: Design.spacing.md),
          if (speech != null)
            Obx(
              () => VoiceLevelBars(
                level: _executing ? 0.15 : speech.voiceLevel.value,
                barCount: 22,
                framed: true,
                height: 30,
              ),
            )
          else
            const VoiceLevelBars(
              level: 0.0,
              barCount: 22,
              framed: true,
              height: 30,
            ),
          SizedBox(height: Design.spacing.md),
          AppNeumoSurface(
            depth: ENeumoDepth.inset,
            radius: Design.spacing.radiusLarge,
            padding: EdgeInsets.all(Design.spacing.md),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 68, maxHeight: 132),
              child: SingleChildScrollView(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    cleanDraft.isNotEmpty
                        ? cleanDraft
                        : AppLocales.ai.voiceCommandPlaceholder.tr,
                    style: context.typo.bodyMedium.copyWith(
                      color: cleanDraft.isNotEmpty
                          ? colors.textPrimary
                          : colors.textMuted,
                      height: 1.45,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: Design.spacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  Design.icons.info,
                  size: 14,
                  color: colors.textMuted,
                ),
              ),
              SizedBox(width: Design.spacing.xs),
              Expanded(
                child: Text(
                  AppLocales.ai.voiceCommandHint.tr,
                  style: context.typo.caption.copyWith(
                    color: colors.textMuted,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: Design.spacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AppButton(
                type: EButtonType.text,
                color: colors.textSecondary,
                onPressed: _cancel,
                text: AppLocales.common.cancel.tr,
              ),
              SizedBox(width: Design.spacing.sm),
              AppButton(
                type: EButtonType.primary,
                icon: Design.icons.arrowForward,
                onPressed: canGo ? _execute : null,
                text: AppLocales.ai.voiceCommandGo.tr,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
