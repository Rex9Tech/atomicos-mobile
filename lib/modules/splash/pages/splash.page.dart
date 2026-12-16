import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/config/config.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';

import '../controllers/splash.controller.dart';

class SplashPage extends GetView<SplashController> {
  const SplashPage({super.key});

  /// Delays the VPN hint so quick launches stay uncluttered while slower or
  /// VPN-blocked startups bring it in to catch the user's attention.
  static const Duration vpnHintDelay = Duration(seconds: 3);

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isBlocked = controller.isForceUpdateBlocked.value;
      final version = controller.latestVersion.value;
      final title = (version?.title?.trim().isNotEmpty == true)
          ? version!.title!.trim()
          : AppLocales.update.title.tr;
      final message = (version?.description?.trim().isNotEmpty == true)
          ? version!.description!.trim()
          : AppLocales.update.message.tr;
      final nextNumber = version?.number.trim() ?? '';
      final versionText = nextNumber.isNotEmpty
          ? '${AppInfo.version} (${AppInfo.buildNumber}) -> $nextNumber'
          : '${AppInfo.version} (${AppInfo.buildNumber})';

      return AppPage(
        allowBack: !isBlocked,
        backgroundColor: context.colors.background,
        padding: EdgeInsets.zero,
        child: isBlocked
            ? SafeArea(
                top: false,
                child: Center(
                  child: AppScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: EdgeInsets.all(Design.spacing.screenPadding),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppNeumoSurface(
                          circle: true,
                          soft: true,
                          width: 72,
                          height: 72,
                          padding: EdgeInsets.zero,
                          color: Color.alphaBlend(
                            context.colors.warning.withValues(alpha: 0.14),
                            context.colors.neumo,
                          ),
                          child: Center(
                            child: Icon(
                              Design.icons.warning,
                              size: Design.spacing.iconXLarge,
                              color: context.colors.warning,
                            ),
                          ),
                        ),
                        SizedBox(height: Design.spacing.xl),
                        Text(
                          title,
                          style: context.typo.headline3,
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: Design.spacing.md),
                        Text(
                          message,
                          style: context.typo.bodyMedium.copyWith(
                            color: context.colors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: Design.spacing.sm),
                        Text(
                          versionText,
                          style: context.typo.caption.copyWith(
                            color: context.colors.textTertiary,
                          ),
                        ),
                        SizedBox(height: Design.spacing.xxl),
                        AppButton(
                          text: AppLocales.update.update.tr,
                          onPressed: controller.openStore,
                          isExpanded: true,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : _buildSplashBody(context),
      );
    });
  }

  Widget _buildSplashBody(BuildContext context) {
    final colors = context.colors;

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return AppScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: Design.spacing.screenPadding,
              vertical: Design.spacing.lg,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - Design.spacing.lg * 2)
                    .clamp(0.0, double.infinity),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(height: 16),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppNeumoSurface(
                        circle: true,
                        width: 112,
                        height: 112,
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
                              errorBuilder: (_, _, _) => Center(
                                child: Icon(
                                  Design.icons.sparkles,
                                  size: Design.spacing.iconXLarge,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: Design.spacing.lg),
                      Text(
                        AppConfig.appName,
                        style: context.typo.headline2.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: Design.spacing.lg),
                      AppNeumoSurface(
                        depth: ENeumoDepth.inset,
                        radius: 999,
                        padding: EdgeInsets.symmetric(
                          horizontal: Design.spacing.md,
                          vertical: Design.spacing.sm,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppLoading(
                              type: LoadingType.dots,
                              size: LoadingSize.small,
                              color: colors.primary,
                            ),
                            SizedBox(width: Design.spacing.sm),
                            Text(
                              AppLocales.common.startingUp.tr,
                              style: context.typo.caption.copyWith(
                                color: colors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const _DelayedVpnHint(delay: vpnHintDelay),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DelayedVpnHint extends StatefulWidget {
  const _DelayedVpnHint({required this.delay});

  final Duration delay;

  @override
  State<_DelayedVpnHint> createState() => _DelayedVpnHintState();
}

class _DelayedVpnHintState extends State<_DelayedVpnHint> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) {
        setState(() => _visible = true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return ConstrainedBox(
      // Reserve bottom height so the centered mascot and loader never jump
      // vertically when the delayed notice appears.
      constraints: const BoxConstraints(minHeight: 60),
      child: AnimatedSwitcher(
        duration: reducedMotion
            ? Duration.zero
            : const Duration(milliseconds: 240),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(animation),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.12),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
        ),
        child: _visible
            ? AppNeumoSurface(
                key: const ValueKey('vpn_hint_visible'),
                soft: true,
                radius: Design.spacing.radiusLarge,
                padding: EdgeInsets.symmetric(
                  horizontal: Design.spacing.md,
                  vertical: Design.spacing.sm + 4,
                ),
                color: colors.neumoTinted,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(
                        Design.icons.info,
                        size: 16,
                        color: colors.primary,
                      ),
                    ),
                    SizedBox(width: Design.spacing.sm),
                    Expanded(
                      child: Text(
                        AppLocales.common.vpnHint.tr,
                        style: context.typo.caption.copyWith(
                          color: colors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : const SizedBox(
                key: ValueKey('vpn_hint_hidden'),
                width: double.infinity,
              ),
      ),
    );
  }
}
