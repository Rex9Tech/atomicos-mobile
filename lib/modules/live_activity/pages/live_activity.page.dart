import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';

import '../controllers/live_activity.controller.dart';

/// Live recording sheet - matches the AtomicOS morphism design:
/// header (logo + close), frosted sheet with the live transcript, and a
/// floating glass recording bar.
class LiveActivityPage extends GetView<LiveActivityController> {
  const LiveActivityPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard(context);
      },
      child: Obx(
        () => AppPage(
          backgroundColor: colors.background,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(child: _buildSheet(context)),
              _buildRecordingBar(context),
            ],
          ),
        ),
      ),
    );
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
            'AtomicOS',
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
            onTap: () => controller.toggleCaptions(),
          ),
          SizedBox(width: Design.spacing.xs),
          _GlassRoundButton(
            icon: Design.icons.close,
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
                      Text(
                        controller.isRecording.value
                            ? AppLocales.recording.statusRecording.tr
                            : AppLocales.recording.statusPaused.tr,
                        style: context.typo.bodySmall.copyWith(
                          color: colors.textMuted,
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
                      horizontal: Design.spacing.sm,
                      vertical: Design.spacing.xs / 2,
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
                            vertical: 1,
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
            AppNeumoPressable(
              onTap: () {
                if (!controller.notesExpanded.value) {
                  controller.notesExpanded.value = true;
                }
                controller.pickAttachment();
              },
              circle: true,
              soft: true,
              width: 36,
              height: 36,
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
                      minLines: 2,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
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
        Design.spacing.lg,
      ),
      child: AppGlassCard(
        padding: EdgeInsets.symmetric(
          horizontal: Design.spacing.md,
          vertical: Design.spacing.sm,
        ),
        radius: 999,
        blur: 22,
        child: Row(
          children: [
            _PulsingRecordDot(active: controller.isRecording.value),
            SizedBox(width: Design.spacing.xs),
            Text(
              controller.formattedElapsed,
              style: context.typo.caption.copyWith(color: colors.textSecondary),
            ),
            SizedBox(width: Design.spacing.md),
            Expanded(child: _WaveformBar(active: controller.isRecording.value)),
            SizedBox(width: Design.spacing.md),
            _GlassRoundButton(
              icon: controller.isRecording.value
                  ? Design.icons.pause
                  : Design.icons.play,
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

  @override
  void initState() {
    super.initState();
    _transcriptWorker = ever<String>(
      widget.controller.liveTranscript,
      (_) => _scrollToLatest(),
    );
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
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
        final notice = widget.controller.transcriptNotice.value;

        return SingleChildScrollView(
          controller: _scroll,
          child: text.isEmpty
              ? Text(
                  notice ?? AppLocales.recording.transcriptPlaceholder.tr,
                  style: context.typo.bodyMedium.copyWith(
                    color: colors.textMuted,
                    height: 1.5,
                  ),
                )
              : Text(
                  text,
                  style: context.typo.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    height: 1.5,
                  ),
                ),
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
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 270),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppNeumoSurface(
                circle: true,
                soft: true,
                width: 56,
                height: 56,
                padding: EdgeInsets.zero,
                child: Center(
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Design.icons.captions,
                      size: 22,
                      color: colors.primary,
                    ),
                  ),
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
              _EnableLiveTranscriptButton(
                label: AppLocales.recording.captionsTurnOn.tr,
                onTap: onEnable,
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

/// Tactile neumorphic green pill CTA to turn live captions on from the
/// recording sheet.
class _EnableLiveTranscriptButton extends StatefulWidget {
  const _EnableLiveTranscriptButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_EnableLiveTranscriptButton> createState() =>
      _EnableLiveTranscriptButtonState();
}

class _EnableLiveTranscriptButtonState
    extends State<_EnableLiveTranscriptButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.lg,
            vertical: Design.spacing.sm + 4,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(colors.primary, Colors.white, 0.14)!,
                colors.primary,
                Color.lerp(colors.primary, Colors.black, 0.08)!,
              ],
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.28),
              width: 1,
            ),
            boxShadow: _pressed
                ? [
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.24),
                      offset: const Offset(0, 2),
                      blurRadius: 6,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.36),
                      offset: const Offset(0, 6),
                      blurRadius: 14,
                      spreadRadius: -2,
                    ),
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.55),
                      offset: const Offset(-2, -2),
                      blurRadius: 6,
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Design.icons.captionsActive,
                size: 18,
                color: colors.onPrimary,
              ),
              SizedBox(width: Design.spacing.xs + 2),
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.typo.labelLarge.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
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
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoPressable(
      onTap: onTap,
      circle: true,
      soft: true,
      width: 40,
      height: 40,
      padding: EdgeInsets.zero,
      child: Icon(
        icon,
        size: Design.spacing.iconSmall,
        color: iconColor ?? colors.textSecondary,
      ),
    );
  }
}

class _EndPill extends StatelessWidget {
  const _EndPill({required this.onTap, this.loading = false});

  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: Design.spacing.md,
          vertical: Design.spacing.sm,
        ),
        decoration: BoxDecoration(
          color: context.colors.error,
          borderRadius: BorderRadius.circular(999),
        ),
        child: loading
            ? const SizedBox(
                height: 14,
                width: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                AppLocales.recording.end.tr,
                style: context.typo.labelMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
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
