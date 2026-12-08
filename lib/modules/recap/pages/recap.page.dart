// lib/modules/recap/pages/recap.page.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../controllers/recap.controller.dart';
import '../data/models/atom_recap.model.dart';

class RecapPage extends StatefulWidget {
  const RecapPage({super.key});

  @override
  State<RecapPage> createState() => _RecapPageState();
}

class _RecapPageState extends State<RecapPage> {
  final PageController _pageController = PageController();
  final GlobalKey _cardBoundaryKey = GlobalKey();
  bool _capturing = false;

  RecapController get controller => Get.find<RecapController>();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _shareCardImage() async {
    if (_capturing) return;
    setState(() => _capturing = true);
    try {
      final boundary =
          _cardBoundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        AppSnackbar.error(AppLocales.recap.shareFailed.tr);
        return;
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) {
        AppSnackbar.error(AppLocales.recap.shareFailed.tr);
        return;
      }

      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/atomicos_recap_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File(path);
      await file.writeAsBytes(bytes.buffer.asUint8List());
      final periodLabel = controller.recap.value?.periodLabel ?? '';
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: periodLabel.isNotEmpty
              ? '$periodLabel - AtomicOS'
              : 'AtomicOS',
        ),
      );
    } catch (_) {
      AppSnackbar.error(AppLocales.recap.shareFailed.tr);
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  void _goToSlide(int index) {
    final target = index.clamp(0, 1);
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppPage(
      title: AppLocales.recap.title.tr,
      showBackButton: true,
      showTimeZone: false,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              Design.spacing.xs,
              Design.spacing.screenPadding,
              Design.spacing.md,
            ),
            child: Obx(
              () => AppTabBar<String>(
                value: controller.period.value,
                onChanged: controller.setPeriod,
                items: [
                  AppTabItem(
                    value: 'week',
                    label: AppLocales.recap.periodWeek.tr,
                  ),
                  AppTabItem(
                    value: 'month',
                    label: AppLocales.recap.periodMonth.tr,
                  ),
                  AppTabItem(
                    value: 'year',
                    label: AppLocales.recap.periodYear.tr,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.recap.value == null) {
                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.screenPadding,
                  ),
                  child: const AppSkeletonList(itemCount: 2, itemHeight: 160),
                );
              }
              final model = controller.recap.value;
              if (model == null || controller.hasError.value) {
                return Padding(
                  padding: EdgeInsets.all(Design.spacing.screenPadding),
                  child: AppToneCard(
                    title: AppLocales.recap.loadFailed.tr,
                    leadingIcon: Design.icons.warning,
                    tone: EAppToneCardTone.error,
                    footer: AppButton(
                      text: AppLocales.atom.retry.tr,
                      onPressed: controller.load,
                    ),
                  ),
                );
              }
              if (model.atomsCount == 0) {
                return Center(
                  child: Padding(
                    padding: EdgeInsets.all(Design.spacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Design.icons.sparkles,
                          size: Design.spacing.iconLarge,
                          color: colors.primary,
                        ),
                        SizedBox(height: Design.spacing.md),
                        Text(
                          AppLocales.recap.emptyTitle.tr,
                          style: context.typo.headline4,
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: Design.spacing.xs),
                        Text(
                          AppLocales.recap.emptySub.tr,
                          style: context.typo.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: Design.spacing.screenPadding,
                      ),
                      child: RepaintBoundary(
                        key: _cardBoundaryKey,
                        child: PageView(
                          controller: _pageController,
                          onPageChanged: (idx) =>
                              controller.activeSlide.value = idx,
                          children: [
                            _NumbersStoryCard(
                              model: model,
                              personaLabel: controller.personaLabel(
                                model.personaKey,
                              ),
                            ),
                            _TopicsStoryCard(model: model),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: Design.spacing.sm),
                  Obx(() {
                    final slide = controller.activeSlide.value;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < 2; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: EdgeInsets.symmetric(
                              horizontal: Design.spacing.xs / 2,
                            ),
                            width: slide == i
                                ? Design.spacing.lg
                                : Design.spacing.sm,
                            height: Design.spacing.sm,
                            decoration: BoxDecoration(
                              color: slide == i
                                  ? colors.primary
                                  : colors.textMuted.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                      ],
                    );
                  }),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      Design.spacing.screenPadding,
                      Design.spacing.md,
                      Design.spacing.screenPadding,
                      Design.spacing.lg + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: Obx(() {
                      final slide = controller.activeSlide.value;
                      return Row(
                        children: [
                          AppNeumoPressable(
                            onTap: slide > 0
                                ? () => _goToSlide(slide - 1)
                                : null,
                            circle: true,
                            soft: true,
                            width: 44,
                            height: 44,
                            padding: EdgeInsets.zero,
                            child: Icon(
                              Design.icons.backArrow,
                              size: Design.spacing.iconSmall,
                              color: slide > 0
                                  ? colors.textPrimary
                                  : colors.textMuted,
                            ),
                          ),
                          SizedBox(width: Design.spacing.md),
                          Expanded(
                            child: AppButton(
                              text: AppLocales.recap.shareCard.tr,
                              icon: Design.icons.shareIos,
                              onPressed: _capturing ? null : _shareCardImage,
                            ),
                          ),
                          SizedBox(width: Design.spacing.sm),
                          AppNeumoPressable(
                            onTap: controller.copyRecapSummary,
                            circle: true,
                            soft: true,
                            width: 44,
                            height: 44,
                            padding: EdgeInsets.zero,
                            semanticLabel: AppLocales.recap.copySummary.tr,
                            child: Icon(
                              Design.icons.clipboard,
                              size: Design.spacing.iconSmall,
                              color: colors.primary,
                            ),
                          ),
                          SizedBox(width: Design.spacing.sm),
                          AppNeumoPressable(
                            onTap: slide < 1
                                ? () => _goToSlide(slide + 1)
                                : null,
                            circle: true,
                            soft: true,
                            width: 44,
                            height: 44,
                            padding: EdgeInsets.zero,
                            child: Transform.flip(
                              flipX: true,
                              child: Icon(
                                Design.icons.backArrow,
                                size: Design.spacing.iconSmall,
                                color: slide < 1
                                    ? colors.textPrimary
                                    : colors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _PosterHeader extends StatelessWidget {
  const _PosterHeader({required this.tag, required this.periodLabel});

  final String tag;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Design.icons.sparkles,
                  size: Design.spacing.iconSmall,
                  color: colors.primary,
                ),
                SizedBox(width: Design.spacing.xs),
                Text(
                  'AtomicOS',
                  style: context.typo.labelMedium.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
            Text(
              periodLabel,
              style: context.typo.caption.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        SizedBox(height: Design.spacing.md),
        Align(
          alignment: Alignment.centerLeft,
          child: _TagPill(label: tag),
        ),
      ],
    );
  }
}

class _NumbersStoryCard extends StatelessWidget {
  const _NumbersStoryCard({
    required this.model,
    required this.personaLabel,
  });

  final AtomRecapModel model;
  final String personaLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final noteOnly = model.meetingsCount == 0 && model.notesCount > 0;
    final primaryMetricText = noteOnly
        ? AppLocales.recap.notesLabel.trParams({'count': '${model.notesCount}'})
        : AppLocales.recap.meetingsLabel.trParams({
            'count': '${model.meetingsCount}',
          });

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: AppNeumoSurface(
        padding: EdgeInsets.all(Design.spacing.lg),
        radius: Design.spacing.radiusXLarge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PosterHeader(
              tag: AppLocales.recap.firstNumbersTag.tr,
              periodLabel: model.periodLabel,
            ),
            SizedBox(height: Design.spacing.lg),
            Container(
              padding: EdgeInsets.all(Design.spacing.md),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(Design.spacing.radiusLarge),
              ),
              child: Row(
                children: [
                  Icon(
                    noteOnly ? Design.icons.note : Design.icons.mic,
                    size: Design.spacing.iconLarge,
                    color: colors.primary,
                  ),
                  SizedBox(width: Design.spacing.md),
                  Expanded(
                    child: Text(
                      primaryMetricText,
                      style: context.typo.headline2.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: Design.spacing.lg),
            if (!noteOnly) ...[
              _StatLine(
                icon: Design.icons.clock,
                label: AppLocales.recap.minutesLabel.trParams({
                  'count': '${model.totalMinutes}',
                }),
              ),
              SizedBox(height: Design.spacing.md),
            ],
            if (model.notesCount > 0 && !noteOnly) ...[
              _StatLine(
                icon: Design.icons.note,
                label: AppLocales.recap.notesLabel.trParams({
                  'count': '${model.notesCount}',
                }),
              ),
              SizedBox(height: Design.spacing.md),
            ],
            if (model.busiestWeekday != null) ...[
              _StatLine(
                icon: Design.icons.calendar,
                label: AppLocales.recap.busiestDayLabel.trParams({
                  'day': model.busiestWeekday!,
                }),
              ),
              SizedBox(height: Design.spacing.md),
            ],
            _StatLine(
              icon: Design.icons.person,
              label: model.uniquePeopleCount > 0
                  ? AppLocales.recap.peopleMetLabel.trParams({
                      'count': '${model.uniquePeopleCount}',
                    })
                  : AppLocales.recap.noPeopleYet.tr,
            ),
            SizedBox(height: Design.spacing.xl),
            _PersonaBadge(label: personaLabel),
          ],
        ),
      ),
    );
  }
}

class _TopicsStoryCard extends StatelessWidget {
  const _TopicsStoryCard({required this.model});

  final AtomRecapModel model;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: AppNeumoSurface(
        padding: EdgeInsets.all(Design.spacing.lg),
        radius: Design.spacing.radiusXLarge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PosterHeader(
              tag: AppLocales.recap.topThemesTag.tr,
              periodLabel: model.periodLabel,
            ),
            SizedBox(height: Design.spacing.lg),
            if (model.topNeuron != null) ...[
              Container(
                padding: EdgeInsets.all(Design.spacing.md),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(
                    Design.spacing.radiusMedium,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Design.icons.molecule,
                      color: colors.primary,
                      size: Design.spacing.iconMedium,
                    ),
                    SizedBox(width: Design.spacing.sm),
                    Expanded(
                      child: Text(
                        AppLocales.recap.topNeuronLabel.trParams({
                          'name': model.topNeuron!.name,
                          'count': '${model.topNeuron!.atomsCount}',
                        }),
                        style: context.typo.labelLarge.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: Design.spacing.lg),
            ],
            if (model.topKeywords.isNotEmpty) ...[
              Text(
                AppLocales.recap.topKeywordsHeading.tr,
                style: context.typo.labelMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              SizedBox(height: Design.spacing.sm),
              Wrap(
                spacing: Design.spacing.xs,
                runSpacing: Design.spacing.xs,
                children: [
                  for (final topic in model.topKeywords)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: Design.spacing.sm,
                        vertical: Design.spacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${topic.name} · ${topic.count}',
                        style: context.typo.caption.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: Design.spacing.lg),
            ],
            if (model.topPeople.isNotEmpty) ...[
              Text(
                AppLocales.recap.topPeopleHeading.tr,
                style: context.typo.labelMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              SizedBox(height: Design.spacing.sm),
              for (final person in model.topPeople)
                Padding(
                  padding: EdgeInsets.only(bottom: Design.spacing.xs),
                  child: Row(
                    children: [
                      Icon(
                        Design.icons.person,
                        size: Design.spacing.iconSmall,
                        color: colors.primary,
                      ),
                      SizedBox(width: Design.spacing.xs),
                      Expanded(
                        child: Text(
                          person.name,
                          style: context.typo.bodyMedium,
                        ),
                      ),
                      Text(
                        '${person.count}',
                        style: context.typo.labelMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.sm,
        vertical: Design.spacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(Design.spacing.radiusSmall),
      ),
      child: Text(
        label,
        style: context.typo.caption.copyWith(
          color: colors.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Icon(icon, size: Design.spacing.iconSmall, color: colors.primary),
        SizedBox(width: Design.spacing.sm),
        Expanded(
          child: Text(
            label,
            style: context.typo.headline4.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _PersonaBadge extends StatelessWidget {
  const _PersonaBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Container(
          width: Design.spacing.xxl,
          height: Design.spacing.xxl,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.primary.withValues(alpha: 0.16),
          ),
          child: Icon(
            Design.icons.sparkles,
            color: colors.primary,
            size: Design.spacing.iconMedium,
          ),
        ),
        SizedBox(width: Design.spacing.sm),
        Expanded(
          child: Text(
            label,
            style: context.typo.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
