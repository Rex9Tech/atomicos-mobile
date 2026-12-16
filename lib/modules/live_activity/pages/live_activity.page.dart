import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/config/config.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';

import '../controllers/live_activity.controller.dart';

/// Live recording sheet - matches the AtomicOS morphism design:
/// header (logo + close), frosted sheet with the live transcript, and a
/// floating glass recording bar.
class LiveActivityPage extends StatefulWidget {
  const LiveActivityPage({super.key});

  @override
  State<LiveActivityPage> createState() => _LiveActivityPageState();
}

class _LiveActivityPageState extends State<LiveActivityPage> {
  // Owned by this page instance (not GetX route bindings) so a quick
  // finish -> start-next-meeting cannot dispose the new session's controller
  // during late route cleanup.
  late final LiveActivityController controller = LiveActivityController()
    ..onInit()
    ..onReady();

  @override
  void dispose() {
    controller.onClose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Obx(() {
      final hasSession =
          controller.isRecording.value ||
          (controller.recordingId.value ?? '').isNotEmpty;
      return AppPage(
        backgroundColor: colors.background,
        padding: EdgeInsets.zero,
        onBackPressed: controller.isFinishing.value || hasSession
            ? () => _confirmDiscard(context)
            : null,
        child: Builder(
          builder: (pageContext) => Obx(() {
            final keyboardOpen = AppKeyboardInset.isOpen(pageContext);
            final hideBarForNotes =
                keyboardOpen && controller.notesExpanded.value;
            return Column(
              children: [
                _buildHeader(pageContext),
                Expanded(child: _buildSheet(pageContext)),
                if (!hideBarForNotes)
                  _buildRecordingBar(pageContext)
                else
                  SizedBox(height: Design.spacing.md),
              ],
            );
          }),
        ),
      );
    });
  }

  /// Guards the close button / system Back so the user can exit and discard
  /// the recording without creating an atom.
  Future<void> _confirmDiscard(BuildContext context) async {
    if (controller.isFinishing.value) return;

    final hasSession =
        controller.isRecording.value ||
        (controller.recordingId.value ?? '').isNotEmpty;
    if (!hasSession) {
      Get.back();
      return;
    }

    final confirmed = await AppDialog.confirm(
      context: context,
      title: AppLocales.recording.discardTitle.tr,
      message: AppLocales.recording.discardMessage.tr,
      confirmLabel: AppLocales.recording.discardConfirm.tr,
      confirmColor: context.colors.error,
      cancelColor: context.colors.textSecondary,
      destructive: true,
    );
    if (confirmed) {
      await controller.discardRecording();
    }
  }

  /// Guards End while a session is live - confirms before turning the
  /// recording into an atom.
  Future<void> _confirmFinish(BuildContext context) async {
    if (controller.isFinishing.value) return;

    final hasSession =
        controller.isRecording.value ||
        (controller.recordingId.value ?? '').isNotEmpty;
    if (!hasSession) {
      Get.back();
      return;
    }

    final confirmed = await AppDialog.confirm(
      context: context,
      title: AppLocales.recording.endTitle.tr,
      message: AppLocales.recording.endMessage.tr,
      confirmLabel: AppLocales.recording.endConfirm.tr,
      confirmColor: context.colors.error,
      cancelColor: context.colors.textSecondary,
      destructive: true,
    );
    if (confirmed) {
      await controller.finishRecording();
    }
  }

