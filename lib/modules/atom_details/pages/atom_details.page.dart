import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/modules/home/home.dart';
import 'package:atomicos_mobile/modules/home/widgets/edit_reminder_sheet.dart';
import 'package:atomicos_mobile/modules/molecule/molecule.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/atom_details.controller.dart';

class AtomDetailsPage extends StatefulWidget {
  const AtomDetailsPage({super.key, this.controller});

  final AtomDetailsController? controller;

  @override
  State<AtomDetailsPage> createState() => _AtomDetailsPageState();
}

class _AtomDetailsPageState extends State<AtomDetailsPage> {
  late final AtomDetailsController controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    final rawArgId = args is Map
        ? args['atom_id']?.toString().trim()
        : (args is String ? args.trim() : null);
    final argAtomId = (rawArgId != null && rawArgId.isNotEmpty)
        ? rawArgId
        : Get.parameters['atom_id']?.trim();

    if (widget.controller != null) {
      controller = widget.controller!;
      _ownsController = false;
    } else if ((argAtomId == null || argAtomId.isEmpty) &&
        Get.isRegistered<AtomDetailsController>()) {
      controller = Get.find<AtomDetailsController>();
      _ownsController = false;
    } else {
      _ownsController = true;
      controller = AtomDetailsController(initialAtomId: argAtomId)
        ..onInit()
        ..onReady();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      controller.onClose();
    }
    super.dispose();
  }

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
                return const AppSkeletonList(itemCount: 3, itemHeight: 132);
              }
              final atom = controller.atom.value;
              if (atom == null || controller.hasError.value) {
                return Align(
                  alignment: Alignment.topCenter,
                  child: AppScrollView(
                    padding: EdgeInsets.all(Design.spacing.screenPadding),
                    child: _buildError(context),
                  ),
                );
              }
              return _buildContent(context, atom);
            }),
          ),
          Obx(() {
            final atom = controller.atom.value;
            if (atom == null ||
                controller.hasError.value ||
                controller.isAiProcessing ||
                controller.isFailed ||
                controller.isEditingNote.value) {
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
        Obx(() {
          final atom = controller.atom.value;
          final disabled = controller.isLoading.value ||
              atom == null ||
              controller.isAiProcessing ||
              controller.isSummaryPending;
          return _CircleButton(
            icon: Design.icons.more,
            disabled: disabled,
            onTap: disabled ? null : () => _showActions(context),
          );
        }),
      ],
    );
  }

  void _showActions(BuildContext context) {
    final atom = controller.atom.value;
    if (atom == null ||
        controller.isLoading.value ||
        controller.isAiProcessing ||
        controller.isSummaryPending) {
      return;
    }
    final colors = context.colors;

    AppBottomSheet.show<void>(
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              atom.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.typo.headline4.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: Design.spacing.md),
            Row(
              children: [
                Expanded(
                  child: _SheetQuickTile(
                    icon: Design.icons.shareIos,
                    label: AppLocales.atom.shareAction.tr,
                    onTap: () {
                      Get.back();
                      if (!requireOnline()) return;
                      _showShareSheet(context);
                    },
                  ),
                ),
                SizedBox(width: Design.spacing.sm),
                Expanded(
                  child: _SheetQuickTile(
                    icon: Design.icons.clipboard,
                    label: AppLocales.atom.copy.tr,
                    onTap: () {
                      Get.back();
                      _copyAtom(atom);
                    },
                  ),
                ),
              ],
            ),
            SizedBox(height: Design.spacing.sm),
            Row(
              children: [
                Expanded(
                  child: _SheetQuickTile(
                    icon: Design.icons.sparkles,
                    label: AppLocales.atom.followUpAction.tr,
                    onTap: () {
                      Get.back();
                      if (!requireOnline()) return;
                      _showFollowUpDraftSheet(context);
                    },
                  ),
                ),
                SizedBox(width: Design.spacing.sm),
                Expanded(
                  child: _SheetQuickTile(
                    icon: Design.icons.space,
                    label: AppLocales.atom.setCategory.tr,
                    onTap: () {
                      Get.back();
                      _pickCategory(context, atom);
                    },
                  ),
                ),
              ],
            ),
            Divider(
              height: Design.spacing.xl,
              thickness: 1,
              color: colors.border.withValues(alpha: 0.45),
            ),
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

    // Keep active lists in sync in-place without flashing skeleton loaders.
    MoleculeController.active?.removeAtomLocal(atom.id);
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().removeAtomLocal(atom.id);
    }
    if (Get.isRegistered<CategoryService>()) {
      Get.find<CategoryService>().adjustAtomCount(atom.categoryId, -1);
    }
    Get.back();
    AppSnackbar.success(AppLocales.atom.deleted.tr);
  }

  /// Category picker - 'No category' plus the current user's own list, with
  /// the atom's current choice checked. Mirrors the create-flow picker.
  void _pickCategory(BuildContext context, AtomModel atom) {
    final categoryService = Get.find<CategoryService>();

    AppBottomSheet.show<void>(
      maxHeightFraction: 0.65,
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
            SizedBox(height: Design.spacing.sm),
            Flexible(
              child: AppScrollView(
                padding: EdgeInsets.symmetric(vertical: Design.spacing.md),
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
                          icon: Design.icons.space,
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
    );
  }

  /// Tappable pill showing the atom's molecule - or a friendly prompt to
  /// assign one when uncategorized.
  Widget _buildCategoryChip(BuildContext context, AtomModel atom) {
    final categoryService = Get.find<CategoryService>();

    return Obx(() {
      // Force a read on every build - byId short-circuits when categoryId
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
        height: 44,
        radius: 999,
        padding: EdgeInsets.symmetric(horizontal: Design.spacing.md),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasMolecule ? Design.icons.space : Design.icons.add,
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
    final failed = controller.isFailed;
    final processing = controller.isAiProcessing;
    final summaryPending = controller.isSummaryPending;

    return Obx(() {
      final editingNote = controller.isEditingNote.value;
      final keyboardOpen = AppKeyboardInset.isOpen(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              keyboardOpen ? Design.spacing.sm : Design.spacing.lg,
              Design.spacing.screenPadding,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!editingNote && !keyboardOpen) ...[
                  _buildMeta(context, atom),
                  if (hasAudio) ...[
                    SizedBox(height: Design.spacing.lg),
                    _buildPlayerCard(context),
                  ],
                  if (failed) ...[
                    SizedBox(height: Design.spacing.lg),
                    _buildFailedCard(context),
                  ] else if (processing) ...[
                    SizedBox(height: Design.spacing.lg),
                    _buildProcessingCard(context),
                  ] else if (summaryPending) ...[
                    SizedBox(height: Design.spacing.lg),
                    _buildSummaryPendingCard(context),
                  ],
                  SizedBox(height: Design.spacing.lg),
                ],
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
    });
  }

  /// Shown while summary/transcript are still being generated - keeps the
  /// page calm, transparent (with client-computed stage & ETA), and never empty.
  Widget _buildProcessingCard(BuildContext context) {
    final colors = context.colors;
    return Obx(() {
      controller.etaTick.value;
      final stageIdx = controller.processingStageIndex;
      final stageLabel = stageIdx == 0
          ? AppLocales.atom.processingStagePreparing.tr
          : stageIdx == 1
          ? AppLocales.atom.processingStageTranscribing.tr
          : AppLocales.atom.processingStageSummarizing.tr;
      final remaining = controller.estimatedRemainingMinutes;
      final etaLabel = remaining > 0
          ? AppLocales.atom.processingEtaMins.trParams({'mins': '$remaining'})
          : AppLocales.atom.processingEtaSoon.tr;

      return AppNeumoSurface(
        padding: EdgeInsets.all(Design.spacing.lg),
        radius: Design.spacing.radiusLarge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Design.icons.sparkles,
                  size: Design.spacing.iconMedium,
                  color: colors.primary,
                ),
                SizedBox(width: Design.spacing.sm),
                Expanded(
                  child: Text(
                    AppLocales.atom.processingTitle.tr,
                    style: context.typo.headline4.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                AppLoading(
                  size: LoadingSize.small,
                  color: colors.primary,
                  strokeWidth: 2,
                ),
              ],
            ),
            SizedBox(height: Design.spacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    stageLabel,
                    style: context.typo.labelMedium.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  etaLabel,
                  style: context.typo.caption.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            SizedBox(height: Design.spacing.xs),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: controller.processingProgress,
                minHeight: 6,
                backgroundColor: colors.primary.withValues(alpha: 0.14),
                valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
              ),
            ),
            SizedBox(height: Design.spacing.sm),
            Text(
              AppLocales.atom.processingSafeToLeave.tr,
              style: context.typo.caption.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      );
    });
  }

  /// Shown when background AI processing failed - keeps audio safe and gives
  /// a one-tap retry instead of leaving the user staring at an empty state.
  Widget _buildFailedCard(BuildContext context) {
    final atom = controller.atom.value;
    final hasRecording = atom?.recordingId != null;
    final missingCredits =
        atom?.metadata[AtomKeys.failureReason]?.toString() ==
        AtomFailureReasons.insufficientCredits;

    return AppToneCard(
      title: missingCredits
          ? AppLocales.atom.failedCreditsTitle.tr
          : AppLocales.atom.failedTitle.tr,
      subtitle: missingCredits
          ? AppLocales.atom.failedCreditsSub.tr
          : AppLocales.atom.failedSub.tr,
      leadingIcon: Design.icons.error,
      tone: EAppToneCardTone.error,
      padding: EdgeInsets.all(Design.spacing.lg),
      footer: missingCredits
          ? Wrap(
              spacing: Design.spacing.sm,
              runSpacing: Design.spacing.xs,
              children: [
                AppButton(
                  text: AppLocales.atom.getCredits.tr,
                  onPressed: AppRoutes.toPayment,
                ),
                if (hasRecording)
                  Obx(
                    () => AppButton(
                      type: EButtonType.secondary,
                      text: AppLocales.atom.retry.tr,
                      onPressed: controller.isRetryingSummary.value
                          ? null
                          : () => controller.retrySummary(),
                    ),
                  ),
              ],
            )
          : hasRecording
          ? Obx(
              () => controller.isRetryingSummary.value
                  ? Center(
                      child: AppLoading(
                        size: LoadingSize.small,
                        color: context.colors.error,
                        strokeWidth: 2,
                      ),
                    )
                  : AppButton(
                      isExpanded: true,
                      text: AppLocales.atom.retry.tr,
                      onPressed: () => controller.retrySummary(),
                    ),
            )
          : null,
    );
  }

  /// Shown when the summary never landed even though the recording finished
  /// with a transcript - offers a one-tap retry.
  Widget _buildSummaryPendingCard(BuildContext context) {
    return AppToneCard(
      title: AppLocales.atom.processingTitle.tr,
      subtitle: AppLocales.atom.processingSub.tr,
      leadingIcon: Design.icons.sparkles,
      tone: EAppToneCardTone.primary,
      padding: EdgeInsets.all(Design.spacing.lg),
      footer: Obx(
        () => controller.isRetryingSummary.value
            ? Center(
                child: AppLoading(
                  size: LoadingSize.small,
                  color: context.colors.primary,
                  strokeWidth: 2,
                ),
              )
            : AppButton(
                isExpanded: true,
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
              atomSourceLabel(atom.source),
              style: context.typo.caption.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            if (speakers > 0) ...[
              SizedBox(width: Design.spacing.sm),
              Text(
                (speakers == 1
                        ? AppLocales.atom.speakersCountOne
                        : AppLocales.atom.speakersCount)
                    .trParams({'count': '$speakers'}),
                style: context.typo.caption.copyWith(
                  color: colors.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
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
          final startedAt = controller.meetingStartedAt.value;
          final normalizedStatus = atom.status.toLowerCase();
          final canEditMeetingDate =
              !atom.isMeeting &&
              normalizedStatus != 'processing' &&
              normalizedStatus != 'completed' &&
              atom.summaryBlocks.isEmpty;
          return Wrap(
            spacing: Design.spacing.sm,
            runSpacing: Design.spacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (startedAt != null && canEditMeetingDate)
                AppNeumoPressable(
                  onTap: () => _pickMeetingDate(context, startedAt),
                  soft: true,
                  height: 44,
                  radius: 999,
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.md,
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
                        _dateTimeLabel(context, startedAt),
                        overflow: TextOverflow.ellipsis,
                        style: context.typo.caption.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                )
              else if (startedAt != null)
                AppNeumoSurface(
                  soft: true,
                  height: 44,
                  radius: 999,
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.md,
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
                        _dateTimeLabel(context, startedAt),
                        overflow: TextOverflow.ellipsis,
                        style: context.typo.caption.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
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
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              _buildCategoryChip(context, atom),
            ],
          );
        }),
        if (atom.contacts.isNotEmpty) ...[
          SizedBox(height: Design.spacing.sm),
          Wrap(
            spacing: Design.spacing.sm,
            runSpacing: Design.spacing.xs,
            children: [
              for (final contact in atom.contacts.take(8))
                AppNeumoPressable(
                  onTap: () {
                    if (!requireOnline()) return;
                    final targetContactId = contact.contactId.isNotEmpty
                        ? contact.contactId
                        : contact.id;
                    if (targetContactId.isNotEmpty) {
                      showPersonBriefSheet(
                        context,
                        contactId: targetContactId,
                        fallbackName: contact.displayName,
                        fallbackEmail: contact.email,
                        moleculeId: atom.categoryId,
                      );
                      return;
                    }
                    final contactKey =
                        (contact.email.isNotEmpty
                                ? contact.email
                                : contact.displayName)
                            .trim()
                            .toLowerCase();
                    AppRoutes.toAi(
                      mode: 'ask',
                      moleculeId: atom.categoryId,
                      profileKey: 'one_on_one',
                      topicKey: 'contact:$contactKey',
                      contactName: contact.displayName,
                      roomTitle: contact.displayName,
                      initialPrompt: AppLocales.ai.recapPersonPrompt.trParams({
                        'name': contact.displayName,
                      }),
                      autoSend: true,
                    );
                  },
                  soft: true,
                  height: 36,
                  radius: 999,
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.sm + 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: contact.avatarUrl != null &&
                                  contact.avatarUrl!.isNotEmpty
                              ? Image.network(
                                  contact.avatarUrl!,
                                  width: 20,
                                  height: 20,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Center(
                                    child: Text(
                                      contact.displayName.isNotEmpty
                                          ? contact.displayName[0]
                                                .toUpperCase()
                                          : '?',
                                      style: context.typo.caption.copyWith(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: colors.primary,
                                      ),
                                    ),
                                  ),
                                )
                              : Center(
                                  child: Text(
                                    contact.displayName.isNotEmpty
                                        ? contact.displayName[0]
                                              .toUpperCase()
                                        : '?',
                                    style: context.typo.caption.copyWith(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: colors.primary,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 148),
                        child: Text(
                          contact.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.typo.caption.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (contact.rsvpStatus == 'accepted' ||
                          contact.rsvpStatus == 'tentative') ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: contact.rsvpStatus == 'accepted'
                                ? colors.primary
                                : colors.warning,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  // ===== Player card (the atom's source recording) =====

  Widget _buildPlayerCard(BuildContext context) {
    final colors = context.colors;

    return Obx(() {
      final total = controller.duration.value;
      final pos = controller.position.value;
      final buffered = controller.bufferedPosition.value;
      final scrubbing = controller.scrubbingMs.value;
      final buffering = controller.isAudioBuffering.value;
      final speed = controller.playbackSpeed.value;
      final speedLabel = speed == speed.roundToDouble()
          ? '${speed.toInt()}x'
          : '${speed}x';
      final totalMs = total.inMilliseconds;
      final maxMs = totalMs > 0 ? totalMs.toDouble() : 1.0;
      final activeMs = totalMs > 0
          ? (scrubbing ?? pos.inMilliseconds.toDouble()).clamp(0.0, maxMs)
          : 0.0;
      final bufferedMs = totalMs > 0
          ? buffered.inMilliseconds.toDouble().clamp(0.0, maxMs)
          : 0.0;
      final displayedDuration = Duration(milliseconds: activeMs.round());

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
                secondaryActiveTrackColor: colors.primary.withValues(
                  alpha: 0.28,
                ),
                inactiveTrackColor: colors.border.withValues(alpha: 0.6),
                thumbColor: colors.primary,
                overlayColor: colors.primary.withValues(alpha: 0.16),
              ),
              child: Slider(
                value: activeMs,
                secondaryTrackValue: bufferedMs,
                max: maxMs,
                onChangeStart: totalMs > 0 ? controller.beginScrub : null,
                onChanged: totalMs > 0 ? controller.updateScrub : null,
                onChangeEnd: totalMs > 0 ? controller.endScrub : null,
              ),
            ),
            SizedBox(height: Design.spacing.xs),
            Row(
              children: [
                _NeumoPlayButton(
                  isPlaying: controller.isPlaying.value,
                  isLoading: buffering,
                  onTap: controller.togglePlayback,
                ),
                SizedBox(width: Design.spacing.sm),
                _CircleButton(
                  icon: Design.icons.replay10,
                  size: 44,
                  onTap: () => controller.skip(-10),
                ),
                SizedBox(width: Design.spacing.xs),
                _CircleButton(
                  icon: Design.icons.forward10,
                  size: 44,
                  onTap: () => controller.skip(10),
                ),
                SizedBox(width: Design.spacing.sm),
                AppNeumoPressable(
                  onTap: controller.cyclePlaybackSpeed,
                  soft: true,
                  height: 44,
                  radius: 999,
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.md,
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      speedLabel,
                      style: context.typo.caption.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${_timecode(displayedDuration)} / ${_timecode(total)}',
                  style: context.typo.caption.copyWith(
                    color: colors.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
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
  /// tabs are hidden - testers asked for note atoms to drop them.
  List<int> _visibleTabIndexes(AtomModel atom) => [
    if (atom.summaryBlocks.isNotEmpty ||
        atom.proposedReminders.isNotEmpty ||
        atom.confirmedReminders.isNotEmpty)
      0,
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
    final visible = _visibleTabIndexes(atom);

    return Obx(
      () => AppTabBar<int>(
        radius: 999,
        value: _effectiveTab(atom),
        onChanged: controller.selectTab,
        items: visible
            .map(
              (index) => AppTabItem<int>(
                value: index,
                label: _tabs[index],
                showDot: index == 1 && atom.isDiarizing,
              ),
            )
            .toList(),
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
    final blocks = _summaryMarkdownBlocks(
      atom.summaryBlocks,
      atomTitle: atom.title,
    );
    final proposed = atom.proposedReminders;
    final confirmed = atom.confirmedReminders;
    if (blocks.isEmpty && proposed.isEmpty && confirmed.isEmpty) {
      return _emptyState(context, AppLocales.atom.noSummary.tr);
    }
    return _scrollableCard(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < blocks.length; index++)
            Padding(
              padding: EdgeInsets.only(
                bottom: index == blocks.length - 1 ? 0 : Design.spacing.lg,
              ),
              child: _markdown(context, blocks[index]),
            ),
          if (proposed.isNotEmpty) ...[
            if (blocks.isNotEmpty) SizedBox(height: Design.spacing.lg),
            _buildProposedRemindersCard(context, atom, proposed),
          ],
          if (confirmed.isNotEmpty) ...[
            if (blocks.isNotEmpty || proposed.isNotEmpty)
              SizedBox(height: Design.spacing.lg),
            _buildActionItemsSection(context, atom, confirmed),
          ],
          if (blocks.isNotEmpty) ...[
            SizedBox(height: Design.spacing.lg),
            _buildSummaryQuickActions(context, atom),
          ],
        ],
      ),
    );
  }

  Widget _buildProposedRemindersCard(
    BuildContext context,
    AtomModel atom,
    List<Map<String, dynamic>> proposed,
  ) {
    final colors = context.colors;

    return Container(
      padding: EdgeInsets.all(Design.spacing.md),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(Design.spacing.radiusMedium),
        border: Border.all(color: colors.primary.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Design.icons.bellActive,
                size: Design.spacing.iconSmall,
                color: colors.primary,
              ),
              SizedBox(width: Design.spacing.xs),
              Expanded(
                child: Text(
                  AppLocales.atom.proposedRemindersTitle.tr,
                  style: context.typo.labelLarge.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: Design.spacing.xs / 2),
          Text(
            AppLocales.atom.proposedRemindersHint.tr,
            style: context.typo.caption.copyWith(color: colors.textSecondary),
          ),
          SizedBox(height: Design.spacing.sm),
          for (final item in proposed)
            _buildProposedReminderRow(context, item),
          SizedBox(height: Design.spacing.md),
          Obx(() {
            final selectedCount = proposed
                .where(
                  (r) => controller.selectedProposedIds.contains(
                    r[ApiKeys.id]?.toString() ?? '',
                  ),
                )
                .length;
            final allSelected =
                selectedCount == proposed.length && proposed.isNotEmpty;
            final busy = controller.isConfirmingReminders.value;

            if (selectedCount == 0) {
              return AppButton(
                type: EButtonType.primary,
                isExpanded: true,
                text: AppLocales.atom.dismissAllReminders.tr,
                onPressed: busy ? null : controller.dismissAllProposedReminders,
              );
            }

            return Row(
              children: [
                Expanded(
                  child: AppButton(
                    type: EButtonType.primary,
                    icon: Design.icons.checkAll,
                    text: allSelected
                        ? AppLocales.atom.acceptAllReminders.tr
                        : AppLocales.atom.confirmReminders.trParams({
                            'count': '$selectedCount',
                          }),
                    onPressed: busy ? null : controller.confirmSelectedReminders,
                  ),
                ),
                SizedBox(width: Design.spacing.sm),
                AppButton(
                  type: EButtonType.text,
                  color: colors.textSecondary,
                  text: AppLocales.atom.dismissAllReminders.tr,
                  onPressed: busy ? null : controller.dismissAllProposedReminders,
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildProposedReminderRow(
    BuildContext context,
    Map<String, dynamic> item,
  ) {
    final colors = context.colors;
    final id = item[ApiKeys.id]?.toString() ?? '';
    final title = item[AtomKeys.title]?.toString() ?? '';
    final whenLabel = _formatReminderDueAt(item[AtomKeys.dueAt]);

    return Obx(() {
      final selected = controller.selectedProposedIds.contains(id);
      return Padding(
        padding: EdgeInsets.symmetric(vertical: Design.spacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: id.isEmpty
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      controller.toggleProposedSelection(id);
                    },
              borderRadius: BorderRadius.circular(Design.spacing.radiusSmall),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Center(
                  child: Container(
                    width: Design.spacing.iconSmall,
                    height: Design.spacing.iconSmall,
                    decoration: BoxDecoration(
                      color: selected ? colors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(Design.spacing.xs),
                      border: Border.all(
                        color: selected ? colors.primary : colors.textMuted,
                        width: 1.5,
                      ),
                    ),
                    child: selected
                        ? Icon(
                            Design.icons.listCheck,
                            size: Design.spacing.sm + Design.spacing.xs,
                            color: colors.onPrimary,
                          )
                        : null,
                  ),
                ),
              ),
            ),
            SizedBox(width: Design.spacing.xs),
            Expanded(
              child: InkWell(
                onTap: id.isEmpty
                    ? null
                    : () => _showEditReminderSheet(context, item),
                borderRadius: BorderRadius.circular(Design.spacing.radiusSmall),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: Design.spacing.xs / 2,
                    horizontal: Design.spacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: context.typo.bodySmall.copyWith(
                          color: selected
                              ? colors.textPrimary
                              : colors.textMuted,
                          decoration: selected
                              ? null
                              : TextDecoration.lineThrough,
                        ),
                      ),
                      if (whenLabel != null) ...[
                        SizedBox(height: Design.spacing.xs / 2),
                        Row(
                          children: [
                            Icon(
                              Design.icons.clock,
                              size: Design.spacing.sm + Design.spacing.xs,
                              color: colors.textSecondary,
                            ),
                            SizedBox(width: Design.spacing.xs / 2),
                            Text(
                              whenLabel,
                              style: context.typo.caption.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            AppButton(
              type: EButtonType.icon,
              icon: Design.icons.edit,
              color: colors.textMuted,
              onPressed: id.isEmpty
                  ? null
                  : () => _showEditReminderSheet(context, item),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildActionItemsSection(
    BuildContext context,
    AtomModel atom,
    List<Map<String, dynamic>> confirmed,
  ) {
    final colors = context.colors;

    return Container(
      padding: EdgeInsets.all(Design.spacing.md),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(Design.spacing.radiusLarge),
        border: Border.all(color: colors.primary.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppLocales.atom.actionItemsTitle.tr,
            style: context.typo.labelMedium.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: Design.spacing.sm),
          for (final item in confirmed)
            _buildActionItemRow(context, item),
        ],
      ),
    );
  }

  Widget _buildActionItemRow(BuildContext context, Map<String, dynamic> item) {
    final colors = context.colors;
    final id = item[ApiKeys.id]?.toString() ?? '';
    final title = item[AtomKeys.title]?.toString() ?? '';
    final completed = item[AtomKeys.completed] == true;
    final whenLabel = _formatReminderDueAt(item[AtomKeys.dueAt]);

    return Obx(() {
      final isBusy = controller.togglingReminderId.value == id;
      return Padding(
        padding: EdgeInsets.symmetric(vertical: Design.spacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: id.isEmpty || isBusy
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      controller.toggleReminder(id, !completed);
                    },
              borderRadius: BorderRadius.circular(Design.spacing.radiusSmall),
              child: Padding(
                padding: EdgeInsets.all(Design.spacing.xs / 2),
                child: Container(
                  width: Design.spacing.iconSmall,
                  height: Design.spacing.iconSmall,
                  decoration: BoxDecoration(
                    color: completed ? colors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(Design.spacing.xs),
                    border: Border.all(
                      color: completed ? colors.primary : colors.textMuted,
                      width: 1.5,
                    ),
                  ),
                  child: completed
                      ? Icon(
                          Design.icons.listCheck,
                          size: Design.spacing.sm + Design.spacing.xs,
                          color: colors.onPrimary,
                        )
                      : null,
                ),
              ),
            ),
            SizedBox(width: Design.spacing.xs),
            Expanded(
              child: InkWell(
                onTap: id.isEmpty || isBusy
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        controller.toggleReminder(id, !completed);
                      },
                borderRadius: BorderRadius.circular(Design.spacing.radiusSmall),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: Design.spacing.xs / 2,
                    horizontal: Design.spacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: context.typo.bodySmall.copyWith(
                          color: completed
                              ? colors.textMuted
                              : colors.textPrimary,
                          decoration: completed
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      if (whenLabel != null && !completed) ...[
                        SizedBox(height: Design.spacing.xs / 2),
                        Text(
                          whenLabel,
                          style: context.typo.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (!completed)
              AppButton(
                type: EButtonType.icon,
                icon: Design.icons.edit,
                color: colors.textMuted,
                onPressed: id.isEmpty
                    ? null
                    : () => _showEditReminderSheet(context, item),
              ),
          ],
        ),
      );
    });
  }

  Future<void> _showEditReminderSheet(
    BuildContext context,
    Map<String, dynamic> item,
  ) async {
    if (item[AtomKeys.completed] == true) return;
    final id = item[ApiKeys.id]?.toString() ?? '';
    if (id.isEmpty) return;

    await AppBottomSheet.show<void>(
      avoidKeyboard: true,
      maxHeightFraction: 0.72,
      scrollable: true,
      physics: const ClampingScrollPhysics(),
      child: EditReminderSheet(
        initialTitle: item[AtomKeys.title]?.toString() ?? '',
        initialDueLocal: AppDateTime.fromUtc(item[AtomKeys.dueAt]),
        onSave: (title, dueLocal) => controller.editReminder(
          reminderId: id,
          title: title,
          dueAtLocal: dueLocal,
        ),
        onDismiss: () => controller.dismissReminder(id),
      ),
    );
  }

  String? _formatReminderDueAt(dynamic rawDueAt) {
    final local = AppDateTime.fromUtc(rawDueAt);
    if (local == null) return null;
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} · $hour:$minute';
  }

  Widget _buildSummaryQuickActions(BuildContext context, AtomModel atom) {
    return Row(
      children: [
        Expanded(
          child: AppButton(
            type: EButtonType.secondary,
            text: AppLocales.atom.draftFollowUp.tr,
            icon: Design.icons.sparkles,
            onPressed: () => _showFollowUpDraftSheet(context),
          ),
        ),
        SizedBox(width: Design.spacing.sm),
        Expanded(
          child: AppButton(
            type: EButtonType.secondary,
            text: AppLocales.atom.shareNotes.tr,
            icon: Design.icons.shareIos,
            onPressed: () => _showShareSheet(context),
          ),
        ),
      ],
    );
  }

  Future<void> _showFollowUpDraftSheet(BuildContext context) async {
    await AppBottomSheet.show<void>(
      avoidKeyboard: true,
      maxHeightFraction: 0.78,
      child: _FollowUpDraftSheet(controller: controller),
    );
  }

  Future<void> _showShareSheet(BuildContext context) async {
    await AppBottomSheet.show<void>(
      maxHeightFraction: 0.65,
      child: Obx(() {
          final currentAtom = controller.atom.value;
          if (currentAtom == null) return const SizedBox.shrink();

          final colors = context.colors;
          final shareUrl = currentAtom.shareUrl ?? '';
          final isShared = shareUrl.isNotEmpty;
          final updating = controller.isUpdatingShare.value;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppLocales.atom.shareNotes.tr,
                style: context.typo.headline3,
              ),
              SizedBox(height: Design.spacing.md),
              AppButton(
                type: EButtonType.secondary,
                text: AppLocales.atom.copyCleanNotes.tr,
                icon: Design.icons.clipboard,
                isExpanded: true,
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: _buildCleanNotesMarkdown(currentAtom)),
                  );
                  AppSnackbar.success(AppLocales.atom.cleanNotesCopied.tr);
                },
              ),
              SizedBox(height: Design.spacing.lg),
              Text(
                AppLocales.atom.shareLinkTitle.tr,
                style: context.typo.labelLarge,
              ),
              SizedBox(height: Design.spacing.xs),
              Text(
                AppLocales.atom.shareLinkSub.tr,
                style: context.typo.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              SizedBox(height: Design.spacing.md),
              if (!isShared)
                AppButton(
                  text: AppLocales.atom.enableShareLink.tr,
                  icon: Design.icons.link,
                  isExpanded: true,
                  onPressed: updating ? null : controller.enableShare,
                )
              else ...[
                Container(
                  padding: EdgeInsets.all(Design.spacing.sm),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(
                      Design.spacing.radiusMedium,
                    ),
                  ),
                  child: SelectableText(
                    shareUrl,
                    style: context.typo.caption.copyWith(color: colors.primary),
                  ),
                ),
                SizedBox(height: Design.spacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        text: AppLocales.atom.copyShareLink.tr,
                        icon: Design.icons.clipboard,
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: shareUrl),
                          );
                          AppSnackbar.success(AppLocales.atom.shareLinkCopied.tr);
                        },
                      ),
                    ),
                    SizedBox(width: Design.spacing.sm),
                    Expanded(
                      child: AppButton(
                        type: EButtonType.secondary,
                        text: AppLocales.atom.openShareLink.tr,
                        icon: Design.icons.openLink,
                        onPressed: () => launchUrl(
                          Uri.parse(shareUrl),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: Design.spacing.xs),
                AppButton(
                  type: EButtonType.text,
                  color: colors.error,
                  text: AppLocales.atom.revokeShareLink.tr,
                  onPressed: updating
                      ? null
                      : () async {
                          final ok = await AppDialog.confirm(
                            context: context,
                            title: AppLocales.atom.revokeShareConfirmTitle.tr,
                            message: AppLocales.atom.revokeShareConfirmMsg.tr,
                            confirmLabel: AppLocales.atom.revokeShareLink.tr,
                            confirmColor: colors.error,
                            destructive: true,
                          );
                          if (ok) {
                            await controller.revokeShare();
                          }
                        },
                ),
              ],
            ],
          );
        }),
    );
  }

  String _buildCleanNotesMarkdown(AtomModel atom) {
    final lines = <String>['# ${atom.title}'];
    final blocks = _summaryMarkdownBlocks(
      atom.summaryBlocks,
      atomTitle: atom.title,
    );
    if (blocks.isNotEmpty) {
      lines.add('');
      lines.addAll(blocks);
    }
    final activeReminders = atom.confirmedReminders;
    if (activeReminders.isNotEmpty) {
      lines.add('');
      lines.add('## ${AppLocales.atom.actionItemsTitle.tr}');
      for (final item in activeReminders) {
        final done = item[AtomKeys.completed] == true ? 'x' : ' ';
        lines.add('- [$done] ${item[AtomKeys.title] ?? ''}');
      }
    }
    return lines.join('\n');
  }

  Future<void> _pickMeetingDate(BuildContext context, DateTime current) async {
    final pickedDate = await showAppDatePicker(
      context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !context.mounted) return;
    final pickedTime = await showAppTimePicker(
      context,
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
    final segments = atom.transcriptSegments;
    final diarized = _hasDiarization(segments);
    final showDiarizingBanner = atom.isDiarizing && !diarized;

    return Obx(() {
      final hasAudio = controller.audioUrl.value != null;

      return _scrollableCard(
        context,
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeOutCubic,
          child: Column(
            key: ValueKey<String>('${diarized}_$showDiarizingBanner'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showDiarizingBanner)
                Padding(
                  padding: EdgeInsets.only(bottom: Design.spacing.md),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: Design.spacing.md,
                      vertical: Design.spacing.sm + 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colors.primary.withValues(alpha: 0.22),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              colors.primary,
                            ),
                          ),
                        ),
                        SizedBox(width: Design.spacing.sm + 2),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocales.atom.identifyingSpeakers.tr,
                                style: context.typo.labelMedium.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                AppLocales.atom.identifyingSpeakersSub.tr,
                                style: context.typo.caption.copyWith(
                                  color: colors.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ...segments.asMap().entries.map((entry) {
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
                                        behavior: HitTestBehavior.opaque,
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
                                            horizontal: 10,
                                            vertical: 6,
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
                                              SizedBox(
                                                width: Design.spacing.xs,
                                              ),
                                              Icon(
                                                Design.icons.edit,
                                                size: Design.spacing.xs * 2.75,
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
                                SizedBox(height: Design.spacing.xs),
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
                      }),
            ],
          ),
        ),
      );
    });
  }

  void _showRenameSpeakerSheet(
    BuildContext context, {
    required String speaker,
    required int segmentIndex,
  }) {
    AtomContactModel? findMatchingContact(String candidate) {
      final normalized = candidate.trim().toLowerCase();
      if (normalized.isEmpty) return null;
      final contacts = controller.atom.value?.contacts ?? const [];
      for (final c in contacts) {
        final label = (c.speakerLabel ?? '').trim().toLowerCase();
        final name = c.displayName.trim().toLowerCase();
        if (label == normalized || name == normalized) {
          return c;
        }
      }
      return null;
    }

    final textController = TextEditingController(text: _speakerLabel(speaker));
    final initialMatch =
        findMatchingContact(speaker) ??
        findMatchingContact(textController.text);
    var prefilledEmail = initialMatch?.email.trim() ?? '';
    final emailController = TextEditingController(text: prefilledEmail);
    controller.loadSpeakerSuggestions();
    final ownerName = controller.currentOwnerDisplayName;
    var applyToAll = true;
    var isOwner =
        ownerName != null &&
        textController.text.trim().toLowerCase() == ownerName.toLowerCase();
    if (isOwner) {
      prefilledEmail = '';
      emailController.clear();
    }
    var saving = false;

    AppBottomSheet.show<void>(
      avoidKeyboard: true,
      maxHeightFraction: 0.85,
      scrollable: true,
      child: StatefulBuilder(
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
              isOwner: isOwner,
              email: isOwner ? null : emailController.text.trim(),
            );
            if (ok && sheetCtx.mounted) {
              Get.back();
            } else if (sheetCtx.mounted) {
              setSheetState(() => saving = false);
            }
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                              color: colors.neumoTinted,
                            ),
                            child: Icon(
                              Design.icons.voiceOver,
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
                        width: 44,
                        height: 44,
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
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AppNeumoPressable(
                      onTap: () {
                        final nextOwner = !isOwner;
                        isOwner = nextOwner;
                        if (nextOwner) {
                          final resolved =
                              ownerName ?? AppLocales.atom.meLabel.tr;
                          textController.text = resolved;
                          textController.selection = TextSelection.collapsed(
                            offset: resolved.length,
                          );
                          prefilledEmail = '';
                          emailController.clear();
                        }
                        setSheetState(() {});
                      },
                      soft: true,
                      radius: 999,
                      color: isOwner ? colors.neumoTinted : null,
                      padding: EdgeInsets.symmetric(
                        horizontal: Design.spacing.md,
                        vertical: Design.spacing.xs + 2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isOwner
                                ? Design.icons.checkCircle
                                : Design.icons.person,
                            size: 15,
                            color: colors.primary,
                          ),
                          SizedBox(width: Design.spacing.xs),
                          Text(
                            AppLocales.atom.thatsMe.tr,
                            style: sheetCtx.typo.labelMedium.copyWith(
                              color: isOwner
                                  ? colors.primary
                                  : colors.textPrimary,
                              fontWeight: isOwner
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: Design.spacing.sm),
                  AppInputField(
                    controller: textController,
                    hint: AppLocales.atom.renameSpeakerHint.tr,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (value) {
                      final trimmed = value.trim().toLowerCase();
                      final matchesOwner =
                          ownerName != null &&
                          trimmed == ownerName.toLowerCase();
                      if (!matchesOwner) isOwner = false;
                      setSheetState(() {});
                    },
                    suffixIcon: textController.text.isNotEmpty
                        ? AppButton(
                            type: EButtonType.icon,
                            onPressed: () {
                              textController.clear();
                              isOwner = false;
                              setSheetState(() {});
                            },
                            icon: Design.icons.close,
                            color: colors.textMuted,
                          )
                        : null,
                  ),
                  if (!isOwner) ...[
                    SizedBox(height: Design.spacing.sm),
                    AppInputField(
                      controller: emailController,
                      label: AppLocales.atom.emailOptional.tr,
                      hint: AppLocales.atom.emailOptionalHint.tr,
                      helper: prefilledEmail.isNotEmpty &&
                              emailController.text.trim().isNotEmpty
                          ? AppLocales.atom.linkedEmailChangeHint.tr
                          : null,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (_) => setSheetState(() {}),
                    ),
                  ],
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
                              AppLoading(
                                size: LoadingSize.small,
                                color: colors.primary,
                                strokeWidth: 1.8,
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
                                isOwner =
                                    ownerName != null &&
                                    name.trim().toLowerCase() ==
                                        ownerName.toLowerCase();
                                if (isOwner) {
                                  prefilledEmail = '';
                                  emailController.clear();
                                } else {
                                  final matched = findMatchingContact(name);
                                  final nextEmail = matched?.email.trim() ?? '';
                                  prefilledEmail = nextEmail;
                                  emailController.text = nextEmail;
                                  emailController.selection =
                                      TextSelection.collapsed(
                                        offset: nextEmail.length,
                                      );
                                }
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
                                        ? Design.icons.checkCircle
                                        : Design.icons.personOutline,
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
                              ? Design.icons.checkCircle
                              : Design.icons.radioUnchecked,
                          size: 20,
                          color: applyToAll ? colors.primary : colors.textMuted,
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
              );
        },
      ),
    ).whenComplete(() {
      textController.dispose();
      emailController.dispose();
    });
  }

  Widget _timestampPill(BuildContext context, Duration timestamp) {
    final colors = context.colors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        controller.seekTo(timestamp);
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: Design.spacing.sm,
          vertical: Design.spacing.xs,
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
            fontFeatures: const [FontFeature.tabularFigures()],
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
      final smartNotes = atom.smartNotes;
      if (controller.isEditingNote.value) {
        return _buildNoteEditor(context, atom, smartNotes);
      }

      final note = atom.note?.trim() ?? '';
      final generatingSmartNotes =
          controller.isAiProcessing && smartNotes.isEmpty;

      if (smartNotes.isEmpty && note.isEmpty && !generatingSmartNotes) {
        return RefreshIndicator(
          onRefresh: controller.loadAtom,
          color: context.colors.primary,
          child: AppScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              Design.spacing.md,
              Design.spacing.screenPadding,
              Design.spacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppEmptyState(
                  icon: Design.icons.note,
                  title: AppLocales.atom.noNote.tr,
                  subtitle: AppLocales.atom.notePlaceholder.tr,
                  primaryLabel: AppLocales.atom.addNote.tr,
                  primaryIcon: Design.icons.edit,
                  onPrimaryTap: controller.startEditingNote,
                ),
                SizedBox(height: Design.spacing.md),
                _buildNotesSeparationHint(
                  context,
                  AppLocales.atom.smartNotesHint.tr,
                ),
              ],
            ),
          ),
        );
      }

      return RefreshIndicator(
        onRefresh: controller.loadAtom,
        color: context.colors.primary,
        child: AppScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            Design.spacing.screenPadding,
            Design.spacing.md,
            Design.spacing.screenPadding,
            Design.spacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (smartNotes.isNotEmpty || generatingSmartNotes) ...[
                _buildSmartNotesCard(context, atom),
                SizedBox(height: Design.spacing.md),
              ],
              _buildManualNotesCard(context, note),
              SizedBox(height: Design.spacing.md),
              _buildNotesSeparationHint(
                context,
                AppLocales.atom.smartNotesHint.tr,
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildNoteEditor(
    BuildContext context,
    AtomModel atom,
    List<String> smartNotes,
  ) {
    final colors = context.colors;

    return LayoutBuilder(
      builder: (layoutContext, constraints) {
        final keyboardOpen = AppKeyboardInset.isOpen(layoutContext);
        final int minLines;
        if (keyboardOpen) {
          minLines = 5;
        } else {
          final reserved = smartNotes.isNotEmpty ? 430.0 : 230.0;
          final available = constraints.maxHeight.isFinite
              ? constraints.maxHeight - reserved
              : 200.0;
          minLines = (available / 22.0).floor().clamp(5, 18);
        }

        return AppScrollView(
          padding: EdgeInsets.fromLTRB(
            Design.spacing.screenPadding,
            Design.spacing.md,
            Design.spacing.screenPadding,
            Design.spacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!keyboardOpen && smartNotes.isNotEmpty)
                KeyedSubtree(
                  key: const ValueKey('smart_notes_compact'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSmartNotesCard(context, atom, compact: true),
                      SizedBox(height: Design.spacing.md),
                    ],
                  ),
                ),
              SizedBox(
                key: const ValueKey('note_editor_card'),
                width: double.infinity,
                child: AppGlassCard(
                  padding: EdgeInsets.all(Design.spacing.lg),
                  radius: Design.spacing.radiusXLarge,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Design.icons.note,
                            size: Design.spacing.iconSmall,
                            color: colors.textSecondary,
                          ),
                          SizedBox(width: Design.spacing.xs),
                          Expanded(
                            child: Text(
                              AppLocales.atom.yourNotes.tr,
                              style: context.typo.labelLarge.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: Design.spacing.sm),
                      AppInputField(
                        controller: controller.noteController,
                        focusNode: controller.noteFocusNode,
                        maxLines: null,
                        minLines: minLines,
                        autoFocus: false,
                        textCapitalization: TextCapitalization.sentences,
                        hint: AppLocales.atom.notePlaceholder.tr,
                        scrollPadding: const EdgeInsets.only(bottom: 96),
                      ),
                      SizedBox(height: Design.spacing.sm),
                      _buildNotesSeparationHint(
                        context,
                        AppLocales.atom.smartNotesEditHint.tr,
                      ),
                      SizedBox(height: Design.spacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AppButton(
                            type: EButtonType.text,
                            color: colors.textSecondary,
                            onPressed: controller.cancelEditingNote,
                            text: AppLocales.common.cancel.tr,
                          ),
                          SizedBox(width: Design.spacing.sm),
                          AppButton(
                            type: EButtonType.primary,
                            onPressed: controller.isSavingNote.value
                                ? null
                                : controller.saveNote,
                            text: AppLocales.create.saveNote.tr,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSmartNotesCard(
    BuildContext context,
    AtomModel atom, {
    bool compact = false,
  }) {
    final colors = context.colors;
    final items = atom.smartNotes;

    Widget buildBullets() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: EdgeInsets.only(
                bottom: i == items.length - 1 ? 0 : Design.spacing.xs + 2,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  SizedBox(width: Design.spacing.sm),
                  Expanded(
                    child: SelectableText(
                      items[i],
                      style: context.typo.bodyMedium.copyWith(height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    }

    return SizedBox(
      width: double.infinity,
      child: AppGlassCard(
        padding: EdgeInsets.all(Design.spacing.lg),
        radius: Design.spacing.radiusXLarge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Design.icons.sparkles,
                  size: Design.spacing.iconSmall,
                  color: colors.primary,
                ),
                SizedBox(width: Design.spacing.xs),
                Flexible(
                  child: Text(
                    AppLocales.atom.smartNotes.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.typo.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(width: Design.spacing.xs),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    AppLocales.atom.smartNotesAuto.tr,
                    style: context.typo.caption.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                if (!compact && items.isNotEmpty)
                  AppButton(
                    type: EButtonType.icon,
                    icon: Design.icons.clipboard,
                    color: colors.textSecondary,
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(
                          text: items.map((item) => '- $item').join('\n'),
                        ),
                      );
                      AppSnackbar.success(AppLocales.atom.smartNotesCopied.tr);
                    },
                  ),
              ],
            ),
            SizedBox(height: Design.spacing.sm),
            if (items.isEmpty)
              Row(
                children: [
                  AppLoading(
                    size: LoadingSize.small,
                    color: colors.primary,
                    strokeWidth: 2,
                  ),
                  SizedBox(width: Design.spacing.sm),
                  Expanded(
                    child: Text(
                      AppLocales.atom.smartNotesGenerating.tr,
                      style: context.typo.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              )
            else if (compact)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 148),
                child: AppScrollView(child: buildBullets()),
              )
            else
              buildBullets(),
          ],
        ),
      ),
    );
  }

  Widget _buildManualNotesCard(BuildContext context, String note) {
    final colors = context.colors;

    return SizedBox(
      width: double.infinity,
      child: AppGlassCard(
        padding: EdgeInsets.all(Design.spacing.lg),
        radius: Design.spacing.radiusXLarge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Design.icons.note,
                  size: Design.spacing.iconSmall,
                  color: colors.textSecondary,
                ),
                SizedBox(width: Design.spacing.xs),
                Expanded(
                  child: Text(
                    AppLocales.atom.yourNotes.tr,
                    style: context.typo.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: note.isEmpty
                      ? AppLocales.atom.addNote.tr
                      : AppLocales.atom.editNote.tr,
                  child: AppButton(
                    type: EButtonType.icon,
                    icon: Design.icons.edit,
                    color: colors.primary,
                    tooltip: note.isEmpty
                        ? AppLocales.atom.addNote.tr
                        : AppLocales.atom.editNote.tr,
                    onPressed: controller.startEditingNote,
                  ),
                ),
              ],
            ),
            SizedBox(height: Design.spacing.sm),
            if (note.isNotEmpty)
              _markdown(context, note)
            else
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: controller.startEditingNote,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: Design.spacing.xs),
                  child: Text(
                    AppLocales.atom.notePlaceholder.tr,
                    style: context.typo.bodyMedium.copyWith(
                      color: colors.textMuted,
                      height: 1.45,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotesSeparationHint(BuildContext context, String text) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: Design.spacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(Design.icons.info, size: 14, color: colors.textMuted),
          ),
          SizedBox(width: Design.spacing.xs),
          Expanded(
            child: Text(
              text,
              style: context.typo.caption.copyWith(
                color: colors.textMuted,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===== Assets: supporting files (source recording excluded) =====

  Widget _buildAssets(BuildContext context, AtomModel atom) {
    final colors = context.colors;

    return Obx(() {
      final files = controller.attachments;
      final pending = controller.pendingAttachmentUploads;

      return AppScrollView(
        padding: EdgeInsets.fromLTRB(
          Design.spacing.screenPadding,
          Design.spacing.lg + Design.spacing.xs,
          Design.spacing.screenPadding,
          Design.spacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in pending)
              Padding(
                padding: EdgeInsets.only(bottom: Design.spacing.sm),
                child: _buildPendingUploadCard(context, item),
              ),
            if (files.isEmpty && pending.isEmpty)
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
                    SizedBox(height: Design.spacing.xs),
                    Obx(
                      () => Text(
                        MediaUploadHelper.attachmentLimitHintText(),
                        textAlign: TextAlign.center,
                        style: context.typo.caption.copyWith(
                          color: colors.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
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
                    AppLoading(
                      size: LoadingSize.small,
                      color: colors.primary,
                      strokeWidth: 2,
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
    });
  }

  Widget _buildPendingUploadCard(
    BuildContext context,
    MediaUploadModel item,
  ) {
    final colors = context.colors;
    final isFailed = item.isFailed || item.needsFollowUp;
    final statusText = isFailed
        ? (item.errorMessage?.trim().isNotEmpty == true
              ? item.errorMessage!
              : AppLocales.media.uploadFailedRetry.tr)
        : item.state == MediaUploadConstants.stateProcessing
        ? AppLocales.media.processing.tr
        : AppLocales.media.uploading.tr;

    return AppNeumoSurface(
      radius: Design.spacing.radiusLarge,
      padding: EdgeInsets.all(Design.spacing.md),
      child: Row(
        children: [
          if (isFailed)
            Container(
              height: 36,
              width: 36,
              decoration: BoxDecoration(
                color: colors.error.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Design.icons.warning,
                size: Design.spacing.iconSmall,
                color: colors.error,
              ),
            )
          else
            SizedBox(
              height: 36,
              width: 36,
              child: Center(
                child: AppLoading(
                  size: LoadingSize.small,
                  color: colors.primary,
                  strokeWidth: 2.2,
                ),
              ),
            ),
          SizedBox(width: Design.spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.displayName.isNotEmpty ? item.displayName : item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.typo.labelMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  statusText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.typo.caption.copyWith(
                    color: isFailed ? colors.error : colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (isFailed) ...[
            SizedBox(width: Design.spacing.xs),
            AppButton(
              type: EButtonType.text,
              color: colors.primary,
              text: AppLocales.atom.retry.tr,
              onPressed: () => controller.retryAttachmentUpload(item.taskId),
            ),
            AppButton(
              type: EButtonType.icon,
              icon: Design.icons.close,
              color: colors.textMuted,
              onPressed: () => controller.removeAttachmentUpload(item.taskId),
            ),
          ],
        ],
      ),
    );
  }

  /// Chooser sheet so iOS and Android users can pick either from their
  /// Photo Library or from the system Files browser.
  void _showAddAssetSourceSheet(BuildContext context) {
    AppBottomSheet.show<void>(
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
            Text(
              AppLocales.atom.addFiles.tr,
              style: context.typo.headline4.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: Design.spacing.xs),
            Obx(
              () => Text(
                MediaUploadHelper.attachmentLimitHintText(),
                style: context.typo.caption.copyWith(
                  color: context.colors.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            SizedBox(height: Design.spacing.md),
            _buildAssetSourceOption(
              context: context,
              icon: Design.icons.gallery,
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
                  asset.readableTitle,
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

  // ===== Bottom bar: contextual suggestions + shared AppAskComposer =====

  Widget _buildBottomBar(BuildContext context, AtomModel atom) {
    final colors = context.colors;
    final chips = <(String, String)>[
      (AppLocales.ai.chipWhatMissed.tr, AppLocales.ai.chipWhatMissed.tr),
      (AppLocales.ai.chipDecisions.tr, AppLocales.ai.chipDecisions.tr),
      (AppLocales.ai.chipRisksNext.tr, AppLocales.ai.chipRisksNext.tr),
    ];

    final keyboardOpen = AppKeyboardInset.isOpen(context);

    return Padding(
      padding: EdgeInsets.only(
        top: Design.spacing.xs,
        bottom: keyboardOpen
            ? Design.spacing.xs
            : Design.spacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      child: Obx(() {
        final selectedSlash = controller.selectedInlineSlashCommands;
        final ready =
            controller.inlineAskDraft.value.trim().isNotEmpty ||
            selectedSlash.isNotEmpty;
        final presets = controller.filteredInlineSlashPresets;
        final showPalette =
            controller.showInlineSlashPalette && presets.isNotEmpty;

        return AppAskComposer(
          textController: controller.inlineAskController,
          focusNode: controller.inlineAskFocusNode,
          onChanged: controller.updateInlineAskDraft,
          onSend: controller.submitInlineAsk,
          onAttachTap: () {
            if (!requireOnline()) return;
            _showAddAssetSourceSheet(context);
          },
          hintText: AppLocales.ai.askAboutAtomHint.tr,
          isReady: ready,
          isListening: controller.isInlineListening,
          voiceLevel: controller.inlineVoiceLevel,
          listeningSeconds: controller.inlineListeningSeconds.value,
          maxListeningSeconds: VoiceDictationGuard.defaultMaxDurationSeconds,
          onVoiceTap: Get.isRegistered<SpeechService>()
              ? controller.toggleInlineListening
              : null,
          onVoiceCancel: Get.isRegistered<SpeechService>()
              ? controller.cancelInlineListening
              : null,
          voiceCancelLabel: AppLocales.common.cancel.tr,
          voiceAppendHint: AppLocales.ai.voiceAppendHint.tr,
          maxLines: 3,
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.screenPadding,
          ),
          contextChips: [
            for (final cmd in selectedSlash)
              AppComposerChip(
                icon: Design.icons.sparkles,
                label: cmd,
                accent: true,
                onRemove: () {
                  HapticFeedback.selectionClick();
                  controller.removeInlineSlashCommand(cmd);
                },
              ),
          ],
          showSlashPalette: showPalette,
          slashPaletteTitle: AppLocales.ai.slashPresetsTitle.tr,
          slashPresets: presets
              .map(
                (p) => AppSlashPresetItem(
                  key: p.key,
                  command: p.command,
                  name: p.name,
                  description: p.description,
                ),
              )
              .toList(growable: false),
          selectedSlashCommands: selectedSlash.toSet(),
          onSelectSlashPreset: controller.selectInlineSlashPreset,
          onCloseSlashPalette: controller.closeInlineSlashPalette,
          suggestionRail: showPalette
              ? null
              : SizedBox(
                  height: 44,
                  child: ShadowSafeScrollClip(
                    scrollDirection: Axis.horizontal,
                    child: ListView.separated(
                      clipBehavior: Clip.none,
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(
                        horizontal: Design.spacing.screenPadding,
                        vertical: 5,
                      ),
                      itemCount: chips.length,
                      separatorBuilder: (_, _) =>
                          SizedBox(width: Design.spacing.sm),
                      itemBuilder: (context, index) {
                        final (label, prompt) = chips[index];
                        return AppNeumoPressable(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            controller.appendInlineAskSuggestion(prompt);
                          },
                          soft: true,
                          height: 34,
                          radius: 999,
                          padding: EdgeInsets.symmetric(
                            horizontal: Design.spacing.md,
                          ),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              label,
                              style: context.typo.caption.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
        );
      }),
    );
  }

  // ===== Small pieces =====

  Future<void> _copyAtom(AtomModel atom) async {
    final parts = <String>[
      atom.title,
      if ((atom.note ?? '').trim().isNotEmpty) atom.note!.trim(),
      ..._summaryMarkdownBlocks(atom.summaryBlocks, atomTitle: atom.title),
    ].where((e) => e.isNotEmpty);

    await Clipboard.setData(ClipboardData(text: parts.join('\n\n')));
    AppSnackbar.success(AppLocales.atom.copiedToClipboard.tr);
  }

  Future<void> _promptRename(BuildContext context, AtomModel atom) async {
    final next = await AppDialog.prompt(
      context: context,
      title: AppLocales.common.rename.tr,
      hint: AppLocales.atom.name.tr,
      initialValue: atom.title,
      confirmLabel: AppLocales.common.save.tr,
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
      child: AppScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          Design.spacing.screenPadding,
          Design.spacing.lg + Design.spacing.xs,
          Design.spacing.screenPadding,
          Design.spacing.lg,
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
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Design.spacing.screenPadding,
        Design.spacing.md,
        Design.spacing.screenPadding,
        Design.spacing.md,
      ),
      child: AppEmptyState(
        icon: Design.icons.emptyBox,
        title: AppLocales.atom.nothingHere.tr,
        subtitle: message,
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    return AppToneCard(
      title: AppLocales.atom.loadFailed.tr,
      subtitle: AppLocales.atom.pullToRetry.tr,
      leadingIcon: Design.icons.warning,
      tone: EAppToneCardTone.error,
      footer: AppButton(
        type: EButtonType.primary,
        isExpanded: true,
        text: AppLocales.atom.retry.tr,
        onPressed: controller.loadAtom,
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

  List<String> _summaryMarkdownBlocks(
    List<dynamic> blocks, {
    String? atomTitle,
  }) {
    final cleaned = blocks
        .map(_extractMarkdownText)
        .map((text) => text.trim())
        .where((text) => text.isNotEmpty)
        .toList();
    if (cleaned.isEmpty || atomTitle == null || atomTitle.trim().isEmpty) {
      return cleaned;
    }

    cleaned[0] = _stripLeadingDuplicateTitle(cleaned[0], atomTitle);
    return cleaned.where((text) => text.isNotEmpty).toList();
  }

  String _stripLeadingDuplicateTitle(String markdown, String atomTitle) {
    final trimmed = markdown.trim();
    final targetTitle = _normalizeHeadingText(atomTitle);
    if (trimmed.isEmpty || targetTitle.isEmpty) return trimmed;

    final lines = trimmed.split('\n');
    if (_normalizeHeadingText(lines.first) == targetTitle) {
      return lines.skip(1).join('\n').trimLeft();
    }
    return trimmed;
  }

  String _normalizeHeadingText(String raw) {
    return raw
        .trim()
        .replaceAll(RegExp(r'^#{1,6}\s*'), '')
        .replaceAll(RegExp(r'[\*_`~]+'), '')
        .replaceAll(RegExp(r'[:.\s]+$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toLowerCase();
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

  /// Preserves Adj + Animal names (including "Blazing Fox 2") and custom names;
  /// only localizes legacy generic placeholders like "Speaker 3" or "Unknown 2".
  String _speakerLabel(String speaker) {
    final match = RegExp(
      r'^(?:speaker|unknown)\s+(\d+)$',
      caseSensitive: false,
    ).firstMatch(speaker.trim());
    if (match == null) return speaker;
    final base = AppLocales.recording.speakerLabel.tr;
    return '$base ${match.group(1)}';
  }

  Widget _markdown(BuildContext context, String text) {
    return AppMarkdown(data: text);
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.icon,
    required this.onTap,
    this.size = 44,
    this.disabled = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      enabled: !disabled && onTap != null,
      child: Opacity(
        opacity: disabled ? 0.35 : 1.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: disabled ? null : onTap,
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
        ),
      ),
    );
  }
}

class _NeumoPlayButton extends StatefulWidget {
  const _NeumoPlayButton({
    required this.isPlaying,
    this.isLoading = false,
    required this.onTap,
  });

  final bool isPlaying;
  final bool isLoading;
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
            child: widget.isLoading
                ? Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.primary,
                      ),
                    ),
                  )
                : Icon(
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

class _SheetQuickTile extends StatelessWidget {
  const _SheetQuickTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoPressable(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      height: 78,
      radius: Design.spacing.radiusLarge,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.md,
        vertical: Design.spacing.sm,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.primary.withValues(alpha: 0.12),
            ),
            child: Icon(
              icon,
              size: 18,
              color: colors.primary,
            ),
          ),
          SizedBox(height: Design.spacing.xs),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.typo.labelMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
        ],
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

  /// Shows a check instead of the chevron - used by the category picker.
  final bool selected;

  /// Danger styling for destructive actions (delete).
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = destructive ? colors.error : colors.primary;

    return AppNeumoPressable(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      soft: true,
      height: 54,
      radius: Design.spacing.radiusLarge,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.lg,
        vertical: Design.spacing.md,
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: tint,
          ),
          SizedBox(width: Design.spacing.md),
          Expanded(
            child: Text(
              label,
              style: context.typo.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: destructive ? colors.error : colors.textPrimary,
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
    );
  }
}

class _FollowUpDraftSheet extends StatefulWidget {
  const _FollowUpDraftSheet({required this.controller});

  final AtomDetailsController controller;

  @override
  State<_FollowUpDraftSheet> createState() => _FollowUpDraftSheetState();
}

class _FollowUpDraftSheetState extends State<_FollowUpDraftSheet> {
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  bool _loading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _hasError = false;
      });
    }
    final result = await widget.controller.generateFollowUpDraft();
    if (!mounted) return;
    setState(() {
      if (result != null) {
        _subjectController.text = result.subject;
        _bodyController.text = result.body;
        _hasError = false;
      } else {
        _hasError = true;
      }
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(AppLocales.atom.draftFollowUp.tr, style: context.typo.headline3),
        SizedBox(height: Design.spacing.md),
        if (_loading)
          const AppSkeletonList(itemCount: 2, itemHeight: 72)
        else if (_hasError)
          AppToneCard(
            title: AppLocales.atom.loadFailed.tr,
            leadingIcon: Design.icons.warning,
            tone: EAppToneCardTone.error,
            footer: AppButton(text: AppLocales.atom.retry.tr, onPressed: _load),
          )
        else ...[
          Flexible(
            child: AppScrollView(
              physics: const ClampingScrollPhysics(),
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.symmetric(vertical: Design.spacing.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppInputField(
                    label: AppLocales.atom.followUpSubject.tr,
                    hint: AppLocales.atom.followUpSubject.tr,
                    controller: _subjectController,
                    minLines: 2,
                    maxLines: 4,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                    SizedBox(height: Design.spacing.md),
                    AppInputField(
                      label: AppLocales.atom.followUpBody.tr,
                      hint: AppLocales.atom.followUpBody.tr,
                      controller: _bodyController,
                      minLines: 4,
                      maxLines: 10,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: Design.spacing.md),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    text: AppLocales.atom.copyMessage.tr,
                    icon: Design.icons.clipboard,
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(
                          text:
                              '${_subjectController.text.trim()}\n\n${_bodyController.text.trim()}',
                        ),
                      );
                      AppSnackbar.success(AppLocales.atom.followUpCopied.tr);
                    },
                  ),
                ),
                SizedBox(width: Design.spacing.sm),
                Expanded(
                  child: AppButton(
                    type: EButtonType.secondary,
                    text: AppLocales.atom.shareMessage.tr,
                    icon: Design.icons.shareIos,
                    onPressed: () async {
                      await SharePlus.instance.share(
                        ShareParams(
                          subject: _subjectController.text.trim(),
                          text: _bodyController.text.trim(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
      ],
    );
  }
}
