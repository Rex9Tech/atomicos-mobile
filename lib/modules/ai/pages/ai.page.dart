import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/config/config.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/modules/home/data/models/models.dart';
import 'package:atomicos_mobile/routes/app.routes.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../ai.dart';

class AiPage extends StatefulWidget {
  const AiPage({super.key});

  @override
  State<AiPage> createState() => _AiPageState();
}

class _AiPageState extends State<AiPage> {
  // The controller is OWNED by this page instance - deliberately not a GetX
  // route registration. GetX tears popped routes down lazily, so a fast
  // exit -> re-enter reused the dying instance and its disposal killed the
  // live composer (tester report: "Ask Atomic stuck on re-entry"). An owned
  // instance cannot be touched by route cleanup.
  late final AiController controller = AiController()
    ..onInit()
    ..onReady();

  List<String> get _tabs => [
    AppLocales.atom.summary.tr,
    AppLocales.atom.transcript.tr,
    AppLocales.atom.note.tr,
    AppLocales.atom.assets.tr,
  ];
  List<({String value, String label})> get _askFilters => [
    (value: 'All', label: AppLocales.ai.filterAll.tr),
    (value: 'Meetings', label: AppLocales.ai.filterMeetings.tr),
    (value: 'Links', label: AppLocales.ai.filterLinks.tr),
    (value: 'Notes', label: AppLocales.ai.filterNotes.tr),
  ];

  /// Tabs that actually have content - mirrors the atom-details page so a
  /// note atom's canvas shows Note + Assets only (tester: 'hide the summary
  /// and transcripts' when creating an atom from a note).
  List<int> _visibleDetailsTabIndexes() {
    final atom = controller.contextAtom.value;
    final messages = controller.messages;

    final hasSummary = atom != null
        ? atom.summaryBlocks.isNotEmpty
        : messages.any(
            (m) =>
                !m.isUser && m.id != 'welcome' && m.content.trim().isNotEmpty,
          );
    final hasTranscript = atom != null
        ? atom.transcriptSegments.isNotEmpty
        : messages.any((m) => m.id != 'welcome');

    return [if (hasSummary) 0, if (hasTranscript) 1, 2, 3];
  }

