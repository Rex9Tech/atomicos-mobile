// lib/modules/welcome/pages/welcome_intro.page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/modules/auth/auth.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

/// First-run welcome: three tactile neumorphic cards introducing Atoms, Neurons,
/// and AI recall with brand mascot artwork, followed by a guided first capture.
/// Shown strictly once for fresh signups - see HomeController._maybeShowWelcomeIntro.
class WelcomeIntroPage extends StatefulWidget {
  const WelcomeIntroPage({super.key});

  @override
  State<WelcomeIntroPage> createState() => _WelcomeIntroPageState();
}

class _WelcomeIntroPageState extends State<WelcomeIntroPage> {
  final PageController _pages = PageController();
  int _step = 0;

  bool get _isLast => _step == 2;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// Marks the intro as seen, closes it, then optionally continues into the
  /// guided action. Pop-first: GetX 4.7.3 swallows route pops while a snackbar
  /// is open, but this page never shows one - pop before push none the less.
  void _finish({VoidCallback? then}) {
    final storage = Get.find<StorageService>();
    storage.setPendingWelcomeIntro(false);
    storage.setWelcomeIntroSeen(true);
    final navigator = Get.key.currentState;
    if (navigator != null && navigator.canPop()) {
      Get.back();
    }
    then?.call();
  }

