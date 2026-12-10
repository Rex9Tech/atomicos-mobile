// lib/design/components/app_network_banner.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../locales/app_locales.dart';
import '../../services/network.service.dart';
import '../design.dart';

/// Global overlay banner displaying offline / connectivity restored status.
/// When offline: displays error banner ('Offline mode').
/// When back online: displays green success banner ('Connection is safe and sound') for 3s, then smoothly disappears.
class AppNetworkBanner extends StatelessWidget {
  final Widget child;

  const AppNetworkBanner({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        Obx(() {
          if (!Get.isRegistered<NetworkService>()) {
            return const SizedBox.shrink();
          }

          final network = Get.find<NetworkService>();
          final isVisible = network.isBannerVisible.value;
          final isRestored = network.isRestored.value;
          final statusColor = isRestored
              ? context.colors.success
              : context.colors.error;

          return Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Align(
              alignment: Alignment.topRight,
              child: IgnorePointer(
                ignoring: !isVisible,
                child: AnimatedSlide(
                  duration: Design.timers.medium,
                  curve: Design.timers.easeInOut,
                  offset: isVisible ? Offset.zero : const Offset(0, -1.2),
                  child: AnimatedOpacity(
                    duration: Design.timers.short,
                    opacity: isVisible ? 1.0 : 0.0,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: Design.spacing.xs,
                          left: Design.spacing.md,
                          right: Design.spacing.screenPadding,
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
                              radius: 999,
                              color: Color.alphaBlend(
                                statusColor.withValues(alpha: 0.14),
                                context.colors.neumo,
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: Design.spacing.sm + 4,
                                vertical: Design.spacing.xs + 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppNeumoSurface(
                                    circle: true,
                                    soft: true,
                                    depth: ENeumoDepth.inset,
                                    width: 24,
                                    height: 24,
                                    padding: EdgeInsets.zero,
                                    color: Color.alphaBlend(
                                      statusColor.withValues(alpha: 0.18),
                                      context.colors.neumo,
                                    ),
                                    child: Center(
                                      child: Icon(
                                        isRestored
                                            ? Design.icons.wifi
                                            : Design.icons.wifiOff,
                                        color: statusColor,
                                        size: 13,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: Design.spacing.xs + 2),
                                  Flexible(
                                    child: Text(
                                      isRestored
                                          ? AppLocales
                                                .common
                                                .connectionRestored
                                                .tr
                                          : AppLocales.common.connectionLost.tr,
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
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