  @override
  void dispose() {
    controller.onClose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isAskMode) {
        return AppPage(
          backgroundColor: context.colors.background,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              // Pinned chat header - stays visible while the conversation
              // scrolls (tester report: it vanished at the end of long
              // threads because it lived inside the scroll view).
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                child: _buildAskTopBar(context),
              ),
              Expanded(
                child: controller.isWorkspaceEmptyLocked.value
                    ? _buildEmptyWorkspaceUnlock(context)
                    : Stack(
                        children: [
                          AppScrollView(
                            controller: controller.scrollController,
                            physics: const BouncingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            ),
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                            child: _buildAskFlow(context),
                          ),
                          Positioned(
                            right: 14,
                            bottom: 10,
                            child: Obx(() {
                              final visible =
                                  controller.showAskResultPreview &&
                                  controller.showScrollToBottom.value;
                              return IgnorePointer(
                                ignoring: !visible,
                                child: AnimatedOpacity(
                                  opacity: visible ? 1.0 : 0.0,
                                  duration: const Duration(milliseconds: 180),
                                  child: AnimatedScale(
                                    scale: visible ? 1.0 : 0.85,
                                    duration: const Duration(milliseconds: 180),
                                    curve: Curves.easeOutCubic,
                                    child: AppNeumoPressable(
                                      onTap: () =>
                                          controller.scrollToBottom(force: true),
                                      circle: true,
                                      width: 38,
                                      height: 38,
                                      padding: EdgeInsets.zero,
                                      child: Icon(
                                        Design.icons.chevronDown,
                                        size: 20,
                                        color: context.colors.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
              ),
              if (!controller.isWorkspaceEmptyLocked.value)
                _buildAskComposer(context),
            ],
          ),
        );
      }

      if (controller.isMeetingWorkspace) {
        return AppPage(
          backgroundColor: context.colors.background,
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
                child: _buildMeetingWorkspaceHeader(context),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    Design.spacing.screenPadding,
                    Design.spacing.lg,
                    Design.spacing.screenPadding,
                    0,
                  ),
                  child: _buildMeetingWorkspaceCanvas(context),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  Design.spacing.screenPadding,
                  Design.spacing.md,
                  Design.spacing.screenPadding,
                  Design.spacing.screenPadding,
                ),
                child: SafeArea(
                  top: false,
                  child: _buildRecordingDock(context),
                ),
              ),
            ],
          ),
        );
      }

      // Only tabs with real content - note atoms drop Summary/Transcript
      // (mirrors the atom-details page; testers: 'hide the summary and
      // transcripts' when creating an atom from a note).
      final visibleTabs = _visibleDetailsTabIndexes();

      return DefaultTabController(
        length: visibleTabs.length,
        child: AppPage(
          backgroundColor: context.colors.background,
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
                child: Column(
                  children: [
                    _buildDetailsTopBar(context),
                    SizedBox(height: Design.spacing.lg),
                    _buildAudioCard(context),
                    SizedBox(height: Design.spacing.lg),
                    _buildTabs(context, visibleTabs),
                    SizedBox(height: Design.spacing.lg),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.screenPadding,
                  ),
                  child: _showRecordingPreviewState
                      ? _buildRecordingCanvas(context)
                      : _buildTabContent(context, visibleTabs),
                ),
              ),
              _buildDetailsComposer(context),
            ],
          ),
        ),
      );
    });
  }

  bool get _showRecordingPreviewState => controller.hasRecordingPreview;

  Widget _buildMeetingWorkspaceHeader(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Design.icons.atomAdd,
              size: Design.spacing.iconSmall,
              color: colors.textSecondary,
            ),
            SizedBox(width: Design.spacing.sm),
            Text(
              AppConfig.appName,
              style: context.typo.labelLarge.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const Spacer(),
        AppNeumoPressable(
          onTap: Get.back,
          circle: true,
          soft: true,
          width: 44,
          height: 44,
          padding: EdgeInsets.zero,
          child: Icon(
            Design.icons.close,
            size: Design.spacing.iconSmall,
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildMeetingWorkspaceCanvas(BuildContext context) {
    final colors = context.colors;

    return AppNeumoSurface(
      width: double.infinity,
      radius: Design.spacing.radiusXLarge,
      padding: EdgeInsets.all(Design.spacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRecordingStagePicker(context),
          SizedBox(height: Design.spacing.md),
          Text(
            AppLocales.ai.meetingNoteHint.tr,
            style: context.typo.bodyLarge.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: Design.spacing.md),
          Expanded(
            child: controller.isRecordingProcessing
                ? _buildRecordingStatusPanel(
                    context,
                    title: AppLocales.ai.processingMeeting.tr,
                    subtitle: AppLocales.ai.processingMeetingSub.tr,
                    icon: Design.icons.sparkles,
                  )
                : controller.isRecordingComplete
                ? _buildRecordingStatusPanel(
                    context,
                    title: AppLocales.ai.meetingReady.tr,
                    subtitle: AppLocales.ai.meetingReadySub.tr,
                    icon: Design.icons.success,
                  )
                : TextField(
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    controller: controller.textController,
                    onChanged: controller.updateAskDraft,
                    expands: true,
                    minLines: null,
                    maxLines: null,
                    textAlignVertical: TextAlignVertical.top,
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      hintText: '',
                      filled: true,
                    fillColor: Colors.transparent,
                    border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      suffixIconConstraints: const BoxConstraints(),
                    ),
                    style: context.typo.bodyMedium.copyWith(height: 1.45),
                  ),
          ),
          if (controller.isRecordingPaused) ...[
            SizedBox(height: Design.spacing.md),
            _buildRecordingStatusPanel(
              context,
              title: AppLocales.ai.recordingPausedTitle.tr,
              subtitle: AppLocales.ai.recordingPausedSub.tr,
              icon: Design.icons.pause,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAskFlow(BuildContext context) {
    if (controller.showAskResultPreview) {
      return _buildAskConversation(context);
    }

    if (controller.showAskSourceResults) {
      return _buildAskContextPicker(context);
    }

    return _buildAskLanding(context);
  }

  Widget _buildAskLanding(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(Design.spacing.lg),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(colors.neumo, colors.primary, 0.08)!,
                colors.neumo,
              ],
            ),
            borderRadius: BorderRadius.circular(Design.spacing.radiusXLarge),
            border: Border.all(
              color: colors.primary.withValues(alpha: 0.14),
              width: 1,
            ),
            boxShadow: colors.neumoShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppNeumoSurface(
                    circle: true,
                    soft: true,
                    width: 44,
                    height: 44,
                    padding: EdgeInsets.zero,
                    child: Center(
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.primary.withValues(alpha: 0.14),
                        ),
                        child: Icon(
                          Design.icons.brain,
                          size: 19,
                          color: colors.primary,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: Design.spacing.md),
                  Expanded(
                    child: _askTitleText(
                      context,
                      style: context.typo.headline3.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: Design.spacing.sm + 2),
              Text(
                AppLocales.ai.askSubtitle.tr,
                style: context.typo.bodyMedium.copyWith(
                  color: colors.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: Design.spacing.xl),
        _buildAskCommandGrid(context),
        SizedBox(height: Design.spacing.lg),
        Obx(() {
          final preview = controller.attachmentName.value;
          if (preview == null || preview.isEmpty) {
            return const SizedBox.shrink();
          }

          return Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.only(bottom: Design.spacing.md),
              child: _ComposerChip(
                icon: Design.icons.attachment,
                label: preview,
                onRemove: controller.clearAskAttachment,
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAskCommandGrid(BuildContext context) {
    final colors = context.colors;
    final items = _buildAskActionItems();
    final accents = [
      colors.primary,
      colors.info,
      colors.success,
      colors.warning,
    ];

    Widget tileFor(int index, {bool wide = false}) {
      final item = items[index];
      return _AskCommandTile(
        icon: item.icon,
        accent: accents[index % accents.length],
        label: item.label,
        subtitle: item.subtitle,
        wide: wide,
        onTap: () {
          final hasContext =
              controller.contextMolecule.value != null ||
              controller.contextAtom.value != null ||
              (controller.currentMoleculeName.value?.isNotEmpty ?? false);
          if (hasContext) {
            controller.runAskAction(item.label);
          } else {
            controller.applyPromptSuggestion(item.label);
            controller.handleSend();
          }
        },
      );
    }

    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      if (i + 1 < items.length) {
        rows.add(
          Padding(
            padding: EdgeInsets.only(bottom: Design.spacing.md),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: tileFor(i)),
                  SizedBox(width: Design.spacing.md),
                  Expanded(child: tileFor(i + 1)),
                ],
              ),
            ),
          ),
        );
      } else {
        rows.add(
          Padding(
            padding: EdgeInsets.only(bottom: Design.spacing.md),
            child: tileFor(i, wide: true),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }

  Widget _buildAskContextPicker(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppLocales.ai.chooseContext.tr,
          style: context.typo.headline3.copyWith(fontWeight: FontWeight.w700),
        ),
        SizedBox(height: Design.spacing.xs),
        Text(
          AppLocales.ai.chooseContextSub.tr,
          style: context.typo.bodyMedium.copyWith(color: colors.textSecondary),
        ),
        SizedBox(height: Design.spacing.lg),
        AppGlassCard(
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.md,
            vertical: Design.spacing.sm,
          ),
          radius: Design.spacing.radiusLarge,
          child: Row(
            children: [
              Icon(
                Design.icons.search,
                size: Design.spacing.iconSmall,
                color: colors.textMuted,
              ),
              SizedBox(width: Design.spacing.sm),
              Expanded(
                child: TextField(
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  controller: controller.searchContextController,
                  onChanged: (value) => controller.loadContextAtoms(value),
                  decoration: InputDecoration(
                    isDense: true,
                    isCollapsed: true,
                    filled: true,
                    fillColor: Colors.transparent,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: AppLocales.ai.searchAtomsHint.tr,
                    hintStyle: context.typo.bodySmall.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: Design.spacing.md),
        Obx(() {
          final filter = controller.contextFilter.value ?? 'All';
          return Wrap(
            spacing: Design.spacing.xs,
            runSpacing: Design.spacing.xs,
            children: _askFilters
                .map(
                  (entry) => _AskFilterChip(
                    label: entry.label,
                    selected: entry.value == filter,
                    onTap: () => controller.setContextFilter(entry.value),
                  ),
                )
                .toList(),
          );
        }),
        SizedBox(height: Design.spacing.lg),
        Obx(() {
          if (controller.isLoadingContext.value) {
            return Padding(
              padding: EdgeInsets.symmetric(vertical: Design.spacing.xxl),
              child: const Center(child: AppLoading(size: LoadingSize.small)),
            );
          }

          final atoms = controller.filteredContextAtoms;
          if (atoms.isEmpty) {
            return AppGlassCard(
              padding: EdgeInsets.all(Design.spacing.xl),
              radius: Design.spacing.radiusXLarge,
              child: Column(
                children: [
                  Icon(Design.icons.atomAdd, size: 36, color: colors.textMuted),
                  SizedBox(height: Design.spacing.md),
                  Text(
                    AppLocales.ai.noAtomsHere.tr,
                    style: context.typo.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: Design.spacing.xs),
                  Text(
                    AppLocales.ai.noAtomsHereSub.tr,
                    textAlign: TextAlign.center,
                    style: context.typo.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: atoms
                .map(
                  (atom) => Padding(
                    padding: EdgeInsets.only(bottom: Design.spacing.sm),
                    child: _ContextAtomCard(
                      atom: atom,
                      onTap: () => controller.attachContextAtom(atom),
                    ),
                  ),
                )
                .toList(),
          );
        }),
      ],
    );
  }

  Widget _buildAskConversation(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Obx(() {
          final msgs = controller.messages;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...msgs.map(
                (message) => Padding(
                  padding: EdgeInsets.only(bottom: Design.spacing.md),
                  child: _ChatBubble(
                    message: message,
                    onCopy: () => _copyMessage(message.content),
                    onRetry: () => controller.retryLastTurn(),
                  ),
                ),
              ),
              if (controller.isProcessing.value)
                Padding(
                  padding: EdgeInsets.only(bottom: Design.spacing.md),
                  child: const _ThinkingBubble(),
                ),
            ],
          );
        }),
        Obx(() {
          final hasReply = controller.messages.any(
            (m) => !m.isUser && m.id != 'welcome' && m.content.trim().isNotEmpty,
          );
          if (controller.isProcessing.value || !hasReply) {
            return const SizedBox.shrink();
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: Design.spacing.sm),
              _buildAskActionChips(context),
            ],
          );
        }),
        Obx(() {
          if (controller.askActionData.value == null &&
              !controller.isRunningAskAction.value) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: EdgeInsets.only(top: Design.spacing.lg),
            child: _buildActionResultCard(context),
          );
        }),
        SizedBox(height: Design.spacing.lg),
      ],
    );
  }

  Widget _buildAskActionChips(BuildContext context) {
    final colors = context.colors;

    return Obx(() {
      final busy = controller.isRunningAskAction.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocales.ai.workWithAnswer.tr,
            style: context.typo.labelMedium.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: Design.spacing.sm),
          Wrap(
            spacing: Design.spacing.sm,
            runSpacing: Design.spacing.sm,
            children: _buildAskActionItems()
                .map(
                  (item) => _AskActionChip(
                    icon: item.icon,
                    label: item.label,
                    busy: busy,
                    onTap: busy
                        ? null
                        : () => controller.runAskAction(item.label),
                  ),
                )
                .toList(),
          ),
        ],
      );
    });
  }

  Widget _buildActionResultCard(BuildContext context) {
    final colors = context.colors;

    return Obx(
      () => AppNeumoSurface(
        padding: EdgeInsets.all(Design.spacing.lg),
        radius: Design.spacing.radiusXLarge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Design.icons.sparkles,
                  size: Design.spacing.iconSmall,
                  color: colors.primary,
                ),
                SizedBox(width: Design.spacing.xs),
                Expanded(
                  child: Text(
                    controller.askActionTitle.value,
                    style: context.typo.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!controller.isRunningAskAction.value) ...[
                  AppNeumoPressable(
                    onTap: () =>
                        _copyMessage(controller.askActionLines.join('\n')),
                    circle: true,
                    soft: true,
                    width: 44,
                    height: 44,
                    padding: EdgeInsets.zero,
                    child: Icon(
                      Design.icons.clipboard,
                      size: Design.spacing.iconSmall,
                      color: colors.textSecondary,
                    ),
                  ),
                  SizedBox(width: Design.spacing.xs),
                  AppNeumoPressable(
                    onTap: () {
                      controller.askActionData.value = null;
                      controller.askActionLines.clear();
                    },
                    circle: true,
                    soft: true,
                    width: 44,
                    height: 44,
                    padding: EdgeInsets.zero,
                    child: Icon(
                      Design.icons.close,
                      size: Design.spacing.iconSmall,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
            SizedBox(height: Design.spacing.md),
            if (controller.isRunningAskAction.value)
              Padding(
                padding: EdgeInsets.symmetric(vertical: Design.spacing.xl),
                child: Center(
                  child: AppLoading(
                    size: LoadingSize.small,
                    color: colors.primary,
                  ),
                ),
              )
            else
              _buildActionResultContent(context),
          ],
        ),
      ),
    );
  }

  void _copyMessage(String content) {
    final text = content.trim();
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    AppSnackbar.success(AppLocales.atom.copiedToClipboard.tr);
  }

  /// Composer attach flow: a soft-UI sheet over the chat. The old "+" swapped
  /// the whole conversation out for a cramped row on the landing screen -
  /// the sheet keeps the chat behind, offers Photo / Files / context-atom as
  /// full rows, and hosts the atom picker as a second panel.
  void _showAttachSheet() {
    Get.bottomSheet<void>(
      _AskAttachSheet(controller: controller),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
    );
  }

  Widget _buildActionResultContent(BuildContext context) {
    final data = controller.askActionData.value;
    final lines = controller.askActionLines;

    if (data != null) {
      final decisions = data['decisions'];
      final tasks = data['tasks'];
      final report = data['report'];

      if (decisions is List && decisions.isNotEmpty) {
        return _buildDecisionList(context, decisions);
      }
      if (tasks is List && tasks.isNotEmpty) {
        return _buildTaskList(context, tasks);
      }
      if (report is Map && report.isNotEmpty) {
        return _buildReportSections(context, report);
      }
    }

    if (lines.isEmpty) {
      return Text(
        AppLocales.ai.runActionHint.tr,
        style: context.typo.bodyMedium.copyWith(height: 1.45),
      );
    }

    return _ChatMarkdown(data: lines.take(3).join('\n\n'));
  }

  Widget _buildDecisionList(BuildContext context, List<dynamic> decisions) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: decisions.whereType<Map>().map((d) {
        final title = d['title']?.toString() ?? '';
        final detail = d['detail']?.toString() ?? '';
        return Padding(
          padding: EdgeInsets.only(bottom: Design.spacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Design.icons.bolt, size: 16, color: context.colors.primary),
              SizedBox(width: Design.spacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: context.typo.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (detail.isNotEmpty)
                      Text(
                        detail,
                        style: context.typo.bodySmall.copyWith(
                          color: context.colors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTaskList(BuildContext context, List<dynamic> tasks) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: tasks.whereType<Map>().map((t) {
        final title = t['title']?.toString() ?? '';
        return Padding(
          padding: EdgeInsets.only(bottom: Design.spacing.sm),
          child: Row(
            children: [
              Icon(Design.icons.check, size: 16, color: context.colors.primary),
              SizedBox(width: Design.spacing.sm),
              Expanded(child: Text(title, style: context.typo.bodyMedium)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildReportSections(BuildContext context, Map report) {
    final summary = report['summary']?.toString() ?? '';
    final keyPoints = report['key_points'];
    final actionItems = report['action_items'];
    final risks = report['risks'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (summary.isNotEmpty)
          Text(summary, style: context.typo.bodyMedium.copyWith(height: 1.45)),
        if (keyPoints is List && keyPoints.isNotEmpty) ...[
          SizedBox(height: Design.spacing.md),
          _reportSection(context, AppLocales.ai.keyPoints.tr, keyPoints),
        ],
        if (actionItems is List && actionItems.isNotEmpty) ...[
          SizedBox(height: Design.spacing.md),
          _reportSection(context, AppLocales.ai.actionItems.tr, actionItems),
        ],
        if (risks is List && risks.isNotEmpty) ...[
          SizedBox(height: Design.spacing.md),
          _reportSection(context, AppLocales.ai.risks.tr, risks),
        ],
      ],
    );
  }

  Widget _reportSection(
    BuildContext context,
    String title,
    List<dynamic> items,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: context.typo.labelMedium.copyWith(fontWeight: FontWeight.w700),
        ),
        SizedBox(height: Design.spacing.xs),
        ...items.map(
          (i) => Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Text(
              '• ${i.toString()}',
              style: context.typo.bodySmall.copyWith(height: 1.4),
            ),
          ),
        ),
      ],
    );
  }

  /// The ask title: molecule conversations announce their molecule
  /// ("Ask General"); everything else stays the generic "Ask AtomicOS".
  Widget _askTitleText(
    BuildContext context, {
    required TextStyle style,
    TextAlign? textAlign,
  }) {
    return Obx(() {
      final molecule = controller.currentMoleculeName.value;
      return Text(
        (molecule == null || molecule.isEmpty)
            ? AppLocales.ai.askTitle.tr
            : AppLocales.ai.askNamed.trParams({'name': molecule}),
        textAlign: textAlign,
        style: style,
      );
    });
  }

  Widget _buildEmptyWorkspaceUnlock(BuildContext context) {
    final moleculeName = controller.currentMoleculeName.value?.trim() ?? '';
    final hasNeuron = moleculeName.isNotEmpty;

    return Center(
      child: AppScrollView(
        padding: EdgeInsets.all(Design.spacing.screenPadding),
        child: AppEmptyState(
          icon: Design.icons.sparkles,
          badgeIcon: Design.icons.bolt,
          badgeText: AppLocales.ai.unlockBadge.tr,
          title: hasNeuron
              ? AppLocales.ai.unlockNeuronTitle.trParams({'name': moleculeName})
              : AppLocales.ai.unlockTitle.tr,
          subtitle: hasNeuron
              ? AppLocales.ai.unlockNeuronSub.trParams({'name': moleculeName})
              : AppLocales.ai.unlockSub.tr,
          primaryLabel: AppLocales.home.recordMeeting.tr,
          primaryIcon: Design.icons.mic,
          onPrimaryTap: AppRoutes.toLiveActivity,
          secondaryLabel: AppLocales.home.writeNoteCta.tr,
          onSecondaryTap: () => AppRoutes.toAtomCreate(mode: 'note'),
        ),
      ),
    );
  }

  Widget _buildAskTopBar(BuildContext context) {
    return Row(
      children: [
        _CircleIconButton(icon: Design.icons.backArrow, onTap: Get.back),
        Expanded(
          child: _askTitleText(
            context,
            textAlign: TextAlign.center,
            style: context.typo.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (controller.isWorkspaceEmptyLocked.value)
          const SizedBox(width: 44)
        else
          _CircleIconButton(
            icon: Design.icons.clock,
            onTap: () => _showRoomsBottomSheet(context),
          ),
      ],
    );
  }

  Widget _buildAskComposer(BuildContext context) {
    final colors = context.colors;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Obx(() {
          final selectedSlash = controller.selectedSlashCommands.toSet();
          final hasContent =
              controller.askDraft.value.trim().isNotEmpty ||
              selectedSlash.isNotEmpty ||
              (controller.attachmentName.value?.isNotEmpty ?? false);
          final presets = controller.filteredSlashPresets;
          final showPalette =
              controller.showSlashPalette && presets.isNotEmpty;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showPalette) ...[
                _SlashPresetPalette(
                  presets: presets,
                  selectedCommands: selectedSlash,
                  onSelect: controller.selectSlashPreset,
                  onClose: controller.closeSlashPalette,
                ),
                const SizedBox(height: 8),
              ],
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  color: colors.neumo,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: hasContent
                        ? colors.primary.withValues(alpha: 0.32)
                        : colors.border.withValues(alpha: 0.35),
                    width: 1,
                  ),
                  boxShadow: colors.neumoShadow,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Obx(() {
                      final atom = controller.contextAtom.value;
                      final molecule = controller.contextMolecule.value;
                      final attachment = controller.attachmentName.value;
                      final slashCmds = controller.selectedSlashCommands;
                      final hasContext =
                          molecule != null ||
                          atom != null ||
                          (attachment != null && attachment.isNotEmpty) ||
                          slashCmds.isNotEmpty;

                      if (!hasContext) return const SizedBox.shrink();

                      return AppScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                        child: Row(
                          children: [
                            for (var i = 0; i < slashCmds.length; i++) ...[
                              if (i > 0) const SizedBox(width: 6),
                              _ComposerChip(
                                icon: Design.icons.sparkles,
                                label: slashCmds[i],
                                accent: true,
                                onRemove: () =>
                                    controller.removeSlashCommand(slashCmds[i]),
                              ),
                            ],
                            if (slashCmds.isNotEmpty &&
                                (molecule != null ||
                                    atom != null ||
                                    (attachment != null &&
                                        attachment.isNotEmpty)))
                              const SizedBox(width: 6),
                            if (molecule != null) ...[
                              _ComposerChip(
                                icon: Design.icons.molecule,
                                label: molecule.name,
                                onRemove: controller.clearContextMolecule,
                              ),
                              if (atom != null ||
                                  (attachment != null && attachment.isNotEmpty))
                                const SizedBox(width: 6),
                            ],
                            if (atom != null) ...[
                              _ComposerChip(
                                icon: Design.icons.atomAdd,
                                label: atom.title,
                                onRemove: controller.clearContextAtom,
                              ),
                              if (attachment != null && attachment.isNotEmpty)
                                const SizedBox(width: 6),
                            ],
                            if (attachment != null && attachment.isNotEmpty)
                              _ComposerChip(
                                icon: Design.icons.attachment,
                                label: attachment,
                                onRemove: controller.clearAskAttachment,
                              ),
                          ],
                        ),
                      );
                    }),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          AppNeumoPressable(
                            onTap: _showAttachSheet,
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
                          const SizedBox(width: 10),
                          Expanded(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 42),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Obx(() {
                                  final draftEmpty =
                                      controller.askDraft.value.isEmpty;
                                  return Stack(
                                    alignment: Alignment.centerLeft,
                                    children: [
                                      if (draftEmpty)
                                        IgnorePointer(
                                          child: Text(
                                            AppLocales.ai.composerHint.tr,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.typo.bodyMedium
                                                .copyWith(
                                                  color: colors.textMuted,
                                                  height: 1.4,
                                                ),
                                          ),
                                        ),
                                      TextField(
                                        controller: controller.textController,
                                        focusNode: controller.composerFocusNode,
                                        onChanged: controller.updateAskDraft,
                                        onTapOutside: (_) =>
                                            FocusScope.of(context).unfocus(),
                                        textCapitalization:
                                            TextCapitalization.sentences,
                                        cursorColor: colors.primary,
                                        minLines: 1,
                                        maxLines: 5,
                                        style: context.typo.bodyMedium.copyWith(
                                          color: colors.textPrimary,
                                          height: 1.4,
                                        ),
                                        decoration: const InputDecoration(
                                          isDense: true,
                                          isCollapsed: true,
                                          filled: true,
                                          fillColor: Colors.transparent,
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                        ),
                                      ),
                                    ],
                                  );
                                }),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Obx(() {
                            final busy = controller.isProcessing.value;
                            final ready =
                                controller.askDraft.value.trim().isNotEmpty ||
                                controller.selectedSlashCommands.isNotEmpty ||
                                (controller.attachmentName.value?.isNotEmpty ??
                                    false);

                            if (busy) {
                              return AppNeumoPressable(
                                onTap: controller.stopProcessing,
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
                            }

                            if (!ready) {
                              return AppNeumoSurface(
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
                            }

                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                controller.handleSend();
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
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  List<_AskActionItem> _buildAskActionItems() {
    return [
      _AskActionItem(
        icon: Design.icons.bolt,
        label: AppLocales.ai.resultSummary.tr,
        subtitle: AppLocales.ai.actionSummarySub.tr,
      ),
      _AskActionItem(
        icon: Design.icons.route,
        label: AppLocales.ai.resultDecisions.tr,
        subtitle: AppLocales.ai.actionDecisionsSub.tr,
      ),
      _AskActionItem(
        icon: Design.icons.task,
        label: AppLocales.ai.actionTasks.tr,
        subtitle: AppLocales.ai.actionTasksSub.tr,
      ),
      _AskActionItem(
        icon: Design.icons.report,
        label: AppLocales.ai.actionReport.tr,
        subtitle: AppLocales.ai.actionReportSub.tr,
      ),
    ];
  }

  Widget _buildDetailsTopBar(BuildContext context) {
    return Row(
      children: [
        _CircleIconButton(icon: Design.icons.backArrow, onTap: Get.back),
        Expanded(
          child: Text(
            AppLocales.ai.detailsTab.tr,
            textAlign: TextAlign.center,
            style: context.typo.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        _CircleIconButton(
          icon: Design.icons.more,
          onTap: () => _showRoomsBottomSheet(context),
        ),
      ],
    );
  }

  Widget _buildAudioCard(BuildContext context) {
    final colors = context.colors;
    final hasMessages = controller.messages.isNotEmpty;

    return AppNeumoSurface(
      radius: Design.spacing.radiusLarge,
      padding: EdgeInsets.all(Design.spacing.lg),
      child: Column(
        children: [
          // The track is a groove cut into the card; the bar rides inside it,
          // so the indicator itself stays transparent.
          AppNeumoSurface(
            depth: ENeumoDepth.inset,
            radius: 3,
            soft: true,
            padding: EdgeInsets.zero,
            child: LinearProgressIndicator(
              value: hasMessages ? 0.32 : 0.0,
              minHeight: 6,
              borderRadius: BorderRadius.circular(999),
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
            ),
          ),
          SizedBox(height: Design.spacing.md),
          Row(
            children: [
              _MiniControl(icon: Design.icons.play, active: true),
              SizedBox(width: Design.spacing.sm),
              _MiniControl(icon: Design.icons.speaker),
              SizedBox(width: Design.spacing.sm),
              _MiniControl(icon: Design.icons.note),
              const Spacer(),
              Text(
                '00:25:45:00',
                style: context.typo.caption.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabs(BuildContext context, List<int> visibleTabs) {
    final colors = context.colors;

    // Raised neumorphic tab rail so tabs feel tactile and elevated.
    return AppNeumoSurface(
      radius: 999,
      padding: const EdgeInsets.all(4),
      child: TabBar(
        isScrollable: false,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: colors.card.withValues(alpha: 0),
        padding: EdgeInsets.zero,
        labelPadding: EdgeInsets.zero,
        indicator: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(999),
        ),
        labelColor: colors.primary,
        unselectedLabelColor: colors.textSecondary,
        labelStyle: context.typo.labelMedium.copyWith(
          fontWeight: FontWeight.w700,
        ),
        tabs: visibleTabs.map((index) => Tab(text: _tabs[index])).toList(),
      ),
    );
  }

  Widget _buildTabContent(BuildContext context, List<int> visibleTabs) {
    return TabBarView(
      children: visibleTabs.map((index) {
        switch (index) {
          case 0:
            return _buildSummaryTab(context);
          case 1:
            return _buildTranscriptTab(context);
          case 2:
            return _buildNoteTab(context);
          default:
            return _buildAssetsTab(context);
        }
      }).toList(),
    );
  }

  Widget _buildSummaryTab(BuildContext context) {
    final summary = _summaryBlocks();

    if (summary.isEmpty) {
      return ShadowSafeScrollClip(
        child: ListView(
          clipBehavior: Clip.none,
          children: [
            _EmptyStateCard(
              icon: Design.icons.sparkles,
              title: AppLocales.atom.noSummary.tr,
              subtitle: AppLocales.ai.noTranscriptSub.tr,
            ),
          ],
        ),
      );
    }

    return ShadowSafeScrollClip(
      child: ListView(
        clipBehavior: Clip.none,
        children: [
          ...summary.asMap().entries.map((entry) {
            final block = entry.value;
            return Padding(
              padding: EdgeInsets.only(
                bottom: entry.key == summary.length - 1 ? 0 : Design.spacing.md,
              ),
              child: AppToneCard(
                title: block.title,
                leadingIcon: entry.key == 0
                    ? Design.icons.sparkles
                    : Design.icons.task,
                tone: entry.key == 0
                    ? EAppToneCardTone.primary
                    : EAppToneCardTone.info,
                footer: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: block.lines
                      .map(
                        (line) => Padding(
                          padding: EdgeInsets.only(bottom: Design.spacing.sm),
                          child: Text(line, style: context.typo.bodyMedium),
                        ),
                      )
                      .toList(),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTranscriptTab(BuildContext context) {
    return Obx(() {
      // A pinned atom's own transcript wins over the chat log.
      final atomSegments = controller.contextAtom.value?.transcriptSegments;
      if (atomSegments != null && atomSegments.isNotEmpty) {
        final lines = <String>[];
        for (final raw in atomSegments) {
          final map = raw is Map
              ? Map<String, dynamic>.from(raw)
              : <String, dynamic>{};
          final text = (map['text'] ?? map['content'] ?? '').toString().trim();
          if (text.isNotEmpty) lines.add(text);
        }
        if (lines.isNotEmpty) {
          return ShadowSafeScrollClip(
            child: ListView.separated(
              clipBehavior: Clip.none,
              itemCount: lines.length,
              separatorBuilder: (_, index) => SizedBox(height: Design.spacing.md),
              itemBuilder: (context, index) => _TranscriptCard(
                isUser: false,
                label: 'AtomicOS',
                content: lines[index],
                status: 'Saved',
              ),
            ),
          );
        }
      }

      final visibleMessages = controller.messages
          .where((message) => message.id != 'welcome')
          .toList();

      if (visibleMessages.isEmpty) {
        return _EmptyStateCard(
          icon: Design.icons.note,
          title: AppLocales.ai.noTranscript.tr,
          subtitle: AppLocales.ai.noTranscriptSub.tr,
        );
      }

      return ShadowSafeScrollClip(
        child: ListView.separated(
          clipBehavior: Clip.none,
          controller: controller.scrollController,
          itemCount: visibleMessages.length,
          separatorBuilder: (_, index) => SizedBox(height: Design.spacing.md),
          itemBuilder: (context, index) {
            final message = visibleMessages[index];
            return _TranscriptCard(
              isUser: message.isUser,
              label: message.isUser ? 'You' : 'AtomicOS',
              content: message.content,
              status: message.isProcessing && !message.isUser
                  ? 'Processing'
                  : message.isFailed
                  ? AppLocales.ai.needsRetry.tr
                  : 'Saved',
            );
          },
        ),
      );
    });
  }

  Widget _buildNoteTab(BuildContext context) {
    return ShadowSafeScrollClip(
      child: ListView(
        clipBehavior: Clip.none,
        children: [
          AppToneCard(
            title: AppLocales.ai.today.tr,
            leadingIcon: Design.icons.note,
            tone: EAppToneCardTone.primary,
            footer: Text(_canvasNoteText(), style: context.typo.bodyMedium),
          ),
          SizedBox(height: Design.spacing.md),
          // Real context only - this card used to show demo values ('Slack
          // huddle' / '4 speakers'); it hides entirely without a pinned atom.
          Obx(() {
            final atom = controller.contextAtom.value;
            if (atom == null) return const SizedBox.shrink();

            return AppCard(
              padding: EdgeInsets.all(Design.spacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocales.ai.contextCards.tr,
                    style: context.typo.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: Design.spacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _ContextPreviewCard(
                          title: AppLocales.ai.source.tr,
                          subtitle: atom.source,
                        ),
                      ),
                      if (atom.participantsCount != null) ...[
                        SizedBox(width: 12),
                        Expanded(
                          child: _ContextPreviewCard(
                            title: AppLocales.ai.participants.tr,
                            subtitle: '${atom.participantsCount}',
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            );
          }),
          SizedBox(height: Design.spacing.md),
          AppToneCard(
            title: AppLocales.ai.askAboutThisAtom.tr,
            subtitle: AppLocales.ai.askAboutThisAtomSub.tr,
            leadingIcon: Design.icons.sparkles,
            tone: EAppToneCardTone.primary,
          ),
        ],
      ),
    );
  }

  /// Real note content for the canvas Note tab: the context atom's note when
  /// present, otherwise the ask draft (no demo filler).
  String _canvasNoteText() {
    final atomNote = controller.contextAtom.value?.note?.trim() ?? '';
    if (atomNote.isNotEmpty) return atomNote;
    final draft = controller.textController.text.trim();
    if (draft.isNotEmpty) return draft;
    return AppLocales.atom.nothingHere.tr;
  }

  Widget _buildAssetsTab(BuildContext context) {
    return Obx(() {
      final assets = controller.messages
          .expand((message) => message.assets)
          .toList(growable: false);

      if (assets.isEmpty) {
        return ShadowSafeScrollClip(
          child: ListView(
            clipBehavior: Clip.none,
            children: [
              _EmptyStateCard(
                icon: Design.icons.emptyBox,
                title: AppLocales.ai.noAssets.tr,
                subtitle: AppLocales.ai.noAssetsSub.tr,
              ),
              SizedBox(height: Design.spacing.md),
              AppToneCard(
                title: AppLocales.ai.addMoreFiles.tr,
                subtitle: AppLocales.ai.addMoreFilesSub1.tr,
                leadingIcon: Design.icons.upload,
                tone: EAppToneCardTone.primary,
              ),
            ],
          ),
        );
      }

      return ShadowSafeScrollClip(
        child: ListView.separated(
          clipBehavior: Clip.none,
          itemCount: assets.length + 1,
          separatorBuilder: (_, index) => SizedBox(height: Design.spacing.md),
          itemBuilder: (context, index) {
            if (index == assets.length) {
              return AppToneCard(
                title: AppLocales.ai.addMoreFiles.tr,
                subtitle: AppLocales.ai.addMoreFilesSub2.tr,
                leadingIcon: Design.icons.upload,
                tone: EAppToneCardTone.primary,
              );
            }

            final asset = assets[index];
            return _SectionCard(
              title: asset.displayTitle,
              child: Row(
                children: [
                  Icon(Design.icons.folder, color: context.colors.primary),
                  SizedBox(width: Design.spacing.sm),
                  Expanded(
                    child: Text(
                      '${asset.type.toUpperCase()} • ${asset.format?.toUpperCase() ?? ''}',
                      style: context.typo.bodySmall.copyWith(
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    });
  }

  Widget _buildRecordingCanvas(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: AppNeumoSurface(
            radius: Design.spacing.radiusLarge,
            padding: EdgeInsets.all(Design.spacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildRecordingStagePicker(context),
                SizedBox(height: Design.spacing.md),
                Text(
                  'SLACK',
                  style: context.typo.labelMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                SizedBox(height: Design.spacing.sm),
                Text(
                  AppLocales.ai.meetingNoteHint.tr,
                  style: context.typo.bodyLarge.copyWith(
                    color: colors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: Design.spacing.md),
                Row(
                  children: [
                    Icon(
                      Design.icons.attachment,
                      size: Design.spacing.iconSmall,
                      color: colors.textSecondary,
                    ),
                    SizedBox(width: Design.spacing.sm),
                    Text(
                      AppLocales.ai.attachments.tr,
                      style: context.typo.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: Design.spacing.xl),
                Expanded(
                  child: controller.isRecordingProcessing
                      ? _buildRecordingStatusPanel(
                          context,
                          title: AppLocales.ai.generatingOutputs.tr,
                          subtitle: AppLocales.ai.processingPanelSub.tr,
                          icon: Design.icons.sparkles,
                        )
                      : controller.isRecordingComplete
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildRecordingStatusPanel(
                              context,
                              title: AppLocales.ai.outputsReady.tr,
                              subtitle: AppLocales.ai.outputsReadySub.tr,
                              icon: Design.icons.success,
                            ),
                            SizedBox(height: Design.spacing.md),
                            _ContextPreviewCard(
                              title: AppLocales.ai.resultSummary.tr,
                              subtitle: '4 blocks generated',
                            ),
                            SizedBox(height: Design.spacing.sm),
                            _ContextPreviewCard(
                              title: AppLocales.ai.resultTasks.tr,
                              subtitle: '5 action items extracted',
                            ),
                          ],
                        )
                      : AppScrollView(
                          child: Text(
                            controller.textController.text.isEmpty
                                ? 'Today I went over the project timeline and flagged a few open questions to keep us on track. Today I went over the project timeline and flagged a few open questions to keep us on track.'
                                : controller.textController.text,
                            style: context.typo.bodyMedium,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: Design.spacing.md),
      ],
    );
  }

  Widget _buildDetailsComposer(BuildContext context) {
    return Obx(() {
      final colors = context.colors;

      return Container(
        padding: EdgeInsets.fromLTRB(
          Design.spacing.screenPadding,
          Design.spacing.md,
          Design.spacing.screenPadding,
          Design.spacing.screenPadding,
        ),
        decoration: BoxDecoration(
          color: colors.neumo,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: SafeArea(
          top: false,
          child: _showRecordingPreviewState
              ? _buildRecordingDock(context)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      onTapOutside: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      controller: controller.textController,
                      onChanged: controller.updateAskDraft,
                      minLines: 3,
                      maxLines: 5,
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        hintText: AppLocales.ai.meetingNoteHint.tr,
                        prefixIcon: Icon(
                          Design.icons.note,
                          color: colors.textMuted,
                        ),
                        suffixIcon: AppButton(
                          type: EButtonType.icon,
                          onPressed: controller.toggleListening,
                          icon: Design.icons.micOutline,
                          color: colors.primary,
                        ),
                      ),
                    ),
                    SizedBox(height: Design.spacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: Design.spacing.md,
                              vertical: Design.spacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: colors.card,
                              borderRadius: BorderRadius.circular(
                                Design.spacing.radiusLarge,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Design.icons.attachment,
                                  size: Design.spacing.iconSmall,
                                  color: colors.textSecondary,
                                ),
                                SizedBox(width: Design.spacing.sm),
                                Flexible(
                                  child: Text(
                                    AppLocales.ai.attachments.tr,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.typo.bodySmall.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(width: Design.spacing.sm),
                        Flexible(
                          child: AppAskButton(
                            label: AppLocales.ai.askAboutThisAtom.tr,
                            isExpanded: false,
                            compact: true,
                            onTap: controller.handleSend,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      );
    });
  }

  Widget _buildRecordingDock(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: EdgeInsets.all(Design.spacing.md),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(Design.spacing.radiusXLarge),
      ),
      child: Row(
        children: [
          Row(
            children: [
              Container(
                height: 8,
                width: 8,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: Design.spacing.xs),
              Text(
                '20:18',
                style: context.typo.caption.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          SizedBox(width: Design.spacing.md),
          Expanded(
            child: controller.isRecordingProcessing
                ? Text(
                    AppLocales.ai.processingPreview.tr,
                    style: context.typo.bodyMedium.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                : controller.isRecordingComplete
                ? Text(
                    AppLocales.ai.readyOpenDetails.tr,
                    style: context.typo.bodyMedium.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                : VoiceLevelBars(level: controller.voiceLevel.value),
          ),
          SizedBox(width: Design.spacing.md),
          _RoundActionButton(
            icon: controller.isRecordingComplete
                ? Design.icons.rightArrow
                : controller.isRecordingPaused
                ? Design.icons.play
                : Design.icons.pause,
            background: colors.surface,
            foreground: colors.textPrimary,
            onTap: controller.cycleRecordingStage,
            label: controller.isRecordingComplete ? 'Open' : null,
          ),
          SizedBox(width: Design.spacing.sm),
          _RoundActionButton(
            icon: controller.isRecordingProcessing
                ? Design.icons.sparkles
                : Design.icons.stop,
            background: colors.primary,
            foreground: colors.background,
            onTap: controller.isRecordingComplete
                ? () => controller.setRecordingStage('recording')
                : controller.cycleRecordingStage,
            label: controller.isRecordingComplete ? 'Reset' : 'Next',
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingStagePicker(BuildContext context) {
    final colors = context.colors;
    const stages = <String, String>{
      'recording': 'Recording',
      'paused': 'Paused',
      'processing': 'Processing',
      'complete': 'Complete',
    };

    return Wrap(
      spacing: Design.spacing.sm,
      runSpacing: Design.spacing.sm,
      children: stages.entries
          .map(
            (entry) => GestureDetector(
              onTap: () => controller.setRecordingStage(entry.key),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: Design.spacing.md,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: controller.recordingStage.value == entry.key
                      ? colors.primary.withValues(alpha: 0.14)
                      : colors.card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: controller.recordingStage.value == entry.key
                        ? colors.primary
                        : colors.border,
                  ),
                ),
                child: Text(
                  entry.value,
                  style: context.typo.bodySmall.copyWith(
                    color: controller.recordingStage.value == entry.key
                        ? colors.primary
                        : colors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildRecordingStatusPanel(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return AppToneCard(
      title: title,
      subtitle: subtitle,
      leadingIcon: icon,
      tone: EAppToneCardTone.primary,
      padding: EdgeInsets.all(Design.spacing.lg),
    );
  }

  List<_SummaryBlock> _summaryBlocks() {
    // A pinned atom shows its real summary blocks first.
    final atom = controller.contextAtom.value;
    if (atom != null && atom.summaryBlocks.isNotEmpty) {
      final blocks = <_SummaryBlock>[];
      for (final raw in atom.summaryBlocks) {
        final map = raw is Map
            ? Map<String, dynamic>.from(raw)
            : <String, dynamic>{};
        final text = (map['text'] ?? map['content'] ?? '').toString().trim();
        if (text.isEmpty) continue;
        blocks.add(
          _SummaryBlock(title: AppLocales.ai.resultSummary.tr, lines: [text]),
        );
      }
      if (blocks.isNotEmpty) return blocks;
    }

    final assistantMessages = controller.messages
        .where(
          (message) => !message.isUser && message.content.trim().isNotEmpty,
        )
        .toList();

    if (assistantMessages.isEmpty) {
      return const [];
    }

    return [
      _SummaryBlock(
        title: AppLocales.ai.resultSummary.tr,
        lines: assistantMessages
            .take(3)
            .map((message) => message.content.trim())
            .toList(),
      ),
      _SummaryBlock(
        title: AppLocales.ai.actionItems.tr,
        lines: assistantMessages
            .skip(1)
            .take(3)
            .map((message) => message.content.trim())
            .toList(),
      ),
    ];
  }

  void _showRoomsBottomSheet(BuildContext context) {
    Get.bottomSheet(
      AppBottomSheet(
        maxHeightFraction: 0.72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(AppLocales.ai.rooms.tr, style: context.typo.headline3),
                Obx(() {
                  final spaceName =
                      controller.currentMoleculeName.value?.trim() ?? '';
                  final label = spaceName.isNotEmpty
                      ? AppLocales.ai.newChatInSpace.trParams({
                          'name': spaceName,
                        })
                      : AppLocales.ai.newChat.tr;
                  return AppButton(
                    type: EButtonType.text,
                    text: '+ $label',
                    onPressed: () {
                      Get.back();
                      controller.createNewRoom();
                    },
                  );
                }),
              ],
            ),
            SizedBox(height: Design.spacing.md),
            Flexible(
              child: Obx(
                () => ShadowSafeScrollClip(
                  child: ListView.builder(
                    clipBehavior: Clip.none,
                    shrinkWrap: true,
                    physics: const ClampingScrollPhysics(),
                    itemCount: controller.rooms.length,
                    itemBuilder: (context, index) {
                      final room = controller.rooms[index];
                      final isSelected =
                          controller.currentRoomId.value == room.id;
                      final spaceLabel = _spaceLabelForRoom(room);
                      final msgCountLabel = AppLocales.ai.messagesCount.trParams({
                        'count': '${room.messageCount}',
                      });

                      return AppListTile(
                        leading: Icon(
                          (room.categoryId ?? '').isEmpty
                              ? Design.icons.chat
                              : Design.icons.molecule,
                          color: isSelected
                              ? context.colors.primary
                              : context.colors.textSecondary,
                        ),
                        title: Text(
                          room.title,
                          style: context.typo.bodyLarge.copyWith(
                            color: isSelected
                                ? context.colors.primary
                                : context.colors.textPrimary,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          spaceLabel.isNotEmpty
                              ? '$spaceLabel · $msgCountLabel'
                              : msgCountLabel,
                          style: context.typo.caption,
                        ),
                        trailing: AppButton(
                          type: EButtonType.icon,
                          icon: Design.icons.delete,
                          color: context.colors.error,
                          onPressed: () async {
                            final ok = await AppDialog.confirm(
                              context: context,
                              title: AppLocales.setting.deleteRoomTitle.tr,
                              message:
                                  AppLocales.setting.deleteRoomConfirmMsg.tr,
                              confirmLabel: AppLocales.setting.confirmDelete.tr,
                              destructive: true,
                            );
                            if (ok) {
                              controller.deleteRoom(room.id);
                            }
                          },
                        ),
                        onTap: () {
                          Get.back();
                          controller.selectRoom(room);
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
    );
  }

  String _spaceLabelForRoom(AiRoomModel room) {
    final explicit = room.categoryName?.trim() ?? '';
    if (explicit.isNotEmpty) return explicit;
    final categoryId = room.categoryId?.trim() ?? '';
    if (categoryId.isEmpty || !Get.isRegistered<CategoryService>()) return '';
    return Get.find<CategoryService>().byId(categoryId)?.name.trim() ?? '';
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onTap: onTap,
      child: AppNeumoSurface(
        circle: true,
        soft: true,
        width: 44,
        height: 44,
        padding: EdgeInsets.zero,
        child: Icon(
          icon,
          size: Design.spacing.iconMedium,
          color: colors.textPrimary,
        ),
      ),
    );
  }
}

class _MiniControl extends StatelessWidget {
  const _MiniControl({required this.icon, this.active = false});

  final IconData icon;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      height: 28,
      width: 28,
      decoration: BoxDecoration(
        color: active ? colors.primary : colors.card,
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: Design.spacing.iconSmall,
        color: active ? colors.background : colors.textSecondary,
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(Design.spacing.lg),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(Design.spacing.radiusLarge),
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: context.typo.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: Design.spacing.md),
          child,
        ],
      ),
    );
  }
}

class _TranscriptCard extends StatelessWidget {
  const _TranscriptCard({
    required this.isUser,
    required this.label,
    required this.content,
    required this.status,
  });

  final bool isUser;
  final String label;
  final String content;
  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: EdgeInsets.all(Design.spacing.lg),
      decoration: BoxDecoration(
        color: isUser ? colors.primary.withValues(alpha: 0.14) : colors.surface,
        borderRadius: BorderRadius.circular(Design.spacing.radiusLarge),
        border: Border.all(
          color: isUser
              ? colors.primary.withValues(alpha: 0.25)
              : colors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: context.typo.labelMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isUser ? colors.primary : colors.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                status,
                style: context.typo.caption.copyWith(color: colors.textMuted),
              ),
            ],
          ),
          SizedBox(height: Design.spacing.sm),
          _ChatMarkdown(data: content),
        ],
      ),
    );
  }
}

/// Renders a chat message body as markdown, sized for a bubble or card.
class _ChatMarkdown extends StatelessWidget {
  const _ChatMarkdown({required this.data});

  final String data;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final base = context.typo.bodyMedium.copyWith(
      color: colors.textPrimary,
      height: 1.45,
    );

    return MarkdownBody(
      data: data,
      shrinkWrap: true,
      styleSheet: MarkdownStyleSheet(
        p: base,
        pPadding: const EdgeInsets.only(bottom: 6),
        strong: base.copyWith(fontWeight: FontWeight.w700),
        em: base.copyWith(fontStyle: FontStyle.italic),
        h1: context.typo.headline3.copyWith(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        h1Padding: const EdgeInsets.only(top: 6, bottom: 4),
        h2: context.typo.headline4.copyWith(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        h2Padding: const EdgeInsets.only(top: 6, bottom: 4),
        h3: context.typo.labelLarge.copyWith(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        h3Padding: const EdgeInsets.only(top: 4, bottom: 2),
        listIndent: 14.0,
        listBulletPadding: const EdgeInsets.only(right: 6),
        listBullet: base,
        blockquote: base.copyWith(color: colors.textSecondary),
        blockquoteDecoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.08),
          border: Border(left: BorderSide(color: colors.primary, width: 3)),
        ),
        code: context.typo.bodySmall.copyWith(
          color: colors.primary,
          backgroundColor: colors.primary.withValues(alpha: 0.08),
        ),
        codeblockDecoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(Design.spacing.radiusMedium),
          border: Border.all(color: colors.border),
        ),
        codeblockPadding: EdgeInsets.all(Design.spacing.sm),
        tableBorder: TableBorder.all(color: colors.border),
        a: base.copyWith(
          color: colors.primary,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Center(
      child: AppNeumoSurface(
        radius: Design.spacing.radiusLarge,
        padding: EdgeInsets.all(Design.spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: colors.textMuted),
            SizedBox(height: Design.spacing.md),
            Text(title, style: context.typo.labelLarge),
            SizedBox(height: Design.spacing.xs),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: context.typo.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundActionButton extends StatelessWidget {
  const _RoundActionButton({
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.label,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 34,
        padding: EdgeInsets.symmetric(horizontal: label == null ? 10 : 12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: Design.spacing.iconSmall, color: foreground),
            if (label != null) ...[
              SizedBox(width: Design.spacing.xs),
              Text(
                label!,
                style: context.typo.labelMedium.copyWith(color: foreground),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AskCommandTile extends StatelessWidget {
  const _AskCommandTile({
    required this.icon,
    required this.accent,
    required this.label,
    required this.subtitle,
    required this.onTap,
    this.wide = false,
  });

  final IconData icon;
  final Color accent;
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (wide) {
      return AppNeumoPressable(
        onTap: onTap,
        width: double.infinity,
        radius: Design.spacing.radiusXLarge,
        padding: EdgeInsets.all(Design.spacing.md),
        child: Row(
          children: [
            AppNeumoSurface(
              circle: true,
              soft: true,
              width: 42,
              height: 42,
              padding: EdgeInsets.zero,
              child: Center(
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.14),
                  ),
                  child: Icon(icon, size: 18, color: accent),
                ),
              ),
            ),
            SizedBox(width: Design.spacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: context.typo.labelLarge.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.typo.bodySmall.copyWith(
                      color: colors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: Design.spacing.sm),
            AppNeumoSurface(
              circle: true,
              soft: true,
              width: 30,
              height: 30,
              padding: EdgeInsets.zero,
              child: Center(
                child: Icon(
                  Design.icons.rightArrow,
                  size: 14,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return AppNeumoPressable(
      onTap: onTap,
      radius: Design.spacing.radiusXLarge,
      padding: EdgeInsets.all(Design.spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                      color: accent.withValues(alpha: 0.14),
                    ),
                    child: Icon(icon, size: 17, color: accent),
                  ),
                ),
              ),
              const Spacer(),
              Icon(
                Design.icons.northEast,
                size: 15,
                color: colors.textMuted,
              ),
            ],
          ),
          SizedBox(height: Design.spacing.md),
          Text(
            label,
            style: context.typo.labelLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.typo.bodySmall.copyWith(
              color: colors.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _AskFilterChip extends StatelessWidget {
  const _AskFilterChip({
    required this.label,
    required this.selected,
    this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (selected) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.md,
            vertical: 7,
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
            boxShadow: [
              BoxShadow(
                color: colors.primary.withValues(alpha: 0.32),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            label,
            style: context.typo.labelMedium.copyWith(
              color: colors.onPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    return AppNeumoPressable(
      onTap: onTap,
      radius: 999,
      soft: true,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.md,
        vertical: 7,
      ),
      child: Text(
        label,
        style: context.typo.labelMedium.copyWith(
          color: colors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ContextPreviewCard extends StatelessWidget {
  const _ContextPreviewCard({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return AppToneCard(
      title: subtitle,
      subtitle: title,
      tone: EAppToneCardTone.neutral,
      padding: EdgeInsets.all(Design.spacing.md),
    );
  }
}

class _SummaryBlock {
  const _SummaryBlock({required this.title, required this.lines});

  final String title;
  final List<String> lines;
}

class _AskActionItem {
  const _AskActionItem({
    required this.icon,
    required this.label,
    required this.subtitle,
  });

  final IconData icon;
  final String label;
  final String subtitle;
}

/// Small soft-UI avatar marking assistant messages.
/// Compact circular icon action shown in a bubble header (copy).
class _BubbleAction extends StatelessWidget {
  const _BubbleAction({required this.icon, required this.color, this.onTap});

  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppNeumoPressable(
      onTap: onTap,
      circle: true,
      soft: true,
      width: 28,
      height: 28,
      padding: EdgeInsets.zero,
      child: Icon(icon, size: 14, color: color),
    );
  }
}

/// Tappable "Retry" pill under a failed assistant message.
class _RetryChip extends StatelessWidget {
  const _RetryChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: Design.spacing.sm,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: colors.error.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Design.icons.refresh, size: 13, color: colors.error),
            const SizedBox(width: 4),
            Text(
              AppLocales.ai.retry.tr,
              style: context.typo.caption.copyWith(
                color: colors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.onCopy,
    required this.onRetry,
  });

  final AiMessageModel message;
  final VoidCallback onCopy;
  final VoidCallback onRetry;

  static String _time(BuildContext context, String createdAt) {
    final parsed = DateTime.tryParse(createdAt);
    if (parsed == null) return '';
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(parsed.toLocal()),
      alwaysUse24HourFormat: MediaQuery.of(context).alwaysUse24HourFormat,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isUser = message.isUser;
    final pending = message.isProcessing;
    final failed = message.isFailed;
    final formattedTime = _time(context, message.createdAt);

    if (isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.84,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Color.lerp(colors.neumo, colors.primary, 0.10),
                border: Border.all(
                  color: colors.primary.withValues(alpha: 0.25),
                  width: 1,
                ),
                boxShadow: colors.neumoShadow,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(Design.spacing.radiusLarge),
                  topRight: Radius.circular(Design.spacing.radiusLarge),
                  bottomLeft: Radius.circular(Design.spacing.radiusLarge),
                  bottomRight: const Radius.circular(6),
                ),
              ),
              child: _ChatMarkdown(data: message.content),
            ),
            if (formattedTime.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                formattedTime,
                style: context.typo.caption.copyWith(color: colors.textMuted),
              ),
            ],
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: colors.neumo,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.border.withValues(alpha: 0.45),
          width: 1,
        ),
        boxShadow: colors.neumoShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Design.icons.sparkles, size: 15, color: colors.primary),
              const SizedBox(width: 6),
              Text(
                AppConfig.appName,
                style: context.typo.caption.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (formattedTime.isNotEmpty)
                Text(
                  formattedTime,
                  style: context.typo.caption.copyWith(color: colors.textMuted),
                ),
              if (failed) ...[
                const SizedBox(width: 8),
                _RetryChip(onTap: onRetry),
              ] else if (!pending) ...[
                const SizedBox(width: 8),
                _BubbleAction(
                  icon: Design.icons.clipboard,
                  color: colors.textMuted,
                  onTap: onCopy,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          if (pending && message.content.trim().isEmpty)
            const AppLoading(type: LoadingType.dots, size: LoadingSize.small)
          else
            _ChatMarkdown(data: message.content),
        ],
      ),
    );
  }
}

class _ThinkingBubble extends StatelessWidget {
  const _ThinkingBubble();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.neumo,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.border.withValues(alpha: 0.45),
          width: 1,
        ),
        boxShadow: colors.neumoShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Design.icons.sparkles, size: 15, color: colors.primary),
          const SizedBox(width: 8),
          const AppLoading(type: LoadingType.dots, size: LoadingSize.small),
          const SizedBox(width: 8),
          Text(
            AppLocales.ai.thinking.tr,
            style: context.typo.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AskActionChip extends StatelessWidget {
  const _AskActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.busy = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoPressable(
      onTap: onTap,
      soft: true,
      radius: 999,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.md,
        vertical: Design.spacing.sm,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (busy ? colors.textMuted : colors.primary).withValues(
                alpha: 0.12,
              ),
            ),
            child: Icon(
              icon,
              size: 13,
              color: busy ? colors.textMuted : colors.primary,
            ),
          ),
          const SizedBox(width: 7),
          // Chips sit in a Wrap - a long label must ellipsize instead of
          // overflowing the row by a few pixels.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.typo.labelMedium.copyWith(
                color: busy ? colors.textMuted : colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet for the composer attach flow: Photo / Files as full rows over
/// the chat.
class _AskAttachSheet extends StatelessWidget {
  const _AskAttachSheet({required this.controller});

  final AiController controller;

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppLocales.ai.attachSheetTitle.tr,
            style: context.typo.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: Design.spacing.md),
          _AttachOption(
            icon: Design.icons.gallery,
            title: AppLocales.ai.askSourcePhoto.tr,
            subtitle: AppLocales.ai.sourcePhotoSub.tr,
            onTap: () {
              // GetX quirk: Get.back() closes an OPEN SNACKBAR instead of the
              // route (get 4.7.3 back() returns early while a snackbar shows).
              // Clear any lingering snackbar so the sheet always dismisses.
              AppSnackbar.dismiss();
              Get.back();
              controller.selectAskAttachment('Photo');
            },
          ),
          SizedBox(height: Design.spacing.sm),
          _AttachOption(
            icon: Design.icons.folder,
            title: AppLocales.ai.askSourceFiles.tr,
            subtitle: AppLocales.ai.sourceFilesSub.tr,
            onTap: () {
              AppSnackbar.dismiss();
              Get.back();
              controller.selectAskAttachment('Files');
            },
          ),
          SizedBox(height: Design.spacing.sm),
          _AttachOption(
            icon: Design.icons.molecule,
            title: AppLocales.ai.askSourceMolecule.tr,
            subtitle: AppLocales.ai.focusNeuronSub.tr,
            onTap: () async {
              AppSnackbar.dismiss();
              Get.back();
              final picked = await showMoleculePickerForAsk(
                title: AppLocales.category.selectTitle.tr,
                subtitle: AppLocales.ai.focusNeuronSub.tr,
              );
              if (picked != null) {
                controller.attachContextMolecule(picked);
              }
            },
          ),
        ],
      ),
    );
  }
}

class _SlashPresetPalette extends StatefulWidget {
  const _SlashPresetPalette({
    required this.presets,
    required this.selectedCommands,
    required this.onSelect,
    required this.onClose,
  });

  final List<AiPresetModel> presets;
  final Set<String> selectedCommands;
  final ValueChanged<AiPresetModel> onSelect;
  final VoidCallback onClose;

  @override
  State<_SlashPresetPalette> createState() => _SlashPresetPaletteState();
}

class _SlashPresetPaletteState extends State<_SlashPresetPalette> {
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
                    AppLocales.ai.slashPresetsTitle.tr,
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
            constraints: const BoxConstraints(maxHeight: 280),
            child: ShadowSafeScrollClip(
              child: ListView.separated(
                clipBehavior: Clip.none,
                shrinkWrap: true,
                padding: EdgeInsets.symmetric(vertical: Design.spacing.sm),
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

/// Shared soft-UI chrome for the attach sheets (handle, rounded top, rising
/// with the keyboard).
class _SheetShell extends StatelessWidget {
  const _SheetShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      avoidKeyboard: true,
      padding: EdgeInsets.fromLTRB(
        Design.spacing.lg,
        Design.spacing.sm,
        Design.spacing.lg,
        Design.spacing.md,
      ),
      child: child,
    );
  }
}

/// Tappable row inside the attach sheet.
class _AttachOption extends StatelessWidget {
  const _AttachOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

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
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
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
                    title,
                    style: context.typo.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: context.typo.caption.copyWith(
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
      ),
    );
  }
}

/// Removable chip showing pinned context (a neuron, an atom, or a picked file).
class _ComposerChip extends StatelessWidget {
  const _ComposerChip({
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

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onRemove,
      child: Container(
        height: 28,
        constraints: const BoxConstraints(maxWidth: 210),
        padding: const EdgeInsets.fromLTRB(10, 4, 8, 4),
        decoration: BoxDecoration(
          color: accent
              ? colors.neumoTinted
              : colors.primary.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: colors.primary.withValues(alpha: accent ? 0.4 : 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: colors.primary),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.typo.caption.copyWith(
                  fontSize: 12,
                  color: accent ? colors.primary : colors.textPrimary,
                  fontWeight: accent ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Design.icons.close,
              size: 14,
              color: colors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Row for picking one atom as conversation context.
class _ContextAtomCard extends StatelessWidget {
  const _ContextAtomCard({
    required this.atom,
    required this.onTap,
  });

  final AtomModel atom;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppGlassCard(
      onTap: onTap,
      padding: EdgeInsets.all(Design.spacing.md),
      radius: Design.spacing.radiusLarge,
      child: Row(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Design.icons.atomAdd,
              size: Design.spacing.iconSmall,
              color: colors.primary,
            ),
          ),
          SizedBox(width: Design.spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  atom.title,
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
                    atom.source.toUpperCase(),
                    if ((atom.note ?? '').trim().isNotEmpty)
                      atom.note!.trim().replaceAll('\n', ' '),
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.typo.caption.copyWith(color: colors.textMuted),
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
}
