// lib/modules/setting/pages/settings_page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/config/config.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/routes/app.routes.dart';

import '../../auth/auth.dart';
import '../../profile/profile.dart';
import '../setting.dart';

class SettingPage extends GetView<SettingController> {
  const SettingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();

    return AppPage(
      title: AppLocales.setting.settings.tr,
      showBackButton: true,
      showTimeZone: false,
      padding: EdgeInsets.zero,
      child: ShadowSafeScrollClip(
        child: ListView(
          clipBehavior: Clip.none,
          padding: EdgeInsets.fromLTRB(
            Design.spacing.screenPadding,
            Design.spacing.md,
            Design.spacing.screenPadding,
            Design.spacing.xl + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            // 1. Preferences (Theme + Language grouped)
            _buildSectionHeader(context, AppLocales.setting.preferences.tr),
            _buildPreferencesCard(context),

            SizedBox(height: Design.spacing.xl),

            // 2. Integrations - Device Calendar + Meeting Alerts
            _buildSectionHeader(context, AppLocales.setting.integrations.tr),
            _buildDeviceCalendarTile(context),
            SizedBox(height: Design.spacing.sm),
            _buildMeetingAlertsCard(context),

            SizedBox(height: Design.spacing.xl),

            // 3. Workspace & Billing (Molecules + Plans grouped)
            _buildSectionHeader(context, AppLocales.payment.plansPricing.tr),
            _buildWorkspaceCard(context),

            SizedBox(height: Design.spacing.xl),

            // 4. Account
            _buildSectionHeader(context, AppLocales.setting.account.tr),
            _buildAccountTile(context, authController),

            SizedBox(height: Design.spacing.xl),

            // 5. Support & App Info (Feedback + Version grouped)
            _buildSectionHeader(context, AppLocales.setting.appInfo.tr),
            _buildSupportCard(context),
          ],
        ),
      ),
    );
  }

  Widget _buildPreferencesCard(BuildContext context) {
    return AppCard(
      borderRadius: Design.spacing.radiusLarge,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Obx(
            () => AppListTile(
              leading: Icon(controller.themeIcon, color: context.colors.primary),
              title: Text(AppLocales.setting.theme.tr),
              subtitle: Text(controller.themeLabel),
              trailing: AppToggle(
                value: controller.isDarkMode.value,
                onChanged: (_) => controller.toggleTheme(),
                activeColor: context.colors.primary,
              ),
              onTap: controller.toggleTheme,
            ),
          ),
          Divider(
            color: context.colors.divider,
            indent: Design.spacing.lg,
            endIndent: Design.spacing.lg,
          ),
          PopupMenuButton<String>(
            onSelected: controller.changeLocale,
            itemBuilder: (context) => controller.supportedLocales
                .map(
                  (entry) => PopupMenuItem<String>(
                    value: entry.key,
                    child: Obx(
                      () => Row(
                        children: [
                          _buildFlagIcon(context, locale: entry.key),
                          SizedBox(width: Design.spacing.sm),
                          Text(
                            entry.value,
                            style: context.typo.bodyMedium.copyWith(
                              color: controller.isLocale(entry.key)
                                  ? context.colors.primary
                                  : context.colors.textPrimary,
                            ),
                          ),
                          if (controller.isLocale(entry.key))
                            Icon(
                              Design.icons.check,
                              size: Design.spacing.iconSmall,
                              color: context.colors.primary,
                            ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
            child: AbsorbPointer(
              child: AppListTile(
                leading: _buildFlagIcon(context),
                title: Text(AppLocales.setting.language.tr),
                subtitle: Obx(() => Text(controller.currentLanguageName)),
                trailing: Icon(
                  Design.icons.downArrow,
                  color: context.colors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkspaceCard(BuildContext context) {
    return AppCard(
      borderRadius: Design.spacing.radiusLarge,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          AppListTile(
            leading: Icon(Design.icons.category, color: context.colors.primary),
            title: Text(AppLocales.category.manage.tr),
            subtitle: Text(AppLocales.category.manageSub.tr),
            trailing: Icon(
              Design.icons.rightArrow,
              color: context.colors.textSecondary,
            ),
            onTap: AppRoutes.toAdminCategories,
          ),
          Divider(
            color: context.colors.divider,
            indent: Design.spacing.lg,
            endIndent: Design.spacing.lg,
          ),
          AppListTile(
            leading: Icon(
              Design.icons.premium,
              color: context.colors.primary,
            ),
            title: Text(AppLocales.payment.plansPricing.tr),
            subtitle: Text(AppLocales.payment.choosePlanSub.tr),
            trailing: Icon(
              Design.icons.rightArrow,
              color: context.colors.textSecondary,
            ),
            onTap: AppRoutes.toPayment,
          ),
        ],
      ),
    );
  }

  Widget _buildSupportCard(BuildContext context) {
    return AppCard(
      borderRadius: Design.spacing.radiusLarge,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          AppListTile(
            leading: Icon(
              Design.icons.feedback,
              color: context.colors.primary,
            ),
            title: Text(AppLocales.feedback.title.tr),
            subtitle: Text(AppLocales.feedback.description.tr),
            trailing: Icon(
              Design.icons.rightArrow,
              color: context.colors.textSecondary,
            ),
            onTap: () => Get.toNamed(AppRoutes.feedback),
          ),
          Divider(
            color: context.colors.divider,
            indent: Design.spacing.lg,
            endIndent: Design.spacing.lg,
          ),
          AppListTile(
            leading: Icon(Design.icons.info, color: context.colors.textSecondary),
            title: Text(AppConfig.appName),
            subtitle: Obx(() => Text('v${controller.appVersion.value}')),
          ),
        ],
      ),
    );
  }

  /// Device Calendar connect - grants per-account calendar access and manages
  /// synced calendars (plus an Open Calendar App shortcut inside the sheet).
  Widget _buildDeviceCalendarTile(BuildContext context) {
    return Obx(() {
      final connected = controller.deviceCalendarConnected.value;
      final syncedCount = controller.selectedCalendarsCount.value;
      final connectedSubtitle = syncedCount == 1
          ? AppLocales.calendar.syncedSingle.tr
          : (syncedCount > 0
                ? AppLocales.calendar.syncedCount.trParams({
                    'count': '$syncedCount',
                  })
                : AppLocales.calendar.manageCalendars.tr);

      return AppCard(
        borderRadius: Design.spacing.radiusLarge,
        padding: EdgeInsets.zero,
        child: AppListTile(
          leading: Icon(Design.icons.calendar, color: context.colors.primary),
          title: Text(AppLocales.calendar.connectTitle.tr),
          subtitle: Text(
            connected
                ? connectedSubtitle
                : AppLocales.calendar.connectSubtitle.tr,
          ),
          trailing: connected
              ? _buildConnectedBadge(context)
              : Icon(
                  Design.icons.rightArrow,
                  color: context.colors.textSecondary,
                ),
          onTap: () => connected
              ? controller.openCalendarSettings()
              : controller.connectDeviceCalendar(),
        ),
      );
    });
  }

  /// Green status pill shown once device calendar access is granted.
  Widget _buildConnectedBadge(BuildContext context) {
    return AppBadge(
      text: AppLocales.calendar.connected.tr,
      type: EBadgeVariant.success,
    );
  }

  /// Meeting alerts - on/off plus how early the reminder fires.
  Widget _buildMeetingAlertsCard(BuildContext context) {
    return AppCard(
      borderRadius: Design.spacing.radiusLarge,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Obx(
            () => AppListTile(
              leading: Icon(
                Design.icons.bellAlert,
                color: context.colors.primary,
              ),
              title: Text(AppLocales.calendar.alertsTitle.tr),
              subtitle: Text(AppLocales.calendar.alertsSub.tr),
              trailing: AppToggle(
                value: controller.meetingAlertsEnabled.value,
                onChanged: controller.setMeetingAlertsEnabled,
                activeColor: context.colors.primary,
              ),
              onTap: () => controller.setMeetingAlertsEnabled(
                !controller.meetingAlertsEnabled.value,
              ),
            ),
          ),
          Divider(
            color: context.colors.divider,
            indent: Design.spacing.lg,
            endIndent: Design.spacing.lg,
          ),
          PopupMenuButton<int>(
            onSelected: controller.setMeetingAlertLeadMinutes,
            itemBuilder: (context) => SettingController.meetingAlertLeadOptions
                .map(
                  (minutes) => PopupMenuItem<int>(
                    value: minutes,
                    child: Text(
                      AppLocales.calendar.leadMinutes.trParams({
                        'count': '$minutes',
                      }),
                      style: context.typo.bodyMedium.copyWith(
                        color:
                            controller.meetingAlertLeadMinutes.value == minutes
                            ? context.colors.primary
                            : context.colors.textPrimary,
                      ),
                    ),
                  ),
                )
                .toList(),
            child: Obx(
              () => AbsorbPointer(
                child: AppListTile(
                  leading: Icon(
                    Design.icons.clock,
                    color: context.colors.textSecondary,
                  ),
                  title: Text(AppLocales.calendar.alertsLead.tr),
                  subtitle: Text(
                    AppLocales.calendar.leadMinutes.trParams({
                      'count': '${controller.meetingAlertLeadMinutes.value}',
                    }),
                  ),
                  trailing: Icon(
                    Design.icons.downArrow,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: EdgeInsets.only(
        left: Design.spacing.sm,
        bottom: Design.spacing.md,
        top: Design.spacing.md,
      ),
      child: Text(
        title.toUpperCase(),
        style: context.typo.labelMedium.copyWith(
          color: context.colors.textSecondary,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildFlagIcon(BuildContext context, {String? locale}) {
    final String code = locale ?? controller.localeCode.value;
    return Text(
      FlagHelper.getEmoji(code),
      style: context.typo.bodyLarge.copyWith(
        fontSize: Design.spacing.iconLarge,
      ),
    );
  }

  Widget _buildAccountTile(
    BuildContext context,
    AuthController authController,
  ) {
    return AppCard(
      borderRadius: Design.spacing.radiusLarge,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Obx(
            () => AppListTile(
              leading: AppAvatar(
                url: authController.currentUser.value?.photo,
                name:
                    authController.currentUser.value?.name ??
                    authController.currentUser.value?.username ??
                    authController.currentUser.value?.email,
                radius: Design.spacing.avatarRadius / 2,
              ),
              title: Text(
                authController.currentUser.value?.name ??
                    authController.currentUser.value?.username ??
                    AppLocales.setting.account.tr,
              ),
              subtitle: Text(
                authController.currentUser.value?.email ??
                    AppLocales.common.loading.tr,
              ),
              trailing: Icon(
                Design.icons.rightArrow,
                color: context.colors.textSecondary,
              ),
              onTap: AppRoutes.toProfile,
            ),
          ),
          Divider(
            color: context.colors.divider,
            indent: Design.spacing.lg,
            endIndent: Design.spacing.lg,
          ),
          AppListTile(
            leading: Icon(Design.icons.logout, color: context.colors.error),
            title: Text(AppLocales.common.signOut.tr),
            isDestructive: true,
            onTap: () => _showLogoutDialog(context, authController),
          ),
          Divider(
            color: context.colors.divider,
            indent: Design.spacing.lg,
            endIndent: Design.spacing.lg,
          ),
          AppListTile(
            leading: Icon(
              Design.icons.deleteForever,
              color: context.colors.error,
            ),
            title: Text(AppLocales.user.deleteAccount.tr),
            isDestructive: true,
            onTap: () => _showDeleteAccountDialog(context),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog(
    BuildContext context,
    AuthController authController,
  ) async {
    final confirmed = await AppDialog.confirm(
      context: context,
      title: AppLocales.common.signOut.tr,
      message: AppLocales.setting.logoutConfirmation.tr,
      confirmLabel: AppLocales.common.signOut.tr,
      destructive: true,
    );
    if (confirmed) authController.signOut();
  }

  void _showDeleteAccountDialog(BuildContext context) async {
    final confirmed = await AppDialog.confirm(
      context: context,
      title: AppLocales.user.deleteConfirmTitle.tr,
      message: AppLocales.user.deleteConfirmMessage.trParams({
        'email': AppConfig.fromEmail,
      }),
      confirmLabel: AppLocales.user.deleteAccount.tr,
      confirmColor: context.colors.error,
      destructive: true,
    );
    if (confirmed) {
      AppLoading.show();
      try {
        final profileService = Get.find<ProfileService>();
        final res = await profileService.discardCurrentUser();
        if (!res.success) {
          AppSnackbar.error(res.error ?? res.message);
          return;
        }
        AppSnackbar.success(AppLocales.user.deleteSuccess.tr);
        if (Get.isRegistered<AuthController>()) {
          await Get.find<AuthController>().signOut();
        }
      } catch (e, stk) {
        AppSnackbar.error(AppLocales.user.deleteFailed.tr, e: e, stk: stk);
      } finally {
        AppLoading.hide();
      }
    }
  }
}

