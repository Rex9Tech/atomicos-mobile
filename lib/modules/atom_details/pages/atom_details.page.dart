import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:get/get.dart';
import 'package:rexone_mobile/constants/constants.dart';
import 'package:rexone_mobile/design/design.dart';
import 'package:rexone_mobile/modules/ai/helpers/ask_with_neuron.helper.dart';
import 'package:rexone_mobile/modules/home/home.dart';
import 'package:rexone_mobile/modules/molecule/molecule.dart';
import 'package:rexone_mobile/services/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/atom_details.controller.dart';

class AtomDetailsPage extends GetView<AtomDetailsController> {
  const AtomDetailsPage({super.key});

  List<String> get _tabs => [
    AppLocales.atom.summary.tr,
    AppLocales.atom.transcript.tr,
    AppLocales.atom.note.tr,
    AppLocales.atom.assets.tr,
  ];

  @override
  Widget build(BuildContext context) {
    return AppPage(
      backgroundColor: context.colors.background,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              Design.spacing.md,
              Design.spacing.screenPadding,
              0,
            ),
            child: _buildTopBar(context),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.screenPadding,
                  ),
                  child: const AppSkeletonList(itemCount: 3, itemHeight: 132),
                );
              }
              final atom = controller.atom.value;
              if (atom == null || controller.hasError.value) {
                return Padding(
                  padding: EdgeInsets.all(Design.spacing.screenPadding),
                  child: _buildError(context),
                );
              }
              return _buildContent(context, atom);
            }),
          ),
          Obx(() {
            final atom = controller.atom.value;
            if (atom == null || controller.hasError.value) {
              return const SizedBox.shrink();
            }
            return _buildBottomBar(context, atom);
          }),
        ],
      ),
    );
  }

  // ===== Top bar: back · Details · more =====

  Widget _buildTopBar(BuildContext context) {
    return Row(
      children: [
        _CircleButton(icon: Design.icons.backArrow, onTap: Get.back),
        Expanded(
          child: Text(
            AppLocales.ai.detailsTab.tr,
            textAlign: TextAlign.center,
            style: context.typo.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        _CircleButton(
          icon: Design.icons.more,
          onTap: () => _showActions(context),
        ),
      ],
    );
  }

  void _showActions(BuildContext context) {
    final atom = controller.atom.value;
    if (atom == null) return;

    Get.bottomSheet<void>(
      AppNeumoSurface(
        margin: EdgeInsets.all(Design.spacing.sm),
        radius: Design.spacing.radiusXLarge,
        padding: EdgeInsets.all(Design.spacing.lg),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SheetAction(
                icon: Design.icons.edit,
                label: AppLocales.common.rename.tr,
                onTap: () {
                  Get.back();
                  _promptRename(context, atom);
                },
              ),
              SizedBox(height: Design.spacing.sm),
              _SheetAction(
                icon: Design.icons.category,
                label: AppLocales.atom.setCategory.tr,
                onTap: () {
                  Get.back();
                  _pickCategory(context, atom);
                },
              ),
              SizedBox(height: Design.spacing.sm),
              _SheetAction(
                icon: Design.icons.clipboard,
                label: AppLocales.atom.copy.tr,
                onTap: () {
                  Get.back();
                  _copyAtom(atom);
                },
              ),
              SizedBox(height: Design.spacing.sm),
              _SheetAction(
                icon: Design.icons.sparkles,
                label: AppLocales.ai.askAboutThisAtom.tr,
                onTap: () async {
                  Get.back();
                  await askWithNeuronPicker(
                    atomId: atom.id,
                    atomTitle: atom.title,
                  );
                },
              ),
              SizedBox(height: Design.spacing.sm),
              _SheetAction(
                icon: Design.icons.delete,
                label: AppLocales.atom.deleteAtom.tr,
                destructive: true,
                onTap: () {
                  Get.back();
                  _confirmDelete(context, atom);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Confirms, then soft-deletes the atom: drops its device-calendar event,
  /// leaves the details screen and refreshes the list behind it.
  Future<void> _confirmDelete(BuildContext context, AtomModel atom) async {
    final ok = await AppDialog.confirm(
      context: context,
      title: AppLocales.atom.deleteTitle.tr,
      message: AppLocales.atom.deleteConfirmMsg.trParams({
        'title': atom.title,
      }),
      confirmLabel: AppLocales.setting.confirmDelete.tr,
      confirmColor: context.colors.error,
      destructive: true,
    );
    if (!ok) return;

    final deleted = await controller.deleteAtom();
    if (!deleted) return;

    // Keep the molecule screen fresh if it's open — the deleted atom may be
    // shown on it.
    MoleculeController.active?.reload();
    Get.back();
    AppSnackbar.success(AppLocales.atom.deleted.tr);
  }

  /// Category picker — 'No category' plus the current user's own list, with
  /// the atom's current choice checked. Mirrors the create-flow picker.
  void _pickCategory(BuildContext context, AtomModel atom) {
    final categoryService = Get.find<CategoryService>();

    Get.bottomSheet<void>(
      AppNeumoSurface(
        margin: EdgeInsets.all(Design.spacing.sm),
        radius: Design.spacing.radiusXLarge,
        padding: EdgeInsets.all(Design.spacing.lg),
        child: SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.6,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppLocales.category.selectTitle.tr,
                  style: context.typo.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: Design.spacing.lg),
                Flexible(
                  child: SingleChildScrollView(
                    child: Obx(
                      () => Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _SheetAction(
                            icon: Design.icons.close,
                            label: AppLocales.category.none.tr,
                            selected: atom.categoryId == null,
                            onTap: () async {
                              Get.back();
                              await controller.updateCategory(null);
                            },
                          ),
                          for (final category
                              in categoryService.categories) ...[
                            SizedBox(height: Design.spacing.sm),
                            _SheetAction(
                              icon: Design.icons.category,
                              label: category.name,
                              selected: atom.categoryId == category.id,
                              onTap: () async {
                                Get.back();
                                await controller.updateCategory(category.id);
                              },
                            ),
                          ],
                          if (categoryService.categories.isEmpty) ...[
                            SizedBox(height: Design.spacing.md),
                            Text(
                              AppLocales.category.empty.tr,
                              textAlign: TextAlign.center,
                              style: context.typo.caption.copyWith(
                                color: context.colors.textMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Tappable pill showing the atom's molecule — or a friendly prompt to
  /// assign one when uncategorized.
  Widget _buildCategoryChip(BuildContext context, AtomModel atom) {
    final categoryService = Get.find<CategoryService>();

    return Obx(() {
      // Force a read on every build — byId short-circuits when categoryId
      // is null and would otherwise leave this Obx with no Rx dependency.
      final categories = categoryService.categories.toList();
      final id = atom.categoryId;
      CategoryModel? category;
      if (id != null && id.isNotEmpty) {
        for (final item in categories) {
          if (item.id == id) {
            category = item;
            break;
          }
        }
      }
      final colors = context.colors;
      final hasMolecule = category != null;

      return AppNeumoPressable(
        onTap: () => _pickCategory(context, atom),
        soft: true,
        radius: 999,
        padding: EdgeInsets.symmetric(
          horizontal: Design.spacing.sm,
          vertical: 5,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasMolecule ? Design.icons.molecule : Design.icons.add,
              size: 13,
              color: hasMolecule ? colors.primary : colors.textSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              hasMolecule ? category.name : AppLocales.atom.setCategory.tr,
              style: context.typo.caption.copyWith(
                color: hasMolecule ? colors.primary : colors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    });
  }

  // ===== Content =====

  Widget _buildContent(BuildContext context, AtomModel atom) {
    final hasAudio = controller.audioUrl.value != null;
    final processing = controller.isAiProcessing;
    final summaryPending = controller.isSummaryPending;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            Design.spacing.screenPadding,
            Design.spacing.lg,
            Design.spacing.screenPadding,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildMeta(context, atom),
              if (hasAudio) ...[
                SizedBox(height: Design.spacing.lg),
                _buildPlayerCard(context),
              ],
              if (processing) ...[
                SizedBox(height: Design.spacing.lg),
                _buildProcessingCard(context),
              ] else if (summaryPending) ...[
                SizedBox(height: Design.spacing.lg),
                _buildSummaryPendingCard(context),
              ],
              SizedBox(height: Design.spacing.lg),
              _buildTabs(context, atom),
            ],
          ),
        ),
        SizedBox(height: Design.spacing.md),
        Expanded(
          // Full-width viewport: each tab's scroll view carries its own
          // horizontal padding so neumorphic side shadows are never clipped.
          child: _buildTabBody(context, atom),
        ),
      ],
    );
  }

  /// Shown while summary/transcript are still being generated — keeps the
  /// page from looking like a finished-but-empty atom.
  Widget _buildProcessingCard(BuildContext context) {
    return AppToneCard(
      title: AppLocales.atom.processingTitle.tr,
      subtitle: AppLocales.atom.processingSub.tr,
      leadingIcon: Design.icons.sparkles,
      tone: EAppToneCardTone.primary,
      padding: EdgeInsets.all(Design.spacing.lg),
      trailing: AppLoading(
        size: LoadingSize.small,
        color: context.colors.primary,
        strokeWidth: 2,
      ),
    );
  }

  /// Shown when the summary never landed even though the recording finished
  /// with a transcript — offers a one-tap retry.
  Widget _buildSummaryPendingCard(BuildContext context) {
    return AppToneCard(
      title: AppLocales.atom.processingTitle.tr,
      subtitle: AppLocales.atom.processingSub.tr,
      leadingIcon: Design.icons.sparkles,
      tone: EAppToneCardTone.primary,
      padding: EdgeInsets.all(Design.spacing.lg),
      trailing: Obx(
        () => controller.isRetryingSummary.value
            ? AppLoading(
                size: LoadingSize.small,
                color: context.colors.primary,
                strokeWidth: 2,
              )
            : AppButton(
                text: AppLocales.atom.retrySummary.tr,
                onPressed: () => controller.retrySummary(),
              ),
      ),
    );
  }

  Widget _buildMeta(BuildContext context, AtomModel atom) {
    final colors = context.colors;
    final duration = _compactDuration(atom.durationSecs);
    final speakers = atom.participantsCount ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              _sourceIcon(atom.source),
              size: Design.spacing.iconSmall,
              color: colors.textSecondary,
            ),
            SizedBox(width: Design.spacing.xs),
            Text(
              atom.source.toUpperCase(),
              style: context.typo.caption.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            if (speakers > 0) ...[
              SizedBox(width: Design.spacing.sm),
              Text(
                AppLocales.atom.speakersCount.trParams({'count': '$speakers'}),
                style: context.typo.caption.copyWith(color: colors.textMuted),
              ),
            ],
          ],
        ),
        SizedBox(height: Design.spacing.sm),
        Text(
          atom.title,
          style: context.typo.headline3.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        SizedBox(height: Design.spacing.sm),
        Obx(() {
          final meetingAt = controller.meetingAt.value;
          return Wrap(
            spacing: Design.spacing.sm,
            runSpacing: Design.spacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (meetingAt != null)
                AppNeumoPressable(
                  onTap: () => _pickMeetingDate(context, meetingAt),
                  soft: true,
                  radius: 999,
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.sm,
                    vertical: 5,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Design.icons.calendar,
                        size: 13,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _dateTimeLabel(context, meetingAt),
                        overflow: TextOverflow.ellipsis,
                        style: context.typo.caption.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              if (duration.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Design.icons.clock, size: 13, color: colors.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      duration,
                      style: context.typo.caption.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
              _buildCategoryChip(context, atom),
            ],
          );
        }),
      ],
    );
  }

  // ===== Player card (the atom's source recording) =====

  Widget _buildPlayerCard(BuildContext context) {
    final colors = context.colors;

    return Obx(() {
      final total = controller.duration.value;
      final pos = controller.position.value;
      final speed = controller.playbackSpeed.value;
      final speedLabel = speed == speed.roundToDouble()
          ? '${speed.toInt()}x'
          : '${speed}x';
      final totalMs = total.inMilliseconds;
      final sliderValue = totalMs > 0
          ? pos.inMilliseconds.clamp(0, totalMs).toDouble()
          : 0.0;

      return AppGlassCard(
        padding: EdgeInsets.all(Design.spacing.md),
        radius: Design.spacing.radiusLarge,
        child: Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                activeTrackColor: colors.primary,
                inactiveTrackColor: colors.border,
                thumbColor: colors.primary,
                overlayColor: colors.primary.withValues(alpha: 0.16),
              ),
              child: Slider(
                value: sliderValue,
                max: totalMs > 0 ? totalMs.toDouble() : 1.0,
                onChanged: totalMs > 0
                    ? (ms) => controller.seekTo(
                        Duration(milliseconds: ms.round()),
                      )
                    : null,
              ),
            ),
            SizedBox(height: Design.spacing.xs),
            Row(
              children: [
                _NeumoPlayButton(
                  isPlaying: controller.isPlaying.value,
                  onTap: controller.togglePlayback,
                ),
                SizedBox(width: Design.spacing.sm),
                _CircleButton(
                  icon: Design.icons.replay10,
                  size: 36,
                  onTap: () => controller.skip(-10),
                ),
                SizedBox(width: Design.spacing.xs),
                _CircleButton(
                  icon: Design.icons.forward10,
                  size: 36,
                  onTap: () => controller.skip(10),
                ),
                SizedBox(width: Design.spacing.sm),
                AppNeumoPressable(
                  onTap: controller.cyclePlaybackSpeed,
                  soft: true,
                  radius: 999,
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.sm,
                    vertical: Design.spacing.xs,
                  ),
                  child: Text(
                    speedLabel,
                    style: context.typo.caption.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${_timecode(pos)} / ${_timecode(total)}',
                  style: context.typo.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  // ===== Tabs =====

  /// Tabs that actually have content, in canonical order:
  /// 0 Summary · 1 Transcript · 2 Note · 3 Assets. Empty Summary/Transcript
  /// tabs are hidden — testers asked for note atoms to drop them.
  List<int> _visibleTabIndexes(AtomModel atom) => [
    if (atom.summaryBlocks.isNotEmpty) 0,
    if (atom.transcriptSegments.isNotEmpty) 1,
    2,
    3,
  ];

  int _effectiveTab(AtomModel atom) {
    final visible = _visibleTabIndexes(atom);
    final active = controller.activeTab.value;
    if (visible.contains(active)) return active;
    return 2; // Note is always available.
  }

  Widget _buildTabs(BuildContext context, AtomModel atom) {
    final colors = context.colors;
    final visible = _visibleTabIndexes(atom);

    // Raised neumorphic segmented pill bar with a convex active tab.
    return Obx(
      () => AppNeumoSurface(
        radius: 999,
        padding: const EdgeInsets.all(5),
        child: Row(
          children: visible.map((index) {
            final label = _tabs[index];
            final selected = _effectiveTab(atom) == index;

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: index == visible.last ? 0 : Design.spacing.xs,
                ),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.selectTab(index);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      gradient: selected
                          ? LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color.lerp(colors.primary, Colors.white, 0.14)!,
                                colors.primary,
                                Color.lerp(colors.primary, Colors.black, 0.08)!,
                              ],
                            )
                          : null,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: colors.primary.withValues(alpha: 0.32),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        textAlign: TextAlign.center,
                        style: context.typo.labelMedium.copyWith(
                          color: selected
                              ? colors.onPrimary
                              : colors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildTabBody(BuildContext context, AtomModel atom) {
    return Obx(() {
      switch (_effectiveTab(atom)) {
        case 1:
          return _buildTranscript(context, atom);
        case 2:
          return _buildNote(context, atom);
        case 3:
          return _buildAssets(context, atom);
        default:
          return _buildSummary(context, atom);
      }
    });
  }

  Widget _buildSummary(BuildContext context, AtomModel atom) {
    final blocks = _summaryMarkdownBlocks(atom.summaryBlocks);
    if (blocks.isEmpty) {
      return _emptyState(context, AppLocales.atom.noSummary.tr);
    }
    return _scrollableCard(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: blocks.asMap().entries.map((entry) {
          final index = entry.key;
          final text = entry.value;
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == blocks.length - 1 ? 0 : Design.spacing.lg,
            ),
            child: _markdown(context, text),
          );
        }).toList(),
      ),
    );
  }

  Future<void> _pickMeetingDate(BuildContext context, DateTime current) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !context.mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (pickedTime == null) return;
    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    await controller.saveMeetingDate(combined);
  }

  Widget _buildTranscript(BuildContext context, AtomModel atom) {
    if (atom.transcriptSegments.isEmpty) {
      return _emptyState(context, AppLocales.atom.noTranscript.tr);
    }

    final colors = context.colors;
    final showSearch = atom.transcriptSegments.length > 3;

    return Obx(() {
      final query = controller.transcriptQuery.value.trim().toLowerCase();
      final segments = query.isEmpty
          ? atom.transcriptSegments
          : atom.transcriptSegments
                .where((s) => _segmentText(s).toLowerCase().contains(query))
                .toList(growable: false);
      final diarized = _hasDiarization(atom.transcriptSegments);
      final hasAudio = controller.audioUrl.value != null;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showSearch) ...[
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: Design.spacing.screenPadding,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 44,
                padding: EdgeInsets.symmetric(horizontal: Design.spacing.md),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: query.isNotEmpty
                        ? colors.primary.withValues(alpha: 0.45)
                        : colors.border.withValues(alpha: 0.6),
                    width: query.isNotEmpty ? 1.2 : 1,
                  ),
                  boxShadow: colors.neumoShadowSoft,
                ),
                child: Row(
                  children: [
                    Icon(
                      Design.icons.search,
                      size: 18,
                      color: query.isNotEmpty
                          ? colors.primary
                          : colors.textMuted,
                    ),
                    SizedBox(width: Design.spacing.sm),
                    Expanded(
                      child: TextField(
                        controller: controller.transcriptSearchController,
                        onChanged: controller.setTranscriptQuery,
                        onTapOutside: (_) =>
                            FocusManager.instance.primaryFocus?.unfocus(),
                        cursorColor: colors.primary,
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          filled: true,
                          fillColor: Colors.transparent,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          hintText: AppLocales.search.placeholder.tr,
                          hintStyle: context.typo.bodySmall.copyWith(
                            color: colors.textMuted,
                            height: 1.4,
                          ),
                        ),
                        style: context.typo.bodySmall.copyWith(
                          color: colors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ),
                    if (query.isNotEmpty)
                      Material(
                        color: colors.card,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            controller.clearTranscriptQuery();
                          },
                          child: SizedBox(
                            height: 24,
                            width: 24,
                            child: Icon(
                              Design.icons.close,
                              size: 14,
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(height: Design.spacing.sm),
          ],
          Expanded(
            child: segments.isEmpty
                ? _emptyState(context, AppLocales.search.emptyTitle.tr)
                : _scrollableCard(
                    context,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: segments.asMap().entries.map((entry) {
                        final index = entry.key;
                        final segment = entry.value;
                        final timestamp = _segmentTimestamp(segment);

                        if (!diarized) {
                          final text = _segmentText(segment);
                          return Padding(
                            padding: EdgeInsets.only(bottom: Design.spacing.sm),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (timestamp != null && hasAudio)
                                  Padding(
                                    padding: EdgeInsets.only(
                                      bottom: Design.spacing.xs / 2,
                                    ),
                                    child: _timestampPill(context, timestamp),
                                  ),
                                SelectableText(
                                  text,
                                  style: context.typo.bodyMedium.copyWith(
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        final text = _segmentBody(segment);
                        final speaker = _segmentSpeaker(segment) ?? '';
                        final startsTurn =
                            speaker.isNotEmpty &&
                            (index == 0 ||
                                _segmentSpeaker(segments[index - 1]) !=
                                    speaker);

                        return Padding(
                          padding: EdgeInsets.only(
                            top: index == 0 ? 0 : Design.spacing.md,
                            bottom: Design.spacing.sm,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (startsTurn ||
                                  (timestamp != null && hasAudio)) ...[
                                Wrap(
                                  spacing: Design.spacing.xs,
                                  runSpacing: Design.spacing.xs / 2,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    if (startsTurn)
                                      GestureDetector(
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          _showRenameSpeakerSheet(
                                            context,
                                            speaker: speaker,
                                            segmentIndex: index,
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colors.primary.withValues(
                                              alpha: 0.14,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                _speakerLabel(speaker),
                                                style: context.typo.labelMedium
                                                    .copyWith(
                                                      color: colors.primary,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                              const SizedBox(width: 4),
                                              Icon(
                                                Icons.edit_rounded,
                                                size: 11,
                                                color: colors.primary
                                                    .withValues(alpha: 0.8),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    if (timestamp != null && hasAudio)
                                      _timestampPill(context, timestamp),
                                  ],
                                ),
                                const SizedBox(height: 4),
                              ],
                              SelectableText(
                                text,
                                style: context.typo.bodyMedium.copyWith(
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
          ),
        ],
      );
    });
  }

  void _showRenameSpeakerSheet(
    BuildContext context, {
    required String speaker,
    required int segmentIndex,
  }) {
    final textController = TextEditingController(text: _speakerLabel(speaker));
    controller.loadSpeakerSuggestions();
    var applyToAll = true;
    var saving = false;

    Get.bottomSheet<void>(
      StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final colors = sheetCtx.colors;

          Future<void> submit([String? overrideName]) async {
            if (saving) return;
            final next = (overrideName ?? textController.text).trim();
            if (next.isEmpty) return;
            setSheetState(() => saving = true);
            final ok = await controller.renameSpeaker(
              oldSpeaker: speaker,
              newSpeaker: next,
              segmentIndex: segmentIndex,
              applyToAll: applyToAll,
            );
            if (ok && sheetCtx.mounted) {
              Get.back();
            } else if (sheetCtx.mounted) {
              setSheetState(() => saving = false);
            }
          }

          return Container(
            padding: EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              Design.spacing.md,
              Design.spacing.screenPadding,
              Design.spacing.xl + MediaQuery.of(sheetCtx).viewInsets.bottom,
            ),
            decoration: BoxDecoration(
              color: colors.background,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(Design.spacing.radiusXLarge),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      height: 4,
                      width: 44,
                      decoration: BoxDecoration(
                        color: colors.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  SizedBox(height: Design.spacing.md),
                  Row(
                    children: [
                      AppNeumoSurface(
                        circle: true,
                        soft: true,
                        width: 40,
                        height: 40,
                        padding: EdgeInsets.zero,
                        child: Center(
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colors.primary.withValues(alpha: 0.14),
                            ),
                            child: Icon(
                              Icons.record_voice_over_rounded,
                              size: 16,
                              color: colors.primary,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: Design.spacing.sm),
                      Expanded(
                        child: Text(
                          AppLocales.atom.renameSpeakerTitle.tr,
                          style: sheetCtx.typo.headline4.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      AppNeumoPressable(
                        onTap: Get.back,
                        circle: true,
                        soft: true,
                        width: 34,
                        height: 34,
                        padding: EdgeInsets.zero,
                        child: Icon(
                          Design.icons.close,
                          size: 16,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: Design.spacing.md),
                  AppInputField(
                    controller: textController,
                    hint: AppLocales.atom.renameSpeakerHint.tr,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => setSheetState(() {}),
                    suffixIcon: textController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              textController.clear();
                              setSheetState(() {});
                            },
                            icon: Icon(
                              Design.icons.close,
                              size: 16,
                              color: colors.textMuted,
                            ),
                          )
                        : null,
                  ),
                  Obx(() {
                    final suggestions = controller.suggestedSpeakerNames(
                      speaker,
                    );
                    final loadingSuggestions =
                        controller.isLoadingSpeakerSuggestions.value;
                    if (suggestions.isEmpty && !loadingSuggestions) {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: Design.spacing.md),
                        Row(
                          children: [
                            Text(
                              AppLocales.atom.suggestedSpeakers.tr,
                              style: sheetCtx.typo.caption.copyWith(
                                color: colors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (loadingSuggestions) ...[
                              SizedBox(width: Design.spacing.xs),
                              SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.8,
                                  color: colors.primary,
                                ),
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: Design.spacing.sm),
                        Wrap(
                          spacing: Design.spacing.sm,
                          runSpacing: Design.spacing.sm,
                          children: suggestions.map((name) {
                            final isSelected =
                                textController.text.trim().toLowerCase() ==
                                name.toLowerCase();
                            return AppNeumoPressable(
                              onTap: () {
                                textController.text = name;
                                textController.selection =
                                    TextSelection.collapsed(
                                      offset: name.length,
                                    );
                                setSheetState(() {});
                              },
                              soft: true,
                              radius: 999,
                              padding: EdgeInsets.symmetric(
                                horizontal: Design.spacing.md,
                                vertical: 7,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isSelected
                                        ? Icons.check_circle_rounded
                                        : Icons.person_outline_rounded,
                                    size: 14,
                                    color: colors.primary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    name,
                                    style: sheetCtx.typo.labelMedium.copyWith(
                                      color: isSelected
                                          ? colors.primary
                                          : colors.textPrimary,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    );
                  }),
                  SizedBox(height: Design.spacing.md),
                  AppNeumoPressable(
                    onTap: () => setSheetState(() => applyToAll = !applyToAll),
                    soft: true,
                    radius: Design.spacing.radiusLarge,
                    padding: EdgeInsets.symmetric(
                      horizontal: Design.spacing.md,
                      vertical: Design.spacing.sm + 2,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          applyToAll
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 20,
                          color: applyToAll
                              ? colors.primary
                              : colors.textMuted,
                        ),
                        SizedBox(width: Design.spacing.sm),
                        Expanded(
                          child: Text(
                            AppLocales.atom.renameAllTurns.tr,
                            style: sheetCtx.typo.bodySmall.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: Design.spacing.lg),
                  AppButton(
                    text: AppLocales.common.save.tr,
                    isExpanded: true,
                    onPressed: saving ? null : () => submit(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      isScrollControlled: true,
    ).whenComplete(textController.dispose);
  }

  Widget _timestampPill(BuildContext context, Duration timestamp) {
    final colors = context.colors;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        controller.seekTo(timestamp);
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: Design.spacing.xs,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          _timecode(timestamp),
          style: context.typo.caption.copyWith(
            color: colors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Duration? _segmentTimestamp(dynamic segment) {
    if (segment is! Map) return null;
    final ms = segment['start_ms'] ?? segment['startMs'];
    if (ms is num && ms >= 0) return Duration(milliseconds: ms.round());
    final sec = segment['start'] ?? segment['start_sec'] ?? segment['start_time'];
    if (sec is num && sec >= 0) {
      return Duration(milliseconds: (sec * 1000).round());
    }
    return null;
  }

  Widget _buildNote(BuildContext context, AtomModel atom) {
    return Obx(() {
      if (controller.isEditingNote.value) {
        return _scrollableCard(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: controller.noteController,
                maxLines: null,
                minLines: 6,
                autofocus: true,
                style: context.typo.bodyMedium,
                decoration: InputDecoration(
                  hintText: AppLocales.atom.noNote.tr,
                  border: InputBorder.none,
                ),
              ),
              SizedBox(height: Design.spacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: controller.cancelEditingNote,
                    child: Text(
                      AppLocales.common.cancel.tr,
                      style: TextStyle(color: context.colors.textSecondary),
                    ),
                  ),
                  SizedBox(width: Design.spacing.sm),
                  TextButton(
                    onPressed: controller.isSavingNote.value
                        ? null
                        : controller.saveNote,
                    child: Text(
                      AppLocales.create.saveNote.tr,
                      style: TextStyle(
                        color: context.colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }

      final note = atom.note?.trim();
      if (note == null || note.isEmpty) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _emptyState(context, AppLocales.atom.noNote.tr),
            SizedBox(height: Design.spacing.md),
            Center(
              child: TextButton.icon(
                onPressed: controller.startEditingNote,
                icon: Icon(Design.icons.edit, size: 18),
                label: Text(AppLocales.atom.addNote.tr),
              ),
            ),
          ],
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _scrollableCard(context, _markdown(context, note)),
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              onPressed: controller.startEditingNote,
              icon: Icon(Design.icons.edit, size: 20),
              color: context.colors.primary,
            ),
          ),
        ],
      );
    });
  }

  // ===== Assets: supporting files (source recording excluded) =====

  Widget _buildAssets(BuildContext context, AtomModel atom) {
    final colors = context.colors;
    final files = controller.attachments;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        Design.spacing.screenPadding,
        Design.spacing.xs,
        Design.spacing.screenPadding,
        Design.spacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (files.isEmpty)
            AppGlassCard(
              padding: EdgeInsets.all(Design.spacing.xl),
              radius: Design.spacing.radiusXLarge,
              child: Column(
                children: [
                  SizedBox(
                    height: 48,
                    width: 48,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(
                          Design.icons.folder,
                          size: 44,
                          color: colors.textMuted,
                        ),
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Container(
                            height: 20,
                            width: 20,
                            decoration: BoxDecoration(
                              color: colors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Design.icons.add,
                              size: 14,
                              color: colors.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: Design.spacing.md),
                  Text(
                    AppLocales.ai.noAssets.tr,
                    style: context.typo.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: Design.spacing.xs),
                  Text(
                    AppLocales.atom.addFilesHint.tr,
                    textAlign: TextAlign.center,
                    style: context.typo.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            ...files.map(
              (asset) => Padding(
                padding: EdgeInsets.only(bottom: Design.spacing.sm),
                child: _buildAssetCard(context, asset),
              ),
            ),
          SizedBox(height: Design.spacing.md),
          AppNeumoPressable(
            onTap: controller.isUploadingAsset.value
                ? null
                : () => _showAddAssetSourceSheet(context),
            radius: 999,
            padding: EdgeInsets.symmetric(vertical: Design.spacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (controller.isUploadingAsset.value)
                  SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.primary,
                    ),
                  )
                else
                  Container(
                    height: 22,
                    width: 22,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Design.icons.add,
                      size: 14,
                      color: colors.onPrimary,
                    ),
                  ),
                SizedBox(width: Design.spacing.sm),
                Text(
                  files.isEmpty
                      ? AppLocales.atom.addFiles.tr
                      : AppLocales.ai.addMoreFiles.tr,
                  style: context.typo.labelLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Chooser sheet so iOS and Android users can pick either from their
  /// Photo Library or from the system Files browser.
  void _showAddAssetSourceSheet(BuildContext context) {
    final colors = context.colors;

    Get.bottomSheet(
      AppNeumoSurface(
        margin: EdgeInsets.all(Design.spacing.sm),
        radius: Design.spacing.radiusXLarge,
        padding: EdgeInsets.all(Design.spacing.md),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  height: 4,
                  width: 44,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              SizedBox(height: Design.spacing.md),
              Text(
                AppLocales.atom.addFiles.tr,
                style: context.typo.headline4.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: Design.spacing.md),
              _buildAssetSourceOption(
                context: context,
                icon: Icons.photo_library_outlined,
                title: AppLocales.atom.addFromPhotos.tr,
                subtitle: AppLocales.atom.addFromPhotosSub.tr,
                onTap: () {
                  Get.back();
                  controller.addAttachmentFromPhotos();
                },
              ),
              SizedBox(height: Design.spacing.sm),
              _buildAssetSourceOption(
                context: context,
                icon: Design.icons.folder,
                title: AppLocales.atom.addFromFiles.tr,
                subtitle: AppLocales.atom.addFromFilesSub.tr,
                onTap: () {
                  Get.back();
                  controller.addAttachmentFromFiles();
                },
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _buildAssetSourceOption({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final colors = context.colors;

    return AppNeumoPressable(
      onTap: onTap,
      radius: Design.spacing.radiusLarge,
      padding: EdgeInsets.all(Design.spacing.md),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: colors.primary),
          ),
          SizedBox(width: Design.spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.typo.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: context.typo.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Design.icons.rightArrow,
            size: Design.spacing.iconSmall,
            color: colors.textMuted,
          ),
        ],
      ),
    );
  }

  Widget _buildAssetCard(BuildContext context, AtomAssetModel asset) {
    final colors = context.colors;
    final accent = _assetAccent(context, asset);
    final size = _formatBytes(asset.sizeBytes);
    final ext = (asset.format.isNotEmpty ? asset.format : asset.type)
        .toUpperCase();

    return AppGlassCard(
      onTap: () => _openAsset(asset),
      padding: EdgeInsets.all(Design.spacing.md),
      radius: Design.spacing.radiusLarge,
      child: Row(
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _assetIcon(asset),
              size: Design.spacing.iconMedium,
              color: accent,
            ),
          ),
          SizedBox(width: Design.spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  asset.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.typo.labelMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  [
                    if (size.isNotEmpty) size,
                    if (ext.isNotEmpty) ext,
                  ].join(' . '),
                  style: context.typo.caption.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===== Bottom bar: history · Ask about this Atom =====

  Widget _buildBottomBar(BuildContext context, AtomModel atom) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Design.spacing.screenPadding,
        Design.spacing.sm,
        Design.spacing.screenPadding,
        Design.spacing.lg,
      ),
      child: AppAskButton(
        label: AppLocales.ai.askAboutThisAtom.tr,
        onTap: () async {
          await askWithNeuronPicker(
            atomId: atom.id,
            atomTitle: atom.title,
          );
        },
      ),
    );
  }

  // ===== Small pieces =====

  Future<void> _copyAtom(AtomModel atom) async {
    final parts = <String>[
      atom.title,
      if ((atom.note ?? '').trim().isNotEmpty) atom.note!.trim(),
      ..._summaryMarkdownBlocks(atom.summaryBlocks),
    ].where((e) => e.isNotEmpty);

    await Clipboard.setData(ClipboardData(text: parts.join('\n\n')));
    AppSnackbar.success(AppLocales.atom.copiedToClipboard.tr);
  }

  Future<void> _promptRename(BuildContext context, AtomModel atom) async {
    final textController = TextEditingController(text: atom.title);
    final next = await Get.dialog<String>(
      AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Design.spacing.radiusXLarge),
        ),
        title: Text(
          AppLocales.common.rename.tr,
          style: context.typo.headline4.copyWith(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          controller: textController,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: AppLocales.atom.name.tr),
          onSubmitted: (value) => Get.back(result: value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(AppLocales.common.cancel.tr),
          ),
          TextButton(
            onPressed: () => Get.back(result: textController.text.trim()),
            child: Text(AppLocales.common.save.tr),
          ),
        ],
      ),
    );

    final clean = next?.trim() ?? '';
    if (clean.isEmpty || clean == atom.title) return;
    await controller.renameAtom(clean);
  }

  Future<void> _openAsset(AtomAssetModel asset) async {
    final uri = Uri.tryParse(asset.url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _scrollableCard(BuildContext context, Widget child) {
    return RefreshIndicator(
      onRefresh: controller.loadAtom,
      color: context.colors.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          Design.spacing.screenPadding,
          Design.spacing.xs,
          Design.spacing.screenPadding,
          Design.spacing.md,
        ),
        // Let the card take the scroll view's max width without forcing
        // double.infinity through AppNeumoSurface (that can blow layout).
        child: SizedBox(
          width: double.infinity,
          child: AppGlassCard(
            padding: EdgeInsets.all(Design.spacing.lg),
            radius: Design.spacing.radiusXLarge,
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, String message) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Design.spacing.screenPadding,
        Design.spacing.xs,
        Design.spacing.screenPadding,
        0,
      ),
      child: AppGlassCard(
      padding: EdgeInsets.all(Design.spacing.xl),
      radius: Design.spacing.radiusXLarge,
      child: Column(
        children: [
          Icon(Design.icons.emptyBox, size: 36, color: colors.textMuted),
          SizedBox(height: Design.spacing.md),
          Text(
            AppLocales.atom.nothingHere.tr,
            style: context.typo.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: Design.spacing.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.typo.bodySmall.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    final colors = context.colors;

    return AppToneCard(
      title: AppLocales.atom.loadFailed.tr,
      subtitle: AppLocales.atom.pullToRetry.tr,
      leadingIcon: Design.icons.warning,
      tone: EAppToneCardTone.error,
      footer: SizedBox(
        width: double.infinity,
        child: TextButton(
          onPressed: controller.loadAtom,
          child: Text(
            AppLocales.atom.retry.tr,
            style: context.typo.labelMedium.copyWith(color: colors.error),
          ),
        ),
      ),
    );
  }

  // ===== Formatting / mapping helpers =====

  IconData _sourceIcon(String source) {
    switch (source.toLowerCase()) {
      case 'url':
        return Design.icons.link;
      case 'share':
        return Design.icons.shareIos;
      case 'asset':
        return Design.icons.mic;
      case 'meeting':
        return Design.icons.mic;
      default:
        return Design.icons.note;
    }
  }

  IconData _assetIcon(AtomAssetModel asset) {
    final format = asset.format.toLowerCase();
    final name = asset.name.toLowerCase();
    if (format == 'image') return Design.icons.imageFile;
    if (format == 'video') return Design.icons.videoFile;
    if (format == 'audio') return Design.icons.audioWave;
    if (name.endsWith('.pdf')) return Design.icons.pictureAsPdf;
    return Design.icons.docFile;
  }

  Color _assetAccent(BuildContext context, AtomAssetModel asset) {
    final colors = context.colors;
    final format = asset.format.toLowerCase();
    if (format == 'image') return colors.info;
    if (format == 'video') return colors.primary;
    if (format == 'audio') return colors.warning;
    if (asset.name.toLowerCase().endsWith('.pdf')) return colors.error;
    return colors.primary;
  }

  String _formatBytes(int? bytes) {
    if (bytes == null || bytes <= 0) return '';
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) return '${(bytes / 1024).round()} KB';
    return '$bytes B';
  }

  String _timecode(Duration value) {
    final hours = value.inHours;
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  String _dateTimeLabel(BuildContext context, DateTime value) {
    final l10n = MaterialLocalizations.of(context);
    final hh = value.hour.toString().padLeft(2, '0');
    final mm = value.minute.toString().padLeft(2, '0');
    return '${l10n.formatShortMonthDay(value)} · $hh:$mm';
  }

  String _compactDuration(int? secs) {
    if (secs == null || secs <= 0) return '';
    final h = secs ~/ 3600;
    final m = (secs % 3600) ~/ 60;
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m';
    return '${secs}s';
  }

  List<String> _summaryMarkdownBlocks(List<dynamic> blocks) {
    return blocks
        .map(_extractMarkdownText)
        .map((text) => text.trim())
        .where((text) => text.isNotEmpty)
        .toList();
  }

  String _extractMarkdownText(dynamic value) {
    if (value == null) return '';
    if (value is String) return value;
    if (value is num || value is bool) return value.toString();
    if (value is List) {
      return value
          .map(_extractMarkdownText)
          .where((text) => text.trim().isNotEmpty)
          .join('\n');
    }
    if (value is Map) {
      const priorityKeys = [
        'markdown',
        'text',
        'content',
        'body',
        'summary',
        'title',
        'description',
      ];
      final parts = <String>[];

      for (final key in priorityKeys) {
        if (value.containsKey(key)) {
          final text = _extractMarkdownText(value[key]);
          if (text.trim().isNotEmpty) {
            parts.add(text.trim());
          }
        }
      }

      for (final entry in value.entries) {
        if (priorityKeys.contains(entry.key)) continue;
        final text = _extractMarkdownText(entry.value);
        if (text.trim().isNotEmpty) {
          parts.add(text.trim());
        }
      }

      return parts.join('\n\n');
    }
    return value.toString();
  }

  String _segmentText(dynamic segment) {
    if (segment is String) return segment;
    if (segment is Map) {
      final speaker = segment['speaker']?.toString() ?? '';
      final text =
          segment['text']?.toString() ?? segment['content']?.toString() ?? '';
      if (speaker.isNotEmpty && text.isNotEmpty) return '$speaker: $text';
      return text.isNotEmpty ? text : segment.toString();
    }
    return segment.toString();
  }

  /// Raw turn text without a speaker prefix (the chip carries the speaker).
  String _segmentBody(dynamic segment) {
    if (segment is String) return segment;
    if (segment is Map) {
      return segment['text']?.toString() ??
          segment['content']?.toString() ??
          segment.toString();
    }
    return segment.toString();
  }

  String? _segmentSpeaker(dynamic segment) {
    if (segment is Map) {
      final speaker = segment['speaker']?.toString().trim();
      return (speaker == null || speaker.isEmpty) ? null : speaker;
    }
    return null;
  }

  /// True when the transcript carries real speaker turns (numbered labels)
  /// rather than the generic "Speaker" placeholder of un-diarized atoms.
  bool _hasDiarization(List<dynamic> segments) {
    for (final segment in segments) {
      final speaker = _segmentSpeaker(segment);
      if (speaker != null && speaker != 'Speaker') return true;
    }
    return false;
  }

  /// "Speaker 3" -> localized "ပြောသူ 3"; unnumbered labels stay as-is.
  String _speakerLabel(String speaker) {
    final number = RegExp(r'\d+').firstMatch(speaker)?.group(0) ?? '';
    final base = AppLocales.recording.speakerLabel.tr;
    return number.isEmpty ? speaker : '$base $number';
  }

  Widget _markdown(BuildContext context, String text) {
    final colors = context.colors;
    final base = context.typo.bodyMedium.copyWith(
      color: colors.textPrimary,
      height: 1.5,
    );

    return MarkdownBody(
      data: text,
      shrinkWrap: true,
      styleSheet: MarkdownStyleSheet(
        p: base,
        strong: base.copyWith(fontWeight: FontWeight.w700),
        em: base.copyWith(fontStyle: FontStyle.italic),
        h1: context.typo.headline2.copyWith(color: colors.textPrimary),
        h2: context.typo.headline3.copyWith(color: colors.textPrimary),
        h3: context.typo.headline4.copyWith(color: colors.textPrimary),
        listBullet: base,
        blockquote: base.copyWith(color: colors.textSecondary),
        code: context.typo.bodySmall.copyWith(color: colors.primary),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.icon,
    required this.onTap,
    this.size = 36,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onTap: onTap,
      child: AppNeumoSurface(
        circle: true,
        soft: true,
        width: size,
        height: size,
        padding: EdgeInsets.zero,
        child: Icon(
          icon,
          size: Design.spacing.iconSmall,
          color: colors.textSecondary,
        ),
      ),
    );
  }
}

class _NeumoPlayButton extends StatefulWidget {
  const _NeumoPlayButton({required this.isPlaying, required this.onTap});

  final bool isPlaying;
  final VoidCallback onTap;

  @override
  State<_NeumoPlayButton> createState() => _NeumoPlayButtonState();
}

class _NeumoPlayButtonState extends State<_NeumoPlayButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: AppNeumoSurface(
          circle: true,
          depth: _pressed ? ENeumoDepth.inset : ENeumoDepth.raised,
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(4),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.primary.withValues(
                alpha: widget.isPlaying ? 0.18 : 0.11,
              ),
              border: Border.all(
                color: colors.primary.withValues(
                  alpha: widget.isPlaying ? 0.35 : 0.22,
                ),
                width: 1,
              ),
            ),
            child: Icon(
              widget.isPlaying ? Design.icons.pause : Design.icons.play,
              size: Design.spacing.iconMedium,
              color: colors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Shows a check instead of the chevron — used by the category picker.
  final bool selected;

  /// Danger styling for destructive actions (delete).
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onTap: onTap,
      child: AppNeumoSurface(
        radius: Design.spacing.radiusLarge,
        padding: EdgeInsets.all(Design.spacing.md),
        child: Row(
          children: [
            Icon(
              icon,
              size: Design.spacing.iconSmall,
              color: destructive ? colors.error : colors.primary,
            ),
            SizedBox(width: Design.spacing.sm),
            Expanded(
              child: Text(
                label,
                style: context.typo.labelMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: destructive ? colors.error : null,
                ),
              ),
            ),
            Icon(
              selected ? Design.icons.check : Design.icons.rightArrow,
              size: Design.spacing.iconSmall,
              color: selected ? colors.primary : colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