  Widget _buildHeader(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Design.spacing.screenPadding,
        Design.spacing.md,
        Design.spacing.screenPadding,
        Design.spacing.sm,
      ),
      child: Row(
        children: [
          Container(
            height: 32,
            width: 32,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Design.icons.atomAdd,
              size: Design.spacing.iconSmall,
              color: colors.primary,
            ),
          ),
          SizedBox(width: Design.spacing.sm),
          Text(
            AppConfig.appName,
            style: context.typo.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          _GlassRoundButton(
            icon: controller.captionsVisible.value
                ? Design.icons.captionsActive
                : Design.icons.captions,
            iconColor: controller.captionsVisible.value ? colors.primary : null,
            semanticLabel: AppLocales.recording.captionsTurnOn.tr,
            onTap: () => controller.toggleCaptions(),
          ),
          SizedBox(width: Design.spacing.xs),
          _GlassRoundButton(
            icon: Design.icons.close,
            semanticLabel: AppLocales.recording.discardConfirm.tr,
            onTap: () => _confirmDiscard(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSheet(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: Design.spacing.screenPadding),
      child: AppGlassCard(
        padding: EdgeInsets.all(Design.spacing.lg),
        radius: Design.spacing.radiusXLarge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Design.icons.mic,
                  size: Design.spacing.iconSmall,
                  color: colors.textSecondary,
                ),
                SizedBox(width: Design.spacing.xs),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          AppLocales.recording.liveMeeting.tr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.typo.labelMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      SizedBox(width: Design.spacing.sm),
                      Flexible(
                        child: Text(
                          controller.isRecording.value
                              ? AppLocales.recording.statusRecording.tr
                              : AppLocales.recording.statusPaused.tr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.typo.bodySmall.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: Design.spacing.xs),
                Obx(
                  () => AppNeumoPressable(
                    onTap: () => showRecordingLanguageSheet(
                      title: AppLocales.recording.languageTitle.tr,
                      subtitle: AppLocales.recording.languageSub.tr,
                    ),
                    soft: true,
                    radius: 999,
                    padding: EdgeInsets.symmetric(
                      horizontal: Design.spacing.sm + 2,
                      vertical: Design.spacing.xs,
                    ),
                    child: Text(
                      controller.activeLanguageLabel,
                      style: context.typo.caption.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: Design.spacing.xs),
                _LiveBadge(active: controller.isTranscriptLive.value),
              ],
            ),
            if (controller.isReconnectingCaptions.value ||
                (!controller.recordingTipDismissed.value &&
                    controller.isRecording.value)) ...[
              SizedBox(height: Design.spacing.sm),
              _RecordingStatusStrip(
                reconnecting: controller.isReconnectingCaptions.value,
                onDismiss: controller.dismissRecordingTip,
              ),
            ],
            SizedBox(height: Design.spacing.md),
            Expanded(
              child: controller.captionsVisible.value
                  ? _LiveTranscriptPanel(controller: controller)
                  : _CaptionsOffPanel(
                      onEnable: () => controller.toggleCaptions(),
                    ),
            ),
            SizedBox(height: Design.spacing.md),
            _buildNotesDrawer(context),
          ],
        ),
      ),
    );
  }

