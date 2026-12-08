import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/routes/server.routes.dart';
import '../../../services/api.service.dart';
import '../../../services/device_calendar.service.dart';
import '../../../services/storage.service.dart';
import '../../../services/meeting_reminder.service.dart';
import '../../agenda/controllers/agenda.controller.dart';
import '../../home/controllers/home.controller.dart';
import '../../../locales/app_translations.dart';
import 'package:atomicos_mobile/constants/constants.dart';

/// Theme + locale + notification preferences settings.
class SettingController extends GetxController {
  final StorageService _storage = Get.find();
  final MeetingReminderService _reminders = Get.find();

  // ===== OBSERVABLES =====
  var isDarkMode = false.obs; // true = dark, false = light
  var localeCode = 'en_US'.obs; // e.g. 'en_US', 'es_ES', 'my_MM'
  var appVersion = ''.obs; // e.g. '1.0.0'
  var meetingAlertsEnabled = true.obs; // Meeting alerts on/off
  var meetingAlertLeadMinutes = 30.obs; // minutes before the meeting
  var deviceCalendarConnected = false.obs; // native calendar permission granted

  // ===== THEME MODE =====
  ThemeMode get themeMode =>
      isDarkMode.value ? ThemeMode.dark : ThemeMode.light;

  IconData get themeIcon =>
      isDarkMode.value ? Design.icons.darkMode : Design.icons.lightMode;

  String get themeLabel => isDarkMode.value
      ? AppLocales.setting.themeDark.tr
      : AppLocales.setting.themeLight.tr;

  // ===== LOCALE =====
  Locale get locale {
    final parts = localeCode.value.split('_');
    return Locale(parts[0], parts.length > 1 ? parts[1] : '');
  }

  String get currentLanguageName =>
      AppTranslations.supportedLocales[localeCode.value] ?? 'English';

  List<MapEntry<String, String>> get supportedLocales =>
      AppTranslations.supportedLocales.entries.toList();

  // ===== INIT =====
  @override
  void onInit() {
    super.onInit();
    Get.addTranslations(AppTranslations().keys);
    final savedTheme = _storage.getThemeName();
    isDarkMode.value = savedTheme == EThemePreference.dark.name;
    localeCode.value = _storage.getLocaleCode() ?? 'en_US';
    Get.locale ??= locale;
    meetingAlertsEnabled.value = _storage.getMeetingAlertsEnabled();
    meetingAlertLeadMinutes.value = _storage.getMeetingAlertLeadMinutes();
    _loadAppVersion();
    unawaited(_refreshDeviceCalendarPermission());
    unawaited(syncPreferencesFromServer());
  }

  Future<void> _refreshDeviceCalendarPermission() async {
    if (!Get.isRegistered<DeviceCalendarService>()) return;
    final device = Get.find<DeviceCalendarService>();
    if (!device.isSupported) return;
    deviceCalendarConnected.value = await device.hasPermissions();
  }

  /// Applies server preference values locally and re-arms meeting alerts.
  void applyPreferences(Map<String, dynamic>? prefs) {
    if (prefs == null) return;
    var changed = false;
    final alerts = prefs['alerts_enabled'];
    if (alerts is bool && meetingAlertsEnabled.value != alerts) {
      meetingAlertsEnabled.value = alerts;
      _storage.setMeetingAlertsEnabled(alerts);
      changed = true;
    }
    final leadRaw = prefs['alert_lead_minutes'];
    final lead = leadRaw is num
        ? leadRaw.toInt()
        : int.tryParse(leadRaw?.toString() ?? '');
    if (lead != null &&
        meetingAlertLeadOptions.contains(lead) &&
        meetingAlertLeadMinutes.value != lead) {
      meetingAlertLeadMinutes.value = lead;
      _storage.setMeetingAlertLeadMinutes(lead);
      changed = true;
    }
    if (changed) {
      _reminders.refresh();
    }
  }

  /// Hydrates `User::Preferences` (`alerts_enabled`, `alert_lead_minutes`) from
  /// Core (`GET /v1/settings/preferences`) when authenticated.
  Future<void> syncPreferencesFromServer() async {
    if (!Get.isRegistered<ApiService>()) return;
    final token = _storage.getToken();
    if (token == null || token.isEmpty) return;

    try {
      final response = await Get.find<ApiService>().get(
        ServerRoutes.settingsPreferences,
        showLoading: false,
      );
      if (response.statusCode == 200 && response.body is Map) {
        final payload = response.body['data'];
        if (payload is Map) {
          applyPreferences(Map<String, dynamic>.from(payload));
        }
      }
    } catch (error) {
      debugPrint('⚙️ [SettingController] preferences sync failed: $error');
    }
  }