  void _next() {
    if (_isLast) return;
    HapticFeedback.selectionClick();
    _pages.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final creditsText = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>().currentUser.value?.formattedCredits ?? ''
        : '';
    final creditsCount = num.tryParse(creditsText) ?? 0;

    return AppPage(
      backgroundColor: colors.background,
      padding: EdgeInsets.zero,
      onPopped: () {
        if (Get.isRegistered<StorageService>()) {
          final storage = Get.find<StorageService>();
          storage.setPendingWelcomeIntro(false);
          storage.setWelcomeIntroSeen(true);
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Padding(
            padding: EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              Design.spacing.md,
              Design.spacing.screenPadding,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    AppNeumoSurface(
                      circle: true,
                      soft: true,
                      width: 44,
                      height: 44,
                      padding: EdgeInsets.all(Design.spacing.xs),
                      child: ClipOval(
                        child: Image.asset(
                          Design.media.brandIcon,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    SizedBox(width: Design.spacing.sm),
                    Expanded(
                      child: Text(
                        AppLocales.welcome.title.tr,
                        style: context.typo.headline3.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    AppNeumoPressable(
                      onTap: () => _finish(),
                      soft: true,
                      padding: EdgeInsets.symmetric(
                        horizontal: Design.spacing.md,
                        vertical: Design.spacing.sm,
                      ),
                      radius: 999,
                      child: Text(
                        AppLocales.welcome.skip.tr,
                        style: context.typo.labelMedium.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: Design.spacing.sm),
                Text(
                  AppLocales.welcome.subtitle.tr,
                  style: context.typo.bodyMedium.copyWith(
                    color: colors.textSecondary,
                    height: 1.45,
                  ),
                ),
                if (creditsCount > 0) ...[
                  SizedBox(height: Design.spacing.sm),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AppNeumoSurface(
                      depth: ENeumoDepth.inset,
                      soft: true,
                      radius: 999,
                      color: colors.neumoTinted,
                      padding: EdgeInsets.symmetric(
                        horizontal: Design.spacing.md,
                        vertical: Design.spacing.xs,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Design.icons.bolt,
                            size: Design.spacing.iconSmall,
                            color: colors.primary,
                          ),
                          SizedBox(width: Design.spacing.xs),
                          Text(
                            AppLocales.welcome.freeCreditsBadge.trParams({
                              'count': creditsText,
                            }),
                            style: context.typo.caption.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          SizedBox(height: Design.spacing.xs),

          // Slides - generous outer padding preserves full neumorphic shadow spread.
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (index) => setState(() => _step = index),
              children: [
                _WelcomeStep(
                  step: 1,
                  total: 3,
                  visual: const _CaptureStageVisual(),
                  title: AppLocales.welcome.step1Title.tr,
                  body: AppLocales.welcome.step1Body.tr,
                ),
                _WelcomeStep(
                  step: 2,
                  total: 3,
                  visual: const _NeuronsHubVisual(),
                  title: AppLocales.welcome.step2Title.tr,
                  body: AppLocales.welcome.step2Body.tr,
                ),
                _WelcomeStep(
                  step: 3,
                  total: 3,
                  visual: const _AskInsightVisual(),
                  title: AppLocales.welcome.step3Title.tr,
                  body: AppLocales.welcome.step3Body.tr,
                ),
              ],
            ),
          ),

          // Recessed neumorphic progress rail
          Center(
            child: AppNeumoSurface(
              depth: ENeumoDepth.inset,
              radius: 999,
              padding: EdgeInsets.symmetric(
                horizontal: Design.spacing.md,
                vertical: Design.spacing.xs + 2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(3, (index) {
                  final active = index == _step;
                  return AnimatedContainer(
                    duration: Design.timers.short,
                    curve: Curves.easeOutCubic,
                    margin: EdgeInsets.symmetric(horizontal: Design.spacing.xs),
                    width: active ? Design.spacing.xxl : Design.spacing.sm,
                    height: Design.spacing.sm,
                    decoration: BoxDecoration(
                      color: active
                          ? colors.primary
                          : colors.textMuted.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: active
                          ? [
                              BoxShadow(
                                color: colors.primary.withValues(alpha: 0.4),
                                blurRadius: 6,
                                offset: const Offset(0, 1),
                              ),
                            ]
                          : null,
                    ),
                  );
                }),
              ),
            ),
          ),

          // Bottom CTA bar
          Padding(
            padding: EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              Design.spacing.md,
              Design.spacing.screenPadding,
              Design.spacing.lg + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isLast) ...[
                  AppButton(
                    text: AppLocales.welcome.ctaRecord.tr,
                    icon: Design.icons.mic,
                    isExpanded: true,
                    onPressed: () => _finish(then: AppRoutes.toLiveActivity),
                  ),
                  SizedBox(height: Design.spacing.md),
                  AppButton(
                    type: EButtonType.secondary,
                    text: AppLocales.welcome.ctaNote.tr,
                    isExpanded: true,
                    onPressed: () => _finish(
                      then: () => AppRoutes.toAtomCreate(mode: 'note'),
                    ),
                  ),
                ] else
                  AppButton(
                    text: AppLocales.welcome.next.tr,
                    isExpanded: true,
                    onPressed: _next,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep({
    required this.step,
    required this.total,
    required this.visual,
    required this.title,
    required this.body,
  });

  final int step;
  final int total;
  final Widget visual;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.screenPadding,
        vertical: Design.spacing.md,
      ),
      child: AppNeumoSurface(
        padding: EdgeInsets.all(Design.spacing.lg),
        radius: Design.spacing.radiusXLarge,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.all(Design.spacing.sm),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - Design.spacing.sm * 2)
                    .clamp(0.0, double.infinity),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  visual,
                  SizedBox(height: Design.spacing.lg),
                  AppNeumoSurface(
                    depth: ENeumoDepth.inset,
                    radius: 999,
                    padding: EdgeInsets.symmetric(
                      horizontal: Design.spacing.md,
                      vertical: Design.spacing.xs,
                    ),
                    child: Text(
                      '0$step / 0$total',
                      style: context.typo.caption.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  SizedBox(height: Design.spacing.md),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: context.typo.headline3.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  SizedBox(height: Design.spacing.sm),
                  Text(
                    body,
                    textAlign: TextAlign.center,
                    style: context.typo.bodyMedium.copyWith(
                      color: colors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Slide 1 visual: mascot medallion + recessed live capture waveform capsule.
class _CaptureStageVisual extends StatelessWidget {
  const _CaptureStageVisual();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const heights = <double>[8, 16, 12, 22, 14, 24, 10, 18, 12, 16, 9];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppNeumoSurface(
          circle: true,
          width: 116,
          height: 116,
          padding: EdgeInsets.all(Design.spacing.sm),
          child: AppNeumoSurface(
            circle: true,
            depth: ENeumoDepth.inset,
            padding: EdgeInsets.all(Design.spacing.xs),
            color: colors.neumoTinted,
            child: ClipOval(
              child: Image.asset(
                Design.media.mascotHero,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
        SizedBox(height: Design.spacing.md),
        AppNeumoSurface(
          depth: ENeumoDepth.inset,
          radius: 999,
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.md,
            vertical: Design.spacing.xs + 2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.primary,
                ),
              ),
              SizedBox(width: Design.spacing.sm),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: heights
                    .map(
                      (h) => Container(
                        width: 3,
                        height: h,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
              SizedBox(width: Design.spacing.sm),
              Icon(
                Design.icons.mic,
                size: 14,
                color: colors.primary,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Slide 2 visual: central Neuron hub surrounded by tactile topic pills.
class _NeuronsHubVisual extends StatelessWidget {
  const _NeuronsHubVisual();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppNeumoSurface(
          circle: true,
          width: 112,
          height: 112,
          padding: EdgeInsets.all(Design.spacing.md),
          child: AppNeumoSurface(
            circle: true,
            depth: ENeumoDepth.inset,
            padding: EdgeInsets.all(Design.spacing.sm),
            color: colors.neumoTinted,
            child: Icon(
              Design.icons.brain,
              size: Design.spacing.iconXLarge,
              color: colors.primary,
            ),
          ),
        ),
        SizedBox(height: Design.spacing.md),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Design.spacing.sm,
          runSpacing: Design.spacing.xs,
          children: [
            _MiniTopicPill(
              icon: Design.icons.micOutline,
              label: AppLocales.home.recordMeeting.tr,
            ),
            _MiniTopicPill(
              icon: Design.icons.note,
              label: AppLocales.create.noteTitle.tr,
            ),
            _MiniTopicPill(
              icon: Design.icons.upload,
              label: AppLocales.create.uploadFile.tr,
            ),
          ],
        ),
      ],
    );
  }
}

/// Slide 3 visual: summarize mascot + action insight pills.
class _AskInsightVisual extends StatelessWidget {
  const _AskInsightVisual();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppNeumoSurface(
          circle: true,
          width: 116,
          height: 116,
          padding: EdgeInsets.all(Design.spacing.sm),
          child: AppNeumoSurface(
            circle: true,
            depth: ENeumoDepth.inset,
            padding: EdgeInsets.all(Design.spacing.xs),
            color: colors.neumoTinted,
            child: ClipOval(
              child: Image.asset(
                Design.media.mascotSummarize,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
        SizedBox(height: Design.spacing.md),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Design.spacing.sm,
          runSpacing: Design.spacing.xs,
          children: [
            _MiniTopicPill(
              icon: Design.icons.sparkles,
              label: AppLocales.ai.resultSummary.tr,
            ),
            _MiniTopicPill(
              icon: Design.icons.check,
              label: AppLocales.ai.resultDecisions.tr,
            ),
          ],
        ),
      ],
    );
  }
}

class _MiniTopicPill extends StatelessWidget {
  const _MiniTopicPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoSurface(
      depth: ENeumoDepth.inset,
      soft: true,
      radius: 999,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.md,
        vertical: Design.spacing.xs + 2,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: colors.primary),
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