  /// Collapsible live notes + attachments section so the live transcript keeps
  /// full breathing room until the user chooses to jot a note or attach a file.
  Widget _buildNotesDrawer(BuildContext context) {
    final colors = context.colors;
    final expanded = controller.notesExpanded.value;
    final attachmentCount = controller.attachments.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: controller.toggleNotesExpanded,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: Design.spacing.xs),
                  child: Row(
                    children: [
                      Icon(
                        Design.icons.note,
                        size: Design.spacing.iconSmall,
                        color: expanded ? colors.primary : colors.textMuted,
                      ),
                      SizedBox(width: Design.spacing.xs),
                      Text(
                        AppLocales.atom.note.tr,
                        style: context.typo.labelMedium.copyWith(
                          color: expanded
                              ? colors.textPrimary
                              : colors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: controller.noteController,
                        builder: (_, value, _) {
                          if (value.text.trim().isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: EdgeInsets.only(left: Design.spacing.xs),
                            child: Container(
                              width: Design.spacing.sm,
                              height: Design.spacing.sm,
                              decoration: BoxDecoration(
                                color: colors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          );
                        },
                      ),
                      if (attachmentCount > 0) ...[
                        SizedBox(width: Design.spacing.xs),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: Design.spacing.xs,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$attachmentCount',
                            style: context.typo.caption.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                      SizedBox(width: Design.spacing.xs),
                      AnimatedRotation(
                        turns: expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          Design.icons.chevronDown,
                          size: Design.spacing.iconSmall,
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (expanded && AppKeyboardInset.isOpen(context)) ...[
              AppNeumoPressable(
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                soft: true,
                radius: 999,
                height: 44,
                padding: EdgeInsets.symmetric(horizontal: Design.spacing.md),
                semanticLabel: AppLocales.common.ok.tr,
                child: Center(
                  child: Text(
                    AppLocales.common.ok.tr,
                    style: context.typo.caption.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              SizedBox(width: Design.spacing.xs),
            ],
            AppNeumoPressable(
              onTap: () {
                if (!controller.notesExpanded.value) {
                  controller.notesExpanded.value = true;
                }
                controller.pickAttachment();
              },
              circle: true,
              soft: true,
              width: 44,
              height: 44,
              padding: EdgeInsets.zero,
              semanticLabel: AppLocales.ai.attachments.tr,
              child: Icon(
                Design.icons.attachment,
                size: Design.spacing.iconSmall,
                color: colors.primary,
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: expanded
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: Design.spacing.xs),
                    AppInputField(
                      hint: AppLocales.recording.noteFieldHint.tr,
                      controller: controller.noteController,
                      minLines: 3,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    Padding(
                      padding: EdgeInsets.only(top: Design.spacing.xs),
                      child: Text(
                        AppLocales.recording.noteSeparateHint.tr,
                        style: context.typo.caption.copyWith(
                          color: colors.textMuted,
                          height: 1.3,
                        ),
                      ),
                    ),
                    if (controller.attachments.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.only(top: Design.spacing.xs),
                        child: Wrap(
                          spacing: Design.spacing.xs,
                          runSpacing: Design.spacing.xs,
                          children: [
                            for (final attachment in controller.attachments)
                              _AttachmentChip(
                                label: attachment.name,
                                onRemove: () =>
                                    controller.removeAttachment(attachment),
                              ),
                          ],
                        ),
                      ),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Widget _buildRecordingBar(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Design.spacing.screenPadding,
        Design.spacing.md,
        Design.spacing.screenPadding,
        Design.spacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      child: AppGlassCard(
        padding: EdgeInsets.symmetric(
          horizontal: Design.spacing.md,
          vertical: Design.spacing.sm,
        ),
        radius: 999,
        child: Row(
          children: [
            _PulsingRecordDot(active: controller.isRecording.value),
            SizedBox(width: Design.spacing.xs),
            Text(
              controller.formattedElapsed,
              style: context.typo.caption.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            SizedBox(width: Design.spacing.md),
            Expanded(child: _WaveformBar(active: controller.isRecording.value)),
            SizedBox(width: Design.spacing.md),
            _GlassRoundButton(
              icon: controller.isRecording.value
                  ? Design.icons.pause
                  : Design.icons.play,
              semanticLabel: controller.isRecording.value
                  ? AppLocales.audio.pause.tr
                  : AppLocales.audio.play.tr,
              onTap: controller.toggleRecording,
            ),
            SizedBox(width: Design.spacing.sm),
            _EndPill(
              loading: controller.isFinishing.value,
              onTap: () => _confirmFinish(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// Scrollable panel that streams the live transcript and keeps the newest
/// text in view as it arrives.
class _LiveTranscriptPanel extends StatefulWidget {
  const _LiveTranscriptPanel({required this.controller});

  final LiveActivityController controller;

  @override
  State<_LiveTranscriptPanel> createState() => _LiveTranscriptPanelState();
}

class _LiveTranscriptPanelState extends State<_LiveTranscriptPanel> {
  final ScrollController _scroll = ScrollController();
  Worker? _transcriptWorker;
  bool _isNearBottom = true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScrollChanged);
    _transcriptWorker = ever<String>(
      widget.controller.liveTranscript,
      (_) => _scrollToLatest(),
    );
  }

  void _onScrollChanged() {
    if (!_scroll.hasClients) return;
    final atBottom =
        (_scroll.position.maxScrollExtent - _scroll.position.pixels) <= 48;
    if (atBottom != _isNearBottom && mounted) {
      setState(() => _isNearBottom = atBottom);
    }
  }

  void _scrollToLatest({bool force = false}) {
    if (!force && !_isNearBottom) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
        );
        if (force && !_isNearBottom && mounted) {
          setState(() => _isNearBottom = true);
        }
      }
    });
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScrollChanged);
    _transcriptWorker?.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // The transcript streams into a well sunk into the sheet, so the text
    // reads as content the sheet holds rather than another card on top of it.
    return AppNeumoSurface(
      depth: ENeumoDepth.inset,
      width: double.infinity,
      padding: EdgeInsets.all(Design.spacing.md),
      child: Obx(() {
        final text = widget.controller.liveTranscript.value.trim();
        final notice = widget.controller.transcriptNotice.value?.trim();
        final showJumpToLive = !_isNearBottom && text.isNotEmpty;

        return Stack(
          children: [
            AppScrollView(
              controller: _scroll,
              padding: EdgeInsets.only(bottom: Design.spacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (notice != null && notice.isNotEmpty && text.isNotEmpty) ...[
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: Design.spacing.sm,
                        vertical: Design.spacing.xs + 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.warning.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(
                          Design.spacing.radiusMedium,
                        ),
                        border: Border.all(
                          color: colors.warning.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Design.icons.warning,
                            size: 14,
                            color: colors.warning,
                          ),
                          SizedBox(width: Design.spacing.xs),
                          Expanded(
                            child: Text(
                              notice,
                              style: context.typo.caption.copyWith(
                                color: colors.textSecondary,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: Design.spacing.sm),
                  ],
                  if (text.isEmpty)
                    Text(
                      notice?.isNotEmpty == true
                          ? notice!
                          : AppLocales.recording.transcriptPlaceholder.tr,
                      style: context.typo.bodyMedium.copyWith(
                        color: colors.textMuted,
                        height: 1.5,
                      ),
                    )
                  else
                    Text(
                      text,
                      style: context.typo.bodyMedium.copyWith(
                        color: colors.textPrimary,
                        height: 1.5,
                      ),
                    ),
                ],
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                ignoring: !showJumpToLive,
                child: AnimatedOpacity(
                  opacity: showJumpToLive ? 1.0 : 0.0,
                  duration: Design.timers.short,
                  curve: Curves.easeOutCubic,
                  child: AnimatedScale(
                    scale: showJumpToLive ? 1.0 : 0.95,
                    duration: Design.timers.short,
                    curve: Curves.easeOutCubic,
                    child: AppNeumoPressable(
                      onTap: () => _scrollToLatest(force: true),
                      circle: true,
                      soft: true,
                      width: 44,
                      height: 44,
                      padding: EdgeInsets.zero,
                      child: Icon(
                        Design.icons.chevronDown,
                        size: 20,
                        color: colors.primary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

/// Placeholder shown in place of the live transcript when captions are off -
/// keeps the sheet's shape and offers a clear way to turn captions on.
class _CaptionsOffPanel extends StatelessWidget {
  const _CaptionsOffPanel({required this.onEnable});

  final VoidCallback onEnable;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoSurface(
      depth: ENeumoDepth.inset,
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.lg,
        vertical: Design.spacing.xl,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => AppScrollView(
          physics: const ClampingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight.isFinite
                  ? constraints.maxHeight
                  : 0,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 270),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colors.primary.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Icon(
                        Design.icons.captions,
                        size: 22,
                        color: colors.primary,
                      ),
                    ),
                    SizedBox(height: Design.spacing.md),
                    Text(
                      AppLocales.recording.captionsOff.tr,
                      textAlign: TextAlign.center,
                      style: context.typo.bodyMedium.copyWith(
                        color: colors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    SizedBox(height: Design.spacing.lg),
                    AppButton(
                      icon: Design.icons.captionsActive,
                      text: AppLocales.recording.captionsTurnOn.tr,
                      onPressed: onEnable,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small pill that shows whether the live transcript is streaming.
class _LiveBadge extends StatelessWidget {
  const _LiveBadge({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = active ? colors.primary : colors.textMuted;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: Design.spacing.sm, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 6,
            width: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            active
                ? AppLocales.recording.badgeLive.tr
                : AppLocales.recording.badgeOff.tr,
            style: context.typo.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassRoundButton extends StatelessWidget {
  const _GlassRoundButton({
    required this.icon,
    required this.onTap,
    this.iconColor,
    this.semanticLabel,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color? iconColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoPressable(
      onTap: onTap,
      circle: true,
      soft: true,
      width: 44,
      height: 44,
      padding: EdgeInsets.zero,
      semanticLabel: semanticLabel,
      child: Icon(
        icon,
        size: Design.spacing.iconSmall,
        color: iconColor ?? colors.textSecondary,
      ),
    );
  }
}

class _EndPill extends StatefulWidget {
  const _EndPill({required this.onTap, this.loading = false});

  final VoidCallback onTap;
  final bool loading;

  @override
  State<_EndPill> createState() => _EndPillState();
}

class _EndPillState extends State<_EndPill> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return GestureDetector(
      onTap: widget.loading
          ? null
          : () {
              HapticFeedback.mediumImpact();
              widget.onTap();
            },
      onTapDown: widget.loading ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.loading ? null : (_) => setState(() => _pressed = false),
      onTapCancel: widget.loading ? null : () => setState(() => _pressed = false),
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: Design.timers.short,
        curve: Curves.easeOutCubic,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.md,
            vertical: Design.spacing.sm,
          ),
          decoration: BoxDecoration(
            color: colors.error,
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: widget.loading
              ? AppLoading(
                  size: LoadingSize.small,
                  color: colors.onError,
                  strokeWidth: 2,
                )
              : Text(
                  AppLocales.recording.end.tr,
                  style: context.typo.labelMedium.copyWith(
                    color: colors.onError,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }
}

class _PulsingRecordDot extends StatefulWidget {
  const _PulsingRecordDot({required this.active});

  final bool active;

  @override
  State<_PulsingRecordDot> createState() => _PulsingRecordDotState();
}

class _PulsingRecordDotState extends State<_PulsingRecordDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _PulsingRecordDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.active && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (!widget.active) {
      return Container(
        height: 8,
        width: 8,
        decoration: BoxDecoration(
          color: colors.textMuted,
          shape: BoxShape.circle,
        ),
      );
    }

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final alpha = 0.45 + (_pulse.value * 0.55);
        return Container(
          height: 8,
          width: 8,
          decoration: BoxDecoration(
            color: colors.error.withValues(alpha: alpha),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: colors.error.withValues(alpha: 0.35 * _pulse.value),
                blurRadius: 6,
                spreadRadius: 1,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WaveformBar extends StatefulWidget {
  const _WaveformBar({this.active = false});

  final bool active;

  @override
  State<_WaveformBar> createState() => _WaveformBarState();
}

class _WaveformBarState extends State<_WaveformBar>
    with SingleTickerProviderStateMixin {
  static const _baseHeights = <double>[
    10,
    16,
    22,
    14,
    26,
    24,
    18,
    16,
    22,
    14,
    12,
    8,
  ];

  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _wave.repeat();
  }

  @override
  void didUpdateWidget(covariant _WaveformBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_wave.isAnimating) {
      _wave.repeat();
    } else if (!widget.active && _wave.isAnimating) {
      _wave.stop();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SizedBox(
      height: 26,
      child: AnimatedBuilder(
        animation: _wave,
        builder: (context, _) {
          final phase = _wave.value * 2 * math.pi;
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(_baseHeights.length, (i) {
              final base = _baseHeights[i];
              final height = widget.active
                  ? (6 +
                          ((base - 6) *
                              (0.55 + 0.45 * math.sin(phase + i * 0.65))))
                      .clamp(6.0, 26.0)
                  : (base * 0.45).clamp(5.0, 14.0);
              return Container(
                width: 4,
                height: height,
                decoration: BoxDecoration(
                  color: widget.active
                      ? colors.primary
                      : colors.textMuted.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(999),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

/// A file staged on the recording sheet - name plus remove. Uploaded and
/// attached to the atom when the recording finishes.
class _AttachmentChip extends StatelessWidget {
  const _AttachmentChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      constraints: const BoxConstraints(maxWidth: 240),
      padding: EdgeInsets.symmetric(horizontal: Design.spacing.sm, vertical: 6),
      decoration: BoxDecoration(
        color: colors.neumo,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.primary.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Design.icons.attachment, size: 14, color: colors.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.typo.caption.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onRemove,
            child: Icon(Design.icons.close, size: 14, color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}

/// Compact hairline status banner inside the live recording sheet: surfaces
/// transparent live-caption recovery or background recording guidance without
/// crowding the transcript area.
class _RecordingStatusStrip extends StatelessWidget {
  const _RecordingStatusStrip({
    required this.reconnecting,
    required this.onDismiss,
  });

  final bool reconnecting;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = reconnecting ? colors.warning : colors.primary;
    final message = reconnecting
        ? AppLocales.recording.captionsReconnecting.tr
        : AppLocales.recording.backgroundTip.tr;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.sm + 2,
        vertical: Design.spacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(Design.spacing.radiusMedium),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Design.icons.info,
            size: Design.spacing.iconSmall,
            color: accent,
          ),
          SizedBox(width: Design.spacing.xs),
          Expanded(
            child: Text(
              message,
              style: context.typo.caption.copyWith(
                color: colors.textSecondary,
                height: 1.35,
              ),
            ),
          ),
          if (!reconnecting)
            Semantics(
              button: true,
              label: AppLocales.common.close.tr,
              child: GestureDetector(
                onTap: onDismiss,
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: Center(
                    child: Icon(
                      Design.icons.close,
                      size: 16,
                      color: colors.textMuted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
