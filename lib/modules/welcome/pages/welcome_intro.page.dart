// lib/modules/welcome/pages/welcome_intro.page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

/// First-run welcome: three quick cards that explain Atoms, Neurons and the
/// AI workspace, then one guided action (record a meeting / write a note).
/// Shown once per install - see HomeController._maybeShowWelcomeIntro.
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
    Get.find<StorageService>().setWelcomeIntroSeen(true);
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

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && Get.isRegistered<StorageService>()) {
          Get.find<StorageService>().setWelcomeIntroSeen(true);
        }
      },
      child: AppPage(
        backgroundColor: colors.background,
        padding: EdgeInsets.zero,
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
                        width: 40,
                        height: 40,
                        padding: EdgeInsets.zero,
                        child: Center(
                          child: Icon(
                            Design.icons.brain,
                            size: 20,
                            color: colors.primary,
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
                ],
              ),
            ),

            SizedBox(height: Design.spacing.md),

            // Cards - horizontal padding lives inside each slide so PageView
            // never clips left/right neumorphic shadows.
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (index) => setState(() => _step = index),
                children: [
                  _WelcomeStep(
                    step: 1,
                    total: 3,
                    icon: Design.icons.mic,
                    title: AppLocales.welcome.step1Title.tr,
                    body: AppLocales.welcome.step1Body.tr,
                  ),
                  _WelcomeStep(
                    step: 2,
                    total: 3,
                    icon: Design.icons.brain,
                    title: AppLocales.welcome.step2Title.tr,
                    body: AppLocales.welcome.step2Body.tr,
                  ),
                  _WelcomeStep(
                    step: 3,
                    total: 3,
                    icon: Design.icons.sparkles,
                    title: AppLocales.welcome.step3Title.tr,
                    body: AppLocales.welcome.step3Body.tr,
                  ),
                ],
              ),
            ),

            SizedBox(height: Design.spacing.sm),

            // Recessed neumorphic progress rail
            Center(
              child: AppNeumoSurface(
                depth: ENeumoDepth.inset,
                radius: 999,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (index) {
                    final active = index == _step;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: active ? 24 : 8,
                      height: 8,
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
                Design.spacing.lg,
                Design.spacing.screenPadding,
                Design.spacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_isLast) ...[
                    AppButton(
                      text: AppLocales.welcome.ctaRecord.tr,
                      isExpanded: true,
                      onPressed: () => _finish(then: AppRoutes.toLiveActivity),
                    ),
                    SizedBox(height: Design.spacing.sm + 2),
                    AppNeumoPressable(
                      onTap: () => _finish(
                        then: () => AppRoutes.toAtomCreate(mode: 'note'),
                      ),
                      padding: EdgeInsets.symmetric(
                        vertical: Design.spacing.md,
                      ),
                      radius: 999,
                      child: Center(
                        child: Text(
                          AppLocales.welcome.ctaNote.tr,
                          style: context.typo.labelLarge.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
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
      ),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep({
    required this.step,
    required this.total,
    required this.icon,
    required this.title,
    required this.body,
  });

  final int step;
  final int total;
  final IconData icon;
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
        padding: EdgeInsets.all(Design.spacing.xl),
        radius: Design.spacing.radiusXLarge,
        // Center when the content fits; scroll instead of overflowing on
        // short viewports (the CTA bar below can grow with button styles).
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
            // Tactile double-layer neumorphic hero medallion
            AppNeumoSurface(
              circle: true,
              width: 104,
              height: 104,
              padding: const EdgeInsets.all(10),
              child: AppNeumoSurface(
                circle: true,
                depth: ENeumoDepth.inset,
                padding: const EdgeInsets.all(10),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.primary.withValues(alpha: 0.12),
                  ),
                  child: Icon(icon, size: 34, color: colors.primary),
                ),
              ),
            ),
            SizedBox(height: Design.spacing.lg),
            // Soft recessed step pill
            AppNeumoSurface(
              depth: ENeumoDepth.inset,
              radius: 999,
              padding: EdgeInsets.symmetric(
                horizontal: Design.spacing.md,
                vertical: 5,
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
            SizedBox(height: Design.spacing.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.typo.headline2.copyWith(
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
                height: 1.55,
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