  // ===== APP VERSION =====
  void _loadAppVersion() {
    appVersion.value = AppInfo.version;
  }

  // ===== THEME METHODS =====
  void toggleTheme() {
    isDarkMode.value = !isDarkMode.value;
    _storage.setThemeName(
      isDarkMode.value
          ? EThemePreference.dark.name
          : EThemePreference.light.name,
    );
    Get.changeThemeMode(themeMode);
    update();
  }

  void setDarkMode(bool isDark) {
    isDarkMode.value = isDark;
    _storage.setThemeName(
      isDark ? EThemePreference.dark.name : EThemePreference.light.name,
    );
    Get.changeThemeMode(themeMode);
  }

  // ===== LOCALE METHODS =====
  void setLocale(String code) {
    localeCode.value = code;
    _storage.setLocaleCode(code);
    Get.updateLocale(locale);
    update();
  }

  void changeLocale(String code) => setLocale(code);

  void cycleLocale() {
    final keys = AppTranslations.supportedLocales.keys.toList();
    final currentIndex = keys.indexOf(localeCode.value);
    final nextIndex = (currentIndex + 1) % keys.length;
    setLocale(keys[nextIndex]);
  }

  // ===== CONVENIENCE =====
  bool isLocale(String code) => localeCode.value == code;

  // ===== RESET =====
  void resetToDefaults() {
    isDarkMode.value = Get.isDarkMode;
    _storage.setThemeName(
      isDarkMode.value
          ? EThemePreference.dark.name
          : EThemePreference.light.name,
    );
    Get.changeThemeMode(themeMode);
    setLocale('en_US');
  }

  // ===== DEVICE CALENDAR =====
  Future<void> connectDeviceCalendar() async {
    if (!Get.isRegistered<DeviceCalendarService>()) return;
    final device = Get.find<DeviceCalendarService>();
    final granted = await device.requestPermissions();
    deviceCalendarConnected.value = granted;
    if (granted) {
      await _reminders.refresh();
      if (Get.isRegistered<HomeController>()) {
        unawaited(Get.find<HomeController>().loadMeetings());
      }
      if (Get.isRegistered<AgendaController>()) {
        unawaited(Get.find<AgendaController>().load());
      }
      final count = _reminders.armedCount;
      AppSnackbar.success(
        count > 0
            ? AppLocales.calendar.connectDone.trParams({'count': '$count'})
            : AppLocales.calendar.connectedSub.tr,
      );
    } else {
      AppSnackbar.error(AppLocales.calendar.permissionDenied.tr);
    }
  }

  Future<void> openDeviceCalendarApp() async {
    if (!Get.isRegistered<DeviceCalendarService>()) return;
    await Get.find<DeviceCalendarService>().openCalendarApp();
  }

  // ===== MEETING ALERTS =====
  /// How early a meeting alert can fire, in minutes before the start.
  static const meetingAlertLeadOptions = <int>[5, 10, 15, 30, 60];

  /// Meeting alert on/off - persisted, re-arms native local alerts, and syncs
  /// to Core (`PUT /v1/settings/preferences`) when authenticated.
  void setMeetingAlertsEnabled(bool enabled) {
    meetingAlertsEnabled.value = enabled;
    _storage.setMeetingAlertsEnabled(enabled);
    _reminders.refresh();
    unawaited(_syncPreferencesToCore({'alerts_enabled': enabled}));
  }

  /// How early meeting alerts fire - persisted, re-armed immediately, and
  /// synced to Core (`PUT /v1/settings/preferences`) when authenticated.
  void setMeetingAlertLeadMinutes(int minutes) {
    meetingAlertLeadMinutes.value = minutes;
    _storage.setMeetingAlertLeadMinutes(minutes);
    _reminders.refresh();
    unawaited(_syncPreferencesToCore({'alert_lead_minutes': minutes}));
  }

  Future<void> _syncPreferencesToCore(Map<String, dynamic> body) async {
    if (!Get.isRegistered<ApiService>()) return;
    final token = _storage.getToken();
    if (token == null || token.isEmpty) return;
    try {
      await Get.find<ApiService>().put(
        ServerRoutes.settingsPreferences,
        body,
        showLoading: false,
      );
    } catch (error) {
      debugPrint('⚙️ [SettingController] update preferences failed: $error');
    }
  }
}
