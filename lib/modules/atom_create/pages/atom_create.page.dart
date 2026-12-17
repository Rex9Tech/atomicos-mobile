import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/modules/ai/helpers/ask_with_neuron.helper.dart';
import 'package:atomicos_mobile/routes/app.routes.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../controllers/atom_create.controller.dart';

class AtomCreatePage extends GetView<AtomCreateController> {
  const AtomCreatePage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppPage(
      backgroundColor: colors.background,
      padding: EdgeInsets.zero,
      child: Column(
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
            child: ShadowSafeScrollClip(
              child: CustomScrollView(
                clipBehavior: Clip.none,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      Design.spacing.screenPadding,
                      Design.spacing.lg,
                      Design.spacing.screenPadding,
                      Design.spacing.md,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Obx(() => _buildBodyContent(context)),
                    ),
                  ),
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: _buildBottomBar(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        AppNeumoPressable(
          onTap: Get.back,
          circle: true,
          soft: true,
          width: 44,
          height: 44,
          padding: EdgeInsets.zero,
          child: Icon(
            Design.icons.backArrow,
            size: Design.spacing.iconSmall,
            color: colors.textSecondary,
          ),
        ),
        Expanded(
          child: Text(
            AppLocales.create.title.tr,
            textAlign: TextAlign.center,
            style: context.typo.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 44),
      ],
    );
  }

  Widget _buildBodyContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppLocales.create.heading.tr,
          style: context.typo.headline2.copyWith(fontWeight: FontWeight.w700),
        ),
        SizedBox(height: Design.spacing.xs),
        Text(
          controller.selectedMode.value == 'record'
              ? AppLocales.create.captureLiveSub.tr
              : AppLocales.create.headingSub.tr,
          style: context.typo.bodyMedium.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        SizedBox(height: Design.spacing.xl),
        if (!_isSubFlow) _buildModePicker(context),
        if (!_isSubFlow) SizedBox(height: Design.spacing.xl),
        if (controller.openedFromImport.value) _buildBackRow(context),
        if (controller.selectedMode.value == 'record')
          _buildRecordMode(context),
        if (controller.selectedMode.value == 'import')
          _buildImportMode(context),
        if (controller.selectedMode.value == 'upload') ...[
          _SectionHeader(title: AppLocales.create.uploadFile.tr),
          SizedBox(height: Design.spacing.sm),
          _buildUploadStage(context),
        ],
        if (controller.selectedMode.value == 'share') _buildShareMode(context),
        if (controller.selectedMode.value == 'note') _buildNoteMode(context),
        // Category attach: admin-managed chips, hidden while none exist or
        // during recording (recordings can be categorized after finishing).
        if (controller.selectedMode.value != 'record')
          _buildCategoryPicker(context),
      ],
    );
  }

  /// Tap-to-attach category picker for the atom being created (every user has
  /// their own list); the "＋ New" chip quick-adds a missing category.
  Widget _buildCategoryPicker(BuildContext context) {
    final categoryService = Get.find<CategoryService>();

    return Obx(() {
      final categories = categoryService.categories;

      return Padding(
        padding: EdgeInsets.only(top: Design.spacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(title: AppLocales.create.category.tr),
            SizedBox(height: Design.spacing.sm),
            Wrap(
              spacing: Design.spacing.sm,
              runSpacing: Design.spacing.sm,
              children: [
                for (final category in categories)
                  _CategoryChip(
                    label: category.name,
                    selected:
                        controller.selectedCategoryId.value == category.id,
                    onTap: () => controller.selectCategory(category.id),
                  ),
                _CategoryChip(
                  label: AppLocales.category.quickAdd.tr,
                  leadingIcon: Design.icons.add,
                  selected: false,
                  onTap: () => _showQuickAddCategory(context),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  /// Admin quick-add: name the category in a small dialog; it is created via
  /// the user endpoint and selected for the atom being created.
  Future<void> _showQuickAddCategory(BuildContext context) async {
    final name = await AppDialog.prompt(
      context: context,
      title: AppLocales.category.quickAdd.tr,
      hint: AppLocales.category.nameHint.tr,
      confirmLabel: AppLocales.category.add.tr,
    );

    final clean = name?.trim() ?? '';
    if (clean.isEmpty) return;
    await controller.quickAddCategory(clean);
  }

  bool get _isSubFlow =>
      ['upload', 'share', 'note'].contains(controller.selectedMode.value);

  Widget _buildBackRow(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: Design.spacing.sm),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => controller.selectMode('import'),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: Design.spacing.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Design.icons.backArrow,
                  size: Design.spacing.iconSmall,
                  color: context.colors.textSecondary,
                ),
                SizedBox(width: Design.spacing.xs),
                Text(
                  AppLocales.create.import.tr,
                  style: context.typo.labelMedium.copyWith(
                    color: context.colors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModePicker(BuildContext context) {
    return Obx(
      () => AppTabBar<String>(
        radius: 999,
        value: controller.selectedMode.value,
        onChanged: controller.selectMode,
        items: [
          AppTabItem(value: 'record', label: AppLocales.create.modeRecord.tr),
          AppTabItem(value: 'import', label: AppLocales.create.import.tr),
        ],
      ),
    );
  }

  Widget _buildImportMode(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ImportActionTile(
          icon: Design.icons.folder,
          title: AppLocales.create.uploadFile.tr,
          subtitle: AppLocales.create.uploadFileSub.tr,
          onTap: () => controller.selectMode('upload'),
        ),
        SizedBox(height: Design.spacing.sm),
        _ImportActionTile(
          icon: Design.icons.note,
          title: AppLocales.create.noteTitle.tr,
          subtitle: AppLocales.create.noteSub.tr,
          onTap: () => controller.selectMode('note'),
        ),
      ],
    );
  }

  Widget _buildShareMode(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStagePicker(
          context,
          labels: {
            'preview': AppLocales.create.stagePreview.tr,
            'choose': AppLocales.create.stageChoose.tr,
            'confirm': AppLocales.common.confirm.tr,
          },
          selected: controller.shareStage.value,
          onSelect: controller.selectShareStage,
        ),
        SizedBox(height: Design.spacing.lg),
        if (controller.shareStage.value == 'choose') ...[
          _SectionHeader(title: AppLocales.create.sharedItem.tr),
          SizedBox(height: Design.spacing.sm),
          _buildShareChoiceStage(context),
        ] else if (controller.shareStage.value == 'confirm')
          _buildShareConfirmStage(context)
        else
          _buildSharePreviewStage(context),
      ],
    );
  }

  Widget _buildNoteMode(BuildContext context) {
    final hasSummary = (controller.noteSummary.value ?? '').trim().isNotEmpty;
    final hasTasks = controller.noteTaskItems.isNotEmpty;
    final completedStages = <String>{
      if (hasSummary) 'summary',
      if (hasTasks) 'tasks',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStagePicker(
          context,
          labels: {
            'draft': AppLocales.create.stageDraft.tr,
            'summary': AppLocales.atom.summary.tr,
            'tasks': AppLocales.ai.resultTasks.tr,
          },
          selected: controller.noteStage.value,
          completed: completedStages,
          onSelect: controller.selectNoteStage,
        ),
        SizedBox(height: Design.spacing.lg),
        if (controller.noteStage.value == 'draft') ...[
          _SectionHeader(title: AppLocales.create.noteDraft.tr),
          SizedBox(height: Design.spacing.sm),
        ],
        controller.noteStage.value == 'summary'
            ? _buildNoteSummaryStage(context)
            : controller.noteStage.value == 'tasks'
            ? _buildNoteTasksStage(context)
            : _buildNoteDraftStage(context),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Design.spacing.screenPadding,
        Design.spacing.md,
        Design.spacing.screenPadding,
        Design.spacing.md + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Obx(
            () => controller.selectedMode.value == 'import'
                ? const SizedBox.shrink()
                : Padding(
                    padding: EdgeInsets.only(bottom: Design.spacing.sm),
                    child: AppButton(
                      isExpanded: true,
                      onPressed: controller.isSubmitting.value
                          ? null
                          : _handlePrimaryAction,
                      text: controller.isSubmitting.value
                          ? AppLocales.create.working.tr
                          : _primaryLabel(),
                    ),
                  ),
          ),
          Obx(() {
            final hint = switch (controller.selectedMode.value) {
              'import' => AppLocales.create.pickSourceHint.tr,
              'upload' => AppLocales.create.uploadModeHint.tr,
              'share' => AppLocales.create.sharedReviewHint.tr,
              'record' => AppLocales.create.recordModeHint.tr,
              _ => AppLocales.create.draftRefineHint.tr,
            };
            return ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                hint,
                style: context.typo.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            );
          }),
        ],
      ),
    );
  }

  String _primaryLabel() {
    switch (controller.selectedMode.value) {
      case 'record':
        return AppLocales.create.addNow.tr;
      case 'upload':
        return AppLocales.create.uploadAndCreate.tr;
      case 'share':
        return controller.shareStage.value == 'confirm'
            ? AppLocales.create.createFromShared.tr
            : AppLocales.create.continueLabel.tr;
      case 'note':
        return AppLocales.create.saveNote.tr;
      default:
        return AppLocales.create.import.tr;
    }
  }

  void _handlePrimaryAction() {
    if (controller.selectedMode.value == 'record') {
      AppRoutes.toLiveActivity();
      return;
    }

    if (controller.selectedMode.value == 'share' &&
        controller.shareStage.value != 'confirm') {
      controller.selectShareStage(
        controller.shareStage.value == 'preview' ? 'choose' : 'confirm',
      );
      return;
    }

    if (controller.selectedMode.value == 'upload') {
      controller.createFromUpload();
      return;
    }

    if (controller.selectedMode.value == 'note') {
      controller.createFromNote();
      return;
    }

    controller.createFromShare();
  }

  Widget _buildStagePicker(
    BuildContext context, {
    required Map<String, String> labels,
    required String selected,
    Set<String> completed = const {},
    required ValueChanged<String> onSelect,
  }) {
    final colors = context.colors;

    return Wrap(
      spacing: Design.spacing.sm,
      runSpacing: Design.spacing.sm,
      children: labels.entries
          .map(
            (entry) {
              final isSelected = selected == entry.key;
              final isDone = completed.contains(entry.key);
              return AppNeumoPressable(
                onTap: () => onSelect(entry.key),
                soft: true,
                height: 44,
                radius: 999,
                color: isSelected ? colors.neumoTinted : null,
                padding: EdgeInsets.symmetric(horizontal: Design.spacing.md),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isDone) ...[
                      Icon(
                        Design.icons.checkCircle,
                        size: 14,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      entry.value,
                      style: context.typo.bodySmall.copyWith(
                        color: isSelected
                            ? colors.primary
                            : colors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            },
          )
          .toList(),
    );
  }

  Widget _buildUploadStage(BuildContext context) {
    final colors = context.colors;
    final hasPickedFile = (controller.pickedUploadPath.value ?? '').isNotEmpty;

    return Column(
      // Stretch: without it the drop target hugs its content and sits
      // flush-left with a dead zone on the right (tester: "upload file is
      // not centered"). Full width keeps the box + chip rows centered.
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Obx(() {
          final uploads = Get.find<MediaUploadService>();
          final count = uploads.activeCount;
          if (count == 0) return const SizedBox.shrink();
          return Padding(
            padding: EdgeInsets.only(bottom: Design.spacing.md),
            child: Row(
              children: [
                const AppLoading(size: LoadingSize.small),
                SizedBox(width: Design.spacing.sm),
                Expanded(
                  child: Text(
                    AppLocales.create.uploadsInProgress
                        .trParams({'count': '$count'}),
                    style: context.typo.labelMedium.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
        GestureDetector(
          onTap: controller.pickUploadAsset,
          // Drop target reads as a recess you drop into; a picked file adds a
          // soft primary glow around the well instead of a border.
          child: AnimatedContainer(
            duration: Design.timers.short,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Design.spacing.radiusXLarge),
              boxShadow: hasPickedFile
                  ? <BoxShadow>[
                      BoxShadow(
                        color: colors.primary.withValues(alpha: 0.35),
                        blurRadius: 18,
                      ),
                    ]
                  : null,
            ),
            child: AppNeumoSurface(
              radius: Design.spacing.radiusXLarge,
              padding: EdgeInsets.all(Design.spacing.xl),
              child: Column(
                children: [
                  Container(
                    height: 64,
                    width: 64,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      hasPickedFile ? Design.icons.check : Design.icons.upload,
                      color: colors.primary,
                      size: Design.spacing.iconLarge,
                    ),
                  ),
                  SizedBox(height: Design.spacing.md),
                  Text(
                    hasPickedFile
                        ? (controller.pickedUploadName.value ??
                              AppLocales.create.attachedFile.tr)
                        : AppLocales.create.tapToBrowse.tr,
                    style: context.typo.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: Design.spacing.xs),
                  Text(
                    hasPickedFile
                        ? AppLocales.create.readyToUploadHint.tr
                        : AppLocales.create.pickFileHint.tr,
                    style: context.typo.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: Design.spacing.md),
        Wrap(
          spacing: Design.spacing.sm,
          runSpacing: Design.spacing.sm,
          alignment: WrapAlignment.center,
          children: [
            _SupportChip(
              icon: Design.icons.audioWave,
              label: AppLocales.create.chipAudio.tr,
            ),
            _SupportChip(
              icon: Design.icons.gallery,
              label: AppLocales.media.typeImage.tr,
            ),
            _SupportChip(icon: Design.icons.pictureAsPdf, label: 'PDF'),
            _SupportChip(
              icon: Design.icons.docFile,
              label: AppLocales.create.chipDocuments.tr,
            ),
          ],
        ),
        SizedBox(height: Design.spacing.xs),
        Obx(
          () => Text(
            MediaUploadHelper.createUploadLimitHintText(),
            textAlign: TextAlign.center,
            style: context.typo.caption.copyWith(
              color: colors.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecordMode(BuildContext context) {
    final colors = context.colors;

    return AppNeumoSurface(
      padding: EdgeInsets.all(Design.spacing.lg),
      radius: Design.spacing.radiusXLarge,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.neumoTinted,
            ),
            child: Icon(
              Design.icons.mic,
              size: Design.spacing.iconMedium,
              color: colors.primary,
            ),
          ),
          SizedBox(width: Design.spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocales.create.captureLive.tr,
                  style: context.typo.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: Design.spacing.xs),
                Text(
                  AppLocales.create.recordNowSub.tr,
                  style: context.typo.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSharePreviewStage(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocales.create.sharedPayload.tr,
          style: context.typo.labelLarge.copyWith(fontWeight: FontWeight.w700),
        ),
        SizedBox(height: Design.spacing.md),
        AppInputField(
          controller: controller.shareTextController,
          hint: AppLocales.create.pasteSharedHint.tr,
          minLines: 6,
          maxLines: 10,
          radius: Design.spacing.radiusLarge,
          textCapitalization: TextCapitalization.sentences,
          contentPadding: EdgeInsets.symmetric(
            horizontal: Design.spacing.md + 2,
            vertical: Design.spacing.md,
          ),
        ),
      ],
    );
  }

  Widget _buildShareChoiceStage(BuildContext context) {
    return Column(
      children: [
        _ImportActionTile(
          icon: Design.icons.clipboard,
          title: AppLocales.create.noteFromShare.tr,
          subtitle: AppLocales.create.noteFromShareSub.tr,
          onTap: () {
            final shared = controller.shareTextController.text.trim();
            if (shared.isNotEmpty) {
              controller.noteController.text = shared;
            }
            controller.selectMode('note');
          },
        ),
        SizedBox(height: Design.spacing.md),
        _ImportActionTile(
          icon: Design.icons.sparkles,
          title: AppLocales.create.askAboutThis.tr,
          subtitle: AppLocales.create.askAboutThisSub.tr,
          onTap: () {
            final shared = controller.shareTextController.text.trim();
            askWithNeuronPicker(initialPrompt: shared.isEmpty ? null : shared);
          },
        ),
        SizedBox(height: Design.spacing.md),
        _ImportActionTile(
          icon: Design.icons.folder,
          title: AppLocales.create.attachExisting.tr,
          subtitle: AppLocales.create.attachExistingSub.tr,
          onTap: () => controller.selectShareStage('confirm'),
        ),
      ],
    );
  }

  Widget _buildShareConfirmStage(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocales.create.readyToImport.tr,
          style: context.typo.labelLarge.copyWith(fontWeight: FontWeight.w700),
        ),
        SizedBox(height: Design.spacing.md),
        _ChoiceCard(
          title: AppLocales.create.destination.tr,
          subtitle: AppLocales.create.destinationSub.tr,
        ),
        SizedBox(height: Design.spacing.sm),
        _ChoiceCard(
          title: AppLocales.create.backendRoute.tr,
          subtitle: AppLocales.create.backendRouteSub.tr,
        ),
      ],
    );
  }

  Widget _buildNoteDraftStage(BuildContext context) {
    final hasDraft = controller.noteText.value.trim().isNotEmpty;
    final needsSummary = (controller.noteSummary.value ?? '').trim().isEmpty;
    final needsTasks = controller.noteTaskItems.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppInputField(
          controller: controller.noteController,
          hint: AppLocales.create.noteFieldHint.tr,
          minLines: 6,
          maxLines: 10,
          radius: Design.spacing.radiusLarge,
          textCapitalization: TextCapitalization.sentences,
          contentPadding: EdgeInsets.symmetric(
            horizontal: Design.spacing.md + 2,
            vertical: Design.spacing.md,
          ),
        ),
        if (hasDraft && (needsSummary || needsTasks)) ...[
          SizedBox(height: Design.spacing.md),
          Wrap(
            spacing: Design.spacing.sm,
            runSpacing: Design.spacing.sm,
            children: [
              if (needsSummary)
                _NoteActionChip(
                  icon: Design.icons.sparkles,
                  label: AppLocales.create.generateSummary.tr,
                  onTap: () => controller.selectNoteStage('summary'),
                ),
              if (needsTasks)
                _NoteActionChip(
                  icon: Design.icons.task,
                  label: AppLocales.create.extractTasks.tr,
                  onTap: () => controller.selectNoteStage('tasks'),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildNoteSummaryStage(BuildContext context) {
    return Obx(() {
      if (controller.isGeneratingSummary.value) {
        return Center(
          child: Padding(
            padding: EdgeInsets.all(Design.spacing.lg),
            child: const AppLoading(size: LoadingSize.small),
          ),
        );
      }
      final hasDraft = controller.noteText.value.trim().isNotEmpty;
      final summary = controller.noteSummary.value?.trim() ?? '';
      if (!hasDraft && summary.isEmpty) {
        return AppToneCard(
          title: AppLocales.atom.summary.tr,
          subtitle: AppLocales.create.writeNoteFirst.tr,
          leadingIcon: Design.icons.note,
          tone: EAppToneCardTone.neutral,
          onTap: () => controller.selectNoteStage('draft'),
        );
      }
      if (summary.isEmpty) {
        return _ImportActionTile(
          icon: Design.icons.sparkles,
          title: AppLocales.create.generateSummary.tr,
          subtitle: AppLocales.create.generateSummarySub.tr,
          onTap: controller.generateNoteSummary,
        );
      }
      final needsTasks = controller.noteTaskItems.isEmpty;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppToneCard(
            title: AppLocales.atom.summary.tr,
            subtitle: summary,
            tone: EAppToneCardTone.primary,
          ),
          SizedBox(height: Design.spacing.md),
          Wrap(
            spacing: Design.spacing.sm,
            runSpacing: Design.spacing.sm,
            children: [
              _NoteActionChip(
                icon: Design.icons.refresh,
                label: AppLocales.create.regenerate.tr,
                onTap: controller.generateNoteSummary,
              ),
              if (needsTasks)
                _NoteActionChip(
                  icon: Design.icons.task,
                  label: AppLocales.create.extractTasks.tr,
                  onTap: () => controller.selectNoteStage('tasks'),
                ),
            ],
          ),
        ],
      );
    });
  }

  Widget _buildNoteTasksStage(BuildContext context) {
    return Obx(() {
      if (controller.isExtractingTasks.value) {
        return Center(
          child: Padding(
            padding: EdgeInsets.all(Design.spacing.lg),
            child: const AppLoading(size: LoadingSize.small),
          ),
        );
      }
      final hasDraft = controller.noteText.value.trim().isNotEmpty;
      final tasks = controller.noteTaskItems;
      if (!hasDraft && tasks.isEmpty) {
        return AppToneCard(
          title: AppLocales.ai.resultTasks.tr,
          subtitle: AppLocales.create.writeNoteFirst.tr,
          leadingIcon: Design.icons.note,
          tone: EAppToneCardTone.neutral,
          onTap: () => controller.selectNoteStage('draft'),
        );
      }
      final needsSummary = (controller.noteSummary.value ?? '').trim().isEmpty;
      if (tasks.isEmpty) {
        if (controller.hasExtractedTasks.value) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppNeumoSurface(
                soft: true,
                radius: Design.spacing.radiusLarge,
                padding: EdgeInsets.all(Design.spacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.colors.neumoTinted,
                          ),
                          child: Icon(
                            Design.icons.checkCircle,
                            size: 18,
                            color: context.colors.textSecondary,
                          ),
                        ),
                        SizedBox(width: Design.spacing.sm),
                        Expanded(
                          child: Text(
                            AppLocales.create.noTasksTitle.tr,
                            style: context.typo.labelLarge.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: Design.spacing.xs),
                    Text(
                      AppLocales.create.noTasksSub.tr,
                      style: context.typo.bodySmall.copyWith(
                        color: context.colors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: Design.spacing.md),
              Wrap(
                spacing: Design.spacing.sm,
                runSpacing: Design.spacing.sm,
                children: [
                  _NoteActionChip(
                    icon: Design.icons.refresh,
                    label: AppLocales.create.rescanTasks.tr,
                    onTap: controller.extractNoteTasks,
                  ),
                  if (needsSummary)
                    _NoteActionChip(
                      icon: Design.icons.sparkles,
                      label: AppLocales.create.generateSummary.tr,
                      onTap: () => controller.selectNoteStage('summary'),
                    ),
                ],
              ),
            ],
          );
        }
        return _ImportActionTile(
          icon: Design.icons.task,
          title: AppLocales.create.extractTasks.tr,
          subtitle: AppLocales.create.extractTasksSub.tr,
          onTap: controller.extractNoteTasks,
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppNeumoSurface(
            soft: true,
            radius: Design.spacing.radiusLarge,
            padding: EdgeInsets.all(Design.spacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < tasks.length; i++) ...[
                  if (i > 0) SizedBox(height: Design.spacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        Design.icons.checkCircle,
                        size: 16,
                        color: context.colors.primary,
                      ),
                      SizedBox(width: Design.spacing.sm),
                      Expanded(
                        child: Text(
                          tasks[i],
                          style: context.typo.bodyMedium.copyWith(height: 1.4),
                        ),
                      ),
                      AppNeumoPressable(
                        onTap: () => controller.removeNoteTask(i),
                        circle: true,
                        soft: true,
                        width: 32,
                        height: 32,
                        padding: EdgeInsets.zero,
                        child: Icon(
                          Design.icons.close,
                          size: 14,
                          color: context.colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: Design.spacing.md),
          Wrap(
            spacing: Design.spacing.sm,
            runSpacing: Design.spacing.sm,
            children: [
              _NoteActionChip(
                icon: Design.icons.refresh,
                label: AppLocales.create.regenerate.tr,
                onTap: controller.extractNoteTasks,
              ),
              if (needsSummary)
                _NoteActionChip(
                  icon: Design.icons.sparkles,
                  label: AppLocales.create.generateSummary.tr,
                  onTap: () => controller.selectNoteStage('summary'),
                ),
            ],
          ),
        ],
      );
    });
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.leadingIcon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoPressable(
      onTap: onTap,
      soft: true,
      height: 44,
      radius: 999,
      color: selected ? colors.neumoTinted : null,
      padding: EdgeInsets.symmetric(horizontal: Design.spacing.md),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leadingIcon != null) ...[
            Icon(
              leadingIcon,
              size: Design.spacing.iconSmall,
              color: selected ? colors.primary : colors.textSecondary,
            ),
            SizedBox(width: Design.spacing.xs),
          ],
          Text(
            label,
            style: context.typo.labelMedium.copyWith(
              color: selected ? colors.primary : colors.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: context.typo.labelLarge.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _ImportActionTile extends StatelessWidget {
  const _ImportActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppToneCard(
      title: title,
      subtitle: subtitle,
      leadingIcon: icon,
      tone: EAppToneCardTone.primary,
      trailing: Icon(
        Design.icons.rightArrow,
        size: Design.spacing.iconMedium,
        color: context.colors.textSecondary,
      ),
      onTap: onTap,
    );
  }
}

class _NoteActionChip extends StatelessWidget {
  const _NoteActionChip({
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
      onTap: onTap,
      soft: true,
      height: 40,
      radius: 999,
      padding: EdgeInsets.symmetric(horizontal: Design.spacing.md),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colors.primary),
          SizedBox(width: Design.spacing.xs),
          Text(
            label,
            style: context.typo.bodySmall.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return AppToneCard(
      title: title,
      subtitle: subtitle,
      tone: EAppToneCardTone.neutral,
    );
  }
}

class _SupportChip extends StatelessWidget {
  const _SupportChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoSurface(
      soft: true,
      radius: 999,
      padding: EdgeInsets.symmetric(horizontal: Design.spacing.md, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: Design.spacing.iconSmall,
            color: colors.textSecondary,
          ),
          SizedBox(width: Design.spacing.xs),
          Text(
            label,
            style: context.typo.caption.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
