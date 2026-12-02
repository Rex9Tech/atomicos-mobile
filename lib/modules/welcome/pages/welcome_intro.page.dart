// lib/modules/welcome/pages/welcome_intro.page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rexone_mobile/constants/constants.dart';
import 'package:rexone_mobile/design/design.dart';
import 'package:rexone_mobile/locales/locales.dart';
import 'package:rexone_mobile/routes/routes.dart';
import 'package:rexone_mobile/services/storage.service.dart';

/// First-run welcome: three quick cards that explain Atoms, Molecules and the
/// AI workspace, then one guided action (record a meeting / write a note).
/// Shown once per install — see HomeController._maybeShowWelcomeIntro.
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
  /// is open, but this page never shows one — pop before push none the less.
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
    _pages.nextPage(
      duration: const Duration(milliseconds: 260),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppLocales.welcome.title.tr,
                  style: context.typo.headline3.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AppNeumoPressable(
                onTap: () => _finish(),
                padding: EdgeInsets.symmetric(
                  horizontal: Design.spacing.md,
                  vertical: Design.spacing.sm,
                ),
                radius: 999,
                child: Text(
                  AppLocales.welcome.skip.tr,
                  style: context.typo.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: Design.spacing.sm),
          Text(
            AppLocales.welcome.subtitle.tr,
            style: context.typo.bodyMedium.copyWith(color: colors.textSecondary),
          ),
          SizedBox(height: Design.spacing.lg),
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (index) => setState(() => _step = index),
              children: [
                _WelcomeStep(
                  step: 1,
                  title: AppLocales.welcome.step1Title.tr,
                  body: AppLocales.welcome.step1Body.tr,
                ),
                _WelcomeStep(
                  step: 2,
                  title: AppLocales.welcome.step2Title.tr,
                  body: AppLocales.welcome.step2Body.tr,
                ),
                _WelcomeStep(
                  step: 3,
                  title: AppLocales.welcome.step3Title.tr,
                  body: AppLocales.welcome.step3Body.tr,
                ),
              ],
            ),
          ),
          SizedBox(height: Design.spacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(3, (index) {
              final active = index == _step;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: EdgeInsets.symmetric(
                  horizontal: Design.spacing.xs / 2,
                ),
                width: active ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: active ? colors.primary : colors.divider,
                  borderRadius: BorderRadius.circular(999),
                ),
              );
            }),
          ),
          SizedBox(height: Design.spacing.lg),
          if (_isLast) ...[
            AppButton(
              text: AppLocales.welcome.ctaRecord.tr,
              isExpanded: true,
              onPressed: () => _finish(then: AppRoutes.toLiveActivity),
            ),
            SizedBox(height: Design.spacing.sm),
            AppNeumoPressable(
              onTap: () => _finish(
                then: () => AppRoutes.toAtomCreate(mode: 'note'),
              ),
              padding: EdgeInsets.symmetric(vertical: Design.spacing.md),
              radius: Design.spacing.radiusMedium,
              child: Center(
                child: Text(
                  AppLocales.welcome.ctaNote.tr,
                  style: context.typo.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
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
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep({
    required this.step,
    required this.title,
    required this.body,
  });

  final int step;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoSurface(
      padding: EdgeInsets.all(Design.spacing.lg),
      radius: Design.spacing.radiusXLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$step',
              style: context.typo.headline3.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(height: Design.spacing.md),
          Text(
            title,
            style: context.typo.headline3.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: Design.spacing.sm),
          Text(
            body,
            style: context.typo.bodyMedium.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
