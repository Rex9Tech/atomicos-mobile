// lib/modules/recap/pages/recap.page.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/config/config.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/routes/app.routes.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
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
  final List<GlobalKey> _slideBoundaryKeys = [GlobalKey(), GlobalKey()];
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
      final activeIndex = controller.activeSlide.value.clamp(0, 1);
      final boundary =
          _slideBoundaryKeys[activeIndex].currentContext?.findRenderObject()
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
      final prefix = AppConfig.appSlug.isNotEmpty ? AppConfig.appSlug : 'app';
      final path =
          '${dir.path}/${prefix}_recap_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File(path);
      await file.writeAsBytes(bytes.buffer.asUint8List());

      final caption = _buildShareCaption(controller.recap.value);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: caption),
      );
    } catch (_) {
      AppSnackbar.error(AppLocales.recap.shareFailed.tr);
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  String _buildShareCaption(AtomRecapModel? model) {
    final appName = AppConfig.appName;
    final url = AppConfig.websiteUrl;
    final period = model?.periodLabel ?? '';
    final metric = model == null ? '' : formatRecapPrimaryMetric(model);

    if (model == null || metric.isEmpty) {
      return url.isNotEmpty ? '$appName - $url' : appName;
    }

    if (url.isNotEmpty) {
      return AppLocales.recap.shareCaptionWithUrl.trParams({
        'period': period.isNotEmpty ? period : appName,
        'app': appName,
        'metric': metric,
        'url': url,
      });
    }

    return AppLocales.recap.shareCaption.trParams({
      'period': period.isNotEmpty ? period : appName,
      'app': appName,
      'metric': metric,
    });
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
              if (controller.isLoading.value &&
                  controller.recap.value == null) {
                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.screenPadding,
                  ),
                  child: const AppSkeletonList(itemCount: 2, itemHeight: 160),
                );
              }
              final model = controller.recap.value;
              if (model == null || controller.hasError.value) {
                return Align(
                  alignment: Alignment.topCenter,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(Design.spacing.screenPadding),
                    child: AppToneCard(
                      title: AppLocales.recap.loadFailed.tr,
                      leadingIcon: Design.icons.warning,
                      tone: EAppToneCardTone.error,
                      footer: AppButton(
                        text: AppLocales.atom.retry.tr,
                        isExpanded: true,
                        onPressed: controller.load,
                      ),
                    ),
                  ),
                );
              }
              if (model.atomsCount == 0) {
                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(Design.spacing.screenPadding),
                    child: AppEmptyState(
                      icon: Design.icons.sparkles,
                      title: AppLocales.recap.emptyTitle.tr,
                      subtitle: AppLocales.recap.emptySub.tr,
                      primaryLabel: AppLocales.recap.startFirstAtom.tr,
                      primaryIcon: Design.icons.mic,
                      onPrimaryTap: AppRoutes.toLiveActivity,
                      secondaryLabel: AppLocales.recap.createAtom.tr,
                      onSecondaryTap: AppRoutes.toAtomCreate,
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      onPageChanged: (idx) =>
                          controller.activeSlide.value = idx,
                      children: [
                        _NumbersStoryCard(
                          boundaryKey: _slideBoundaryKeys[0],
                          model: model,
                          personaLabel: controller.personaLabel(
                            model.personaKey,
                          ),
                        ),
                        _TopicsStoryCard(
                          boundaryKey: _slideBoundaryKeys[1],
                          model: model,
                        ),
                      ],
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

/// Shared poster canvas exported cleanly by [RepaintBoundary] without empty
/// screen void below the card.
class _RecapPosterFrame extends StatelessWidget {
  const _RecapPosterFrame({
    required this.boundaryKey,
    required this.periodLabel,
    required this.tag,
    required this.headline,
    required this.mascotAsset,
    this.personaLabel,
    required this.body,
  });

  final GlobalKey boundaryKey;
  final String periodLabel;
  final String tag;
  final String headline;
  final String mascotAsset;
  final String? personaLabel;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final appName = AppConfig.appName;

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        Design.spacing.screenPadding,
        Design.spacing.sm,
        Design.spacing.screenPadding,
        Design.spacing.xl,
      ),
      child: RepaintBoundary(
        key: boundaryKey,
        child: Container(
          padding: EdgeInsets.all(Design.spacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Design.spacing.radiusXLarge + 6),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(
                  colors.primary.withValues(alpha: 0.16),
                  colors.background,
                ),
                colors.background,
                Color.alphaBlend(
                  colors.primary.withValues(alpha: 0.10),
                  colors.background,
                ),
              ],
            ),
            border: Border.all(
              color: colors.primary.withValues(alpha: 0.22),
              width: 1,
            ),
          ),
          child: Container(
            padding: EdgeInsets.all(Design.spacing.lg),
            decoration: BoxDecoration(
              color: colors.neumo,
              borderRadius: BorderRadius.circular(Design.spacing.radiusXLarge),
              border: Border.all(
                color: colors.border.withValues(alpha: 0.35),
                width: 1,
              ),
              boxShadow: colors.neumoShadowSoft,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PosterBrandHeader(
                  appName: appName,
                  periodLabel: periodLabel,
                ),
                SizedBox(height: Design.spacing.md),
                _PosterMascotHero(
                  tag: tag,
                  headline: headline,
                  mascotAsset: mascotAsset,
                  personaLabel: personaLabel,
                ),
                SizedBox(height: Design.spacing.lg),
                body,
                SizedBox(height: Design.spacing.lg),
                _PosterMarketingFooter(appName: appName),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PosterBrandHeader extends StatelessWidget {
  const _PosterBrandHeader({
    required this.appName,
    required this.periodLabel,
  });

  final String appName;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(
            Design.media.brandIcon,
            width: 24,
            height: 24,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: 24,
              height: 24,
              color: colors.primary.withValues(alpha: 0.14),
              child: Icon(
                Design.icons.sparkles,
                size: 14,
                color: colors.primary,
              ),
            ),
          ),
        ),
        SizedBox(width: Design.spacing.xs + 2),
        Expanded(
          child: Text(
            appName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.typo.labelLarge.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ),
        if (periodLabel.isNotEmpty) ...[
          SizedBox(width: Design.spacing.sm),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: Design.spacing.sm,
              vertical: Design.spacing.xs,
            ),
            decoration: BoxDecoration(
              color: colors.background,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: colors.border.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              periodLabel,
              style: context.typo.caption.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _PosterMascotHero extends StatelessWidget {
  const _PosterMascotHero({
    required this.tag,
    required this.headline,
    required this.mascotAsset,
    this.personaLabel,
  });

  final String tag;
  final String headline;
  final String mascotAsset;
  final String? personaLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: EdgeInsets.all(Design.spacing.md),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(Design.spacing.radiusLarge),
        border: Border.all(
          color: colors.primary.withValues(alpha: 0.16),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TagPill(label: tag),
                SizedBox(height: Design.spacing.sm),
                Text(
                  headline,
                  style: context.typo.headline2.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                    height: 1.12,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (personaLabel != null && personaLabel!.isNotEmpty) ...[
                  SizedBox(height: Design.spacing.sm),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: Design.spacing.sm + 2,
                      vertical: Design.spacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.neumo,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: colors.primary.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Design.icons.sparkles,
                          size: 13,
                          color: colors.primary,
                        ),
                        SizedBox(width: Design.spacing.xs),
                        Flexible(
                          child: Text(
                            personaLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.typo.caption.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: Design.spacing.sm),
          Container(
            width: 88,
            height: 88,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.primary.withValues(alpha: 0.14),
            ),
            child: Image.asset(
              mascotAsset,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Center(
                child: Icon(
                  Design.icons.sparkles,
                  color: colors.primary,
                  size: 36,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterMarketingFooter extends StatelessWidget {
  const _PosterMarketingFooter({required this.appName});

  final String appName;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final websiteUrl = AppConfig.websiteUrl;
    final websiteDomain = AppConfig.websiteDomain;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(
          height: 1,
          thickness: 1,
          color: colors.border.withValues(alpha: 0.4),
        ),
        SizedBox(height: Design.spacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocales.recap.promoTagline.tr,
                    style: context.typo.labelLarge.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    AppLocales.recap.promoCta.trParams({'app': appName}),
                    style: context.typo.caption.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (websiteDomain.isNotEmpty) ...[
                    SizedBox(height: Design.spacing.xs + 2),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: Design.spacing.sm + 2,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: colors.primary.withValues(alpha: 0.24),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            websiteDomain,
                            style: context.typo.caption.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Design.icons.northEast,
                            size: 12,
                            color: colors.primary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (websiteUrl.isNotEmpty) ...[
              SizedBox(width: Design.spacing.md),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFFFF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colors.border.withValues(alpha: 0.35),
                  ),
                ),
                child: QrImageView(
                  data: websiteUrl,
                  version: QrVersions.auto,
                  size: 56,
                  padding: EdgeInsets.zero,
                  backgroundColor: const Color(0xFFFFFFFF),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _NumbersStoryCard extends StatelessWidget {
  const _NumbersStoryCard({
    required this.boundaryKey,
    required this.model,
    required this.personaLabel,
  });

  final GlobalKey boundaryKey;
  final AtomRecapModel model;
  final String personaLabel;

  @override
  Widget build(BuildContext context) {
    final hasMeetings = model.meetingsCount > 0;
    final metricText = formatRecapPrimaryMetric(model);

    final stats = <Widget>[
      if (model.totalMinutes > 0)
        _StatLine(
          icon: Design.icons.clock,
          label: (model.totalMinutes == 1
                  ? AppLocales.recap.minutesLabelOne
                  : AppLocales.recap.minutesLabel)
              .trParams({'count': '${model.totalMinutes}'}),
        ),
      if (model.notesCount > 0 && hasMeetings)
        _StatLine(
          icon: Design.icons.note,
          label: (model.notesCount == 1
                  ? AppLocales.recap.notesLabelOne
                  : AppLocales.recap.notesLabel)
              .trParams({'count': '${model.notesCount}'}),
        ),
      if (model.busiestWeekday != null && model.atomsCount >= 2)
        _StatLine(
          icon: Design.icons.calendar,
          label: AppLocales.recap.busiestDayLabel.trParams({
            'day': model.busiestWeekday!,
          }),
        ),
      if (model.uniquePeopleCount > 0)
        _StatLine(
          icon: Design.icons.person,
          label: AppLocales.recap.peopleMetLabel.trParams({
            'count': '${model.uniquePeopleCount}',
          }),
        ),
    ];

    return _RecapPosterFrame(
      boundaryKey: boundaryKey,
      periodLabel: model.periodLabel,
      tag: AppLocales.recap.firstNumbersTag.tr,
      headline: metricText,
      mascotAsset: Design.media.mascotHero,
      personaLabel: personaLabel,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0) SizedBox(height: Design.spacing.md),
            stats[i],
          ],
        ],
      ),
    );
  }
}

class _TopicsStoryCard extends StatelessWidget {
  const _TopicsStoryCard({
    required this.boundaryKey,
    required this.model,
  });

  final GlobalKey boundaryKey;
  final AtomRecapModel model;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final hasAnyTheme =
        model.topNeuron != null ||
        model.topKeywords.isNotEmpty ||
        model.topPeople.isNotEmpty;

    final headline = model.topNeuron != null
        ? model.topNeuron!.name
        : formatRecapPrimaryMetric(model);

    return _RecapPosterFrame(
      boundaryKey: boundaryKey,
      periodLabel: model.periodLabel,
      tag: AppLocales.recap.topThemesTag.tr,
      headline: headline,
      mascotAsset: Design.media.mascotSummarize,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!hasAnyTheme)
            Text(
              AppLocales.recap.emptyThemesSub.tr,
              style: context.typo.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
          if (model.topNeuron != null) ...[
            Container(
              padding: EdgeInsets.all(Design.spacing.md),
              decoration: BoxDecoration(
                color: colors.neumoTinted,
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
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (model.topKeywords.isNotEmpty || model.topPeople.isNotEmpty)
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
                      horizontal: Design.spacing.sm + 2,
                      vertical: Design.spacing.xs + 1,
                    ),
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: colors.border.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          topic.name,
                          style: context.typo.caption.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: 6),
                        Text(
                          '${topic.count}',
                          style: context.typo.caption.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (model.topPeople.isNotEmpty) SizedBox(height: Design.spacing.lg),
          ],
          if (model.topPeople.isNotEmpty) ...[
            Text(
              AppLocales.recap.topPeopleHeading.tr,
              style: context.typo.labelMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            SizedBox(height: Design.spacing.sm),
            Container(
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(
                  Design.spacing.radiusMedium,
                ),
                border: Border.all(
                  color: colors.border.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < model.topPeople.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: colors.border.withValues(alpha: 0.25),
                      ),
                    _RecapPersonRow(person: model.topPeople[i]),
                  ],
                ],
              ),
            ),
          ],
        ],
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
        color: colors.neumoTinted,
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

class _RecapPersonRow extends StatelessWidget {
  const _RecapPersonRow({required this.person});

  final RecapCountEntry person;

  String get _initial {
    final trimmed = person.name.trim();
    if (trimmed.isEmpty) return '?';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.md,
        vertical: Design.spacing.sm + 1,
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Text(
              _initial,
              style: context.typo.caption.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(width: Design.spacing.sm),
          Expanded(
            child: Text(
              person.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.typo.bodyMedium.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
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
              color: colors.neumoTinted,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${person.count}',
              style: context.typo.caption.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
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
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.neumoTinted,
          ),
          child: Icon(icon, size: 16, color: colors.primary),
        ),
        SizedBox(width: Design.spacing.md),
        Expanded(
          child: Text(
            label,
            style: context.typo.bodyLarge.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
