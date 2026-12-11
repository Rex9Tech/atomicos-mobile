// lib/design/components/app_network_banner.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../locales/app_locales.dart';
import '../../services/network.service.dart';
import '../design.dart';

/// Global top status strip displaying offline / connectivity restored state.
///
/// Sits cleanly in a collapsible top slot above [child] inside a safe-area
/// header so it never floats over top-bar pills, bell icons, or page titles.
class AppNetworkBanner extends StatelessWidget {
  final Widget child;

  const AppNetworkBanner({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colors.background,
      child: Obx(() {
        final hasService = Get.isRegistered<NetworkService>();
        final network = hasService ? Get.find<NetworkService>() : null;
        final isVisible = network?.isBannerVisible.value ?? false;
        final isRestored = network?.isRestored.value ?? false;
        final statusColor = isRestored
            ? context.colors.success
            : context.colors.error;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSize(
              duration: Design.timers.medium,
              curve: Design.timers.easeInOut,
              alignment: Alignment.topCenter,
              child: isVisible
                  ? SafeArea(
                      bottom: false,
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            Design.spacing.screenPadding,
                            Design.spacing.xs,
                            Design.spacing.screenPadding,
                            Design.spacing.sm,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: Design.spacing.bannerMaxWidth,
                            ),
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                              elevation: 0,
                              child: AppNeumoSurface(
                                soft: true,
                                radius: 999,
                                color: Color.alphaBlend(
                                  statusColor.withValues(alpha: 0.14),
                                  context.colors.neumo,
                                ),
                                padding: EdgeInsets.symmetric(
                                  horizontal: Design.spacing.md,
                                  vertical: Design.spacing.xs + 2,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AppNeumoSurface(
                                      circle: true,
                                      soft: true,
                                      depth: ENeumoDepth.inset,
                                      width: 22,
                                      height: 22,
                                      padding: EdgeInsets.zero,
                                      color: Color.alphaBlend(
                                        statusColor.withValues(alpha: 0.18),
                                        context.colors.neumo,
                                      ),
                                      child: Icon(
                                        isRestored
                                            ? Design.icons.wifi
                                            : Design.icons.wifiOff,
                                        color: statusColor,
                                        size: 13,
                                      ),
                                    ),
                                    SizedBox(width: Design.spacing.sm),
                                    Flexible(
                                      child: Text(
                                        isRestored
                                            ? AppLocales
                                                  .common
                                                  .connectionRestored
                                                  .tr
                                            : AppLocales
                                                  .common
                                                  .connectionLost
                                                  .tr,
                                        style: context.typo.caption.copyWith(
                                          color: context.colors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                          decoration: TextDecoration.none,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            Expanded(
              child: isVisible
                  ? MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: child,
                    )
                  : child,
            ),
          ],
        );
      }),
    );
  }
}
