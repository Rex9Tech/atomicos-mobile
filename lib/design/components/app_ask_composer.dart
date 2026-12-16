// lib/design/components/app_ask_composer.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/modules/ai/components/voice_level_bars.dart';

/// Descriptor for a `/slash` preset displayed inside [AppSlashPresetPalette].
class AppSlashPresetItem {
  const AppSlashPresetItem({
    required this.key,
    required this.command,
    required this.name,
    this.description = '',
  });

  final String key;
  final String command;
  final String name;
  final String description;
}

/// Compact neumorphic context/command pill shown inside [AppAskComposer].
class AppComposerChip extends StatelessWidget {
  const AppComposerChip({
    super.key,
    required this.icon,
    required this.label,
    required this.onRemove,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onRemove;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = accent ? colors.primary : colors.textPrimary;

    return Container(
      constraints: const BoxConstraints(maxWidth: 220, minHeight: 28),
      padding: const EdgeInsets.fromLTRB(10, 4, 8, 4),
      decoration: BoxDecoration(
        color: accent
            ? colors.neumoTinted
            : colors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: colors.primary.withValues(alpha: accent ? 0.42 : 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: accent ? colors.primary : colors.textSecondary,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.typo.caption.copyWith(
                color: foreground,
                fontWeight: accent ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onRemove,
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Icon(Design.icons.close, size: 13, color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

/// Single-source-of-truth composer shared by Ask AtomicOS and Atom Details:
/// - Left `+` attachment circle button (42px)
/// - Unified [AppInputField.osTextField] middle input (42px min height)
/// - Telegram-style trailing button: neumorphic Mic when empty, paper-plane
///   Send when draft is present (with inline append Mic inside the input), and
///   live neumorphic waveform + timer strip above while dictating.
/// - Optional selected chips row, horizontal suggestion rail, and keyboard-aware
///   [AppSlashPresetPalette] popup above the composer.
class AppAskComposer extends StatefulWidget {
  const AppAskComposer({
    super.key,
    required this.textController,
    required this.focusNode,
    required this.onChanged,
    required this.onSend,
    required this.hintText,
    required this.isReady,
    this.onStop,
    this.onAttachTap,
    this.isBusy = false,
    this.isListening = false,
    this.voiceLevel = 0.0,
    this.listeningSeconds = 0,
    this.maxListeningSeconds = 120,
    this.onVoiceTap,
    this.onVoiceCancel,
    this.voiceCancelLabel,
    this.voiceAppendHint,
    this.maxLines = 4,
    this.contextChips = const <Widget>[],
    this.showSlashPalette = false,
    this.slashPaletteTitle = '',
    this.slashPresets = const <AppSlashPresetItem>[],
    this.selectedSlashCommands = const <String>{},
    this.onSelectSlashPreset,
    this.onCloseSlashPalette,
    this.suggestionRail,
    this.padding = const EdgeInsets.fromLTRB(12, 4, 12, 8),
  });

  final TextEditingController textController;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback? onStop;
  final VoidCallback? onAttachTap;
  final String hintText;
  final bool isReady;
  final bool isBusy;
  final bool isListening;
  final double voiceLevel;
  final int listeningSeconds;
  final int maxListeningSeconds;
  final VoidCallback? onVoiceTap;
  final VoidCallback? onVoiceCancel;
  final String? voiceCancelLabel;
  final String? voiceAppendHint;
  final int maxLines;
  final List<Widget> contextChips;
  final bool showSlashPalette;
  final String slashPaletteTitle;
  final List<AppSlashPresetItem> slashPresets;
  final Set<String> selectedSlashCommands;
  final ValueChanged<AppSlashPresetItem>? onSelectSlashPreset;
  final VoidCallback? onCloseSlashPalette;
  final Widget? suggestionRail;
  final EdgeInsetsGeometry padding;

  @override
  State<AppAskComposer> createState() => _AppAskComposerState();
}

class _AppAskComposerState extends State<AppAskComposer> {
  final Object _tapGroup = Object();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return TapRegion(
      groupId: _tapGroup,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          if (widget.showSlashPalette && widget.slashPresets.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: AppSlashPresetPalette(
                title: widget.slashPaletteTitle,
                presets: widget.slashPresets,
                selectedCommands: widget.selectedSlashCommands,
                onSelect: widget.onSelectSlashPreset ?? (_) {},
                onClose: widget.onCloseSlashPalette ?? () {},
              ),
            ),
          if (widget.suggestionRail != null) ...[
            widget.suggestionRail!,
            SizedBox(height: Design.spacing.xs),
          ],
          Padding(
            padding: widget.padding,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                color: colors.neumo,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: widget.isReady
                      ? colors.primary.withValues(alpha: 0.34)
                      : colors.border.withValues(alpha: 0.35),
                  width: 1,
                ),
                boxShadow: colors.neumoShadow,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.isListening)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
                      child: AppNeumoSurface(
                        depth: ENeumoDepth.inset,
                        radius: 16,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: colors.error,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: VoiceLevelBars(
                                level: widget.voiceLevel,
                                barCount: 16,
                                height: 22,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _formatVoiceTimer(
                                widget.listeningSeconds,
                                widget.maxListeningSeconds,
                              ),
                              style: context.typo.caption.copyWith(
                                color: colors.textSecondary,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            if (widget.onVoiceCancel != null) ...[
                              const SizedBox(width: 8),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  widget.onVoiceCancel!();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    widget.voiceCancelLabel ?? 'Cancel',
                                    style: context.typo.caption.copyWith(
                                      color: colors.error,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  if (widget.contextChips.isNotEmpty)
                    AppScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                      child: Row(
                        children: [
                          for (var i = 0; i < widget.contextChips.length; i++) ...[
                            if (i > 0) const SizedBox(width: 6),
                            widget.contextChips[i],
                          ],
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (widget.onAttachTap != null) ...[
                          AppNeumoPressable(
                            onTap: widget.onAttachTap,
                            circle: true,
                            soft: true,
                            width: 42,
                            height: 42,
                            padding: EdgeInsets.zero,
                            child: Icon(
                              Design.icons.add,
                              size: 20,
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ] else
                          const SizedBox(width: 10),
                        Expanded(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 42),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: AppInputField.osTextField(
                                context: context,
                                controller: widget.textController,
                                focusNode: widget.focusNode,
                                onChanged: widget.onChanged,
                                onSubmitted: (_) {
                                  if (widget.isReady && !widget.isBusy) {
                                    widget.onSend();
                                  }
                                },
                                unfocusOnTapOutside: false,
                                tapRegionGroupId: _tapGroup,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                minLines: 1,
                                maxLines: widget.maxLines,
                                hint: widget.hintText,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                  vertical: 8,
                                ),
                                scrollPadding: const EdgeInsets.only(bottom: 16),
                                style: context.typo.bodyMedium.copyWith(
                                  color: colors.textPrimary,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (!widget.isListening &&
                            !widget.isBusy &&
                            widget.isReady &&
                            widget.onVoiceTap != null) ...[
                          const SizedBox(width: 4),
                          Semantics(
                            button: true,
                            label: widget.voiceAppendHint ?? 'Add by voice',
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                HapticFeedback.lightImpact();
                                widget.onVoiceTap!();
                              },
                              child: SizedBox(
                                width: 36,
                                height: 36,
                                child: Center(
                                  child: Icon(
                                    Design.icons.mic,
                                    size: 19,
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 8),
                        _buildTrailingAction(context),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }

  String _formatVoiceTimer(int elapsed, int max) {
    String fmt(int secs) {
      final safe = secs < 0 ? 0 : secs;
      final m = safe ~/ 60;
      final s = (safe % 60).toString().padLeft(2, '0');
      return '$m:$s';
    }

    return '${fmt(elapsed)} / ${fmt(max)}';
  }

  Widget _buildTrailingAction(BuildContext context) {
    final colors = context.colors;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    Widget button;
    if (widget.isListening && widget.onVoiceTap != null) {
      button = AppNeumoPressable(
        key: const ValueKey('voice_stop'),
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onVoiceTap!();
        },
        circle: true,
        soft: true,
        width: 42,
        height: 42,
        padding: const EdgeInsets.all(3),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.error.withValues(alpha: 0.14),
            border: Border.all(
              color: colors.error.withValues(alpha: 0.36),
            ),
          ),
          child: Icon(
            Design.icons.stop,
            size: 16,
            color: colors.error,
          ),
        ),
      );
    } else if (widget.isBusy) {
      button = AppNeumoPressable(
        key: const ValueKey('busy_stop'),
        onTap: widget.onStop,
        circle: true,
        soft: true,
        width: 42,
        height: 42,
        padding: const EdgeInsets.all(3),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.error.withValues(alpha: 0.14),
            border: Border.all(
              color: colors.error.withValues(alpha: 0.32),
            ),
          ),
          child: Icon(
            Design.icons.stop,
            size: 16,
            color: colors.error,
          ),
        ),
      );
    } else if (!widget.isReady && widget.onVoiceTap != null) {
      button = AppNeumoPressable(
        key: const ValueKey('telegram_mic'),
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onVoiceTap!();
        },
        circle: true,
        soft: true,
        width: 42,
        height: 42,
        padding: EdgeInsets.zero,
        child: Icon(
          Design.icons.mic,
          size: 20,
          color: colors.primary,
        ),
      );
    } else if (!widget.isReady) {
      button = AppNeumoSurface(
        key: const ValueKey('muted_send'),
        circle: true,
        soft: true,
        width: 42,
        height: 42,
        padding: EdgeInsets.zero,
        child: Icon(
          Design.icons.send,
          size: 18,
          color: colors.textMuted,
        ),
      );
    } else {
      button = GestureDetector(
        key: const ValueKey('primary_send'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onSend();
        },
        child: Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: colors.neumoPrimaryGradient(),
            boxShadow: colors.neumoPrimaryShadowSoft,
          ),
          child: Icon(
            Design.icons.send,
            size: 18,
            color: colors.onPrimary,
          ),
        ),
      );
    }

    return AnimatedSwitcher(
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.9, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: button,
    );
  }
}

/// Shared keyboard-aware `/slash` preset palette anchored above [AppAskComposer].
class AppSlashPresetPalette extends StatefulWidget {
  const AppSlashPresetPalette({
    super.key,
    required this.title,
    required this.presets,
    required this.selectedCommands,
    required this.onSelect,
    required this.onClose,
  });

  final String title;
  final List<AppSlashPresetItem> presets;
  final Set<String> selectedCommands;
  final ValueChanged<AppSlashPresetItem> onSelect;
  final VoidCallback onClose;

  @override
  State<AppSlashPresetPalette> createState() => _AppSlashPresetPaletteState();
}

class _AppSlashPresetPaletteState extends State<AppSlashPresetPalette> {
  final Set<String> _expanded = <String>{};

  void _toggleExpanded(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_expanded.contains(key)) {
        _expanded.remove(key);
      } else {
        _expanded.add(key);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final media = MediaQuery.of(context);
    final keyboardInset = AppKeyboardInset.of(context);
    final availableHeight = media.size.height - keyboardInset - media.padding.top;
    final paletteMaxHeight = (availableHeight * 0.38).clamp(110.0, 240.0);

    return AppNeumoSurface(
      radius: Design.spacing.radiusLarge,
      padding: EdgeInsets.all(Design.spacing.sm),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: Design.spacing.sm,
              vertical: Design.spacing.xs,
            ),
            child: Row(
              children: [
                Icon(
                  Design.icons.sparkles,
                  size: Design.spacing.iconSmall,
                  color: colors.primary,
                ),
                SizedBox(width: Design.spacing.xs),
                Expanded(
                  child: Text(
                    widget.title,
                    style: context.typo.labelMedium.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onClose,
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      Design.icons.close,
                      size: 16,
                      color: colors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: paletteMaxHeight),
            child: ShadowSafeScrollClip(
              child: ListView.separated(
                clipBehavior: Clip.none,
                shrinkWrap: true,
                padding: EdgeInsets.symmetric(vertical: Design.spacing.xs),
                itemCount: widget.presets.length,
                separatorBuilder: (_, _) => SizedBox(height: Design.spacing.sm),
                itemBuilder: (context, index) {
                  final preset = widget.presets[index];
                  final rowKey = preset.key.isNotEmpty
                      ? preset.key
                      : preset.command;
                  final isExpanded = _expanded.contains(rowKey);
                  final isSelected = widget.selectedCommands.contains(
                    preset.command,
                  );

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.onSelect(preset);
                    },
                    child: Container(
                      padding: EdgeInsets.all(Design.spacing.md),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? colors.neumoTinted.withValues(alpha: 0.45)
                            : colors.surface.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(
                          Design.spacing.radiusMedium,
                        ),
                        border: Border.all(
                          color: isSelected
                              ? colors.primary.withValues(alpha: 0.5)
                              : colors.border.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              AppNeumoSurface(
                                soft: true,
                                radius: Design.spacing.radiusSmall,
                                color: colors.neumoTinted,
                                padding: EdgeInsets.symmetric(
                                  horizontal: Design.spacing.sm,
                                  vertical: Design.spacing.xs,
                                ),
                                child: Text(
                                  preset.command,
                                  style: context.typo.caption.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              SizedBox(width: Design.spacing.sm),
                              Flexible(
                                child: Text(
                                  preset.name,
                                  textAlign: TextAlign.end,
                                  style: context.typo.labelMedium.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (preset.description.isNotEmpty) ...[
                            SizedBox(height: Design.spacing.sm),
                            _ExpandablePresetDescription(
                              description: preset.description,
                              isExpanded: isExpanded,
                              onToggleExpand: () => _toggleExpanded(rowKey),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpandablePresetDescription extends StatelessWidget {
  const _ExpandablePresetDescription({
    required this.description,
    required this.isExpanded,
    required this.onToggleExpand,
  });

  final String description;
  final bool isExpanded;
  final VoidCallback onToggleExpand;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = context.typo.caption.copyWith(
      color: colors.textSecondary,
      height: 1.4,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: description, style: style),
          maxLines: 2,
          textDirection: Directionality.of(context),
        )..layout(maxWidth: constraints.maxWidth);
        final needsExpand = painter.didExceedMaxLines;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                description,
                maxLines: isExpanded || !needsExpand ? null : 2,
                overflow: isExpanded || !needsExpand
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
                style: style,
              ),
            ),
            if (needsExpand) ...[
              SizedBox(width: Design.spacing.xs),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onToggleExpand,
                child: SizedBox(
                  width: 32,
                  height: 28,
                  child: Center(
                    child: AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0.0,
                      duration: Design.timers.short,
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        Design.icons.chevronDown,
                        size: 18,
                        color: colors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
