// lib/services/storage.service.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../config/config.dart';
import '../constants/constants.dart';
import '../models/user.model.dart';

class StorageService extends GetxService {
  late final GetStorage _box;
  static const String _tokenPrefix = 'enc:v1:';
  static String get _saltSeed =>
      '${AppConfig.appSlug}_mobile_auth_secure_seed_2026';

  // ===== LIFECYCLE =====
  @override
  void onInit() {
    super.onInit();
    _box = GetStorage();
  }

  // ============================================================
  // TOKEN CRYPTO HELPERS
  // ============================================================
  String _encryptToken(String value) {
    if (value.isEmpty) return value;
    final bytes = utf8.encode(value);
    final keyBytes = utf8.encode('${AppConfig.androidAppId}:$_saltSeed');
    final result = Uint8List(bytes.length);
    for (int i = 0; i < bytes.length; i++) {
      result[i] = bytes[i] ^ keyBytes[i % keyBytes.length];
    }
    return '$_tokenPrefix${base64.encode(result)}';
  }

  String _decryptToken(String stored) {
    if (!stored.startsWith(_tokenPrefix)) {
      return stored; // Fallback for legacy unencrypted tokens
    }
    try {
      final raw = base64.decode(stored.substring(_tokenPrefix.length));
      final keyBytes = utf8.encode('${AppConfig.androidAppId}:$_saltSeed');
      final result = Uint8List(raw.length);
      for (int i = 0; i < raw.length; i++) {
        result[i] = raw[i] ^ keyBytes[i % keyBytes.length];
      }
      return utf8.decode(result);
    } catch (_) {
      return stored;
    }
  }

  // ============================================================
  // AUTH SESSION
  // ============================================================
  void setToken(String token) =>
      _box.write(StorageKeys.token, _encryptToken(token));

  String? getToken() {
    final raw = _box.read(StorageKeys.token);
    if (raw == null || raw is! String) return null;
    return _decryptToken(raw);
  }

  void setUserEmail(String email) => _box.write(StorageKeys.userEmail, email);
  String? getUserEmail() => _box.read(StorageKeys.userEmail);

  void setUserData(UserModel user) =>
      _box.write(StorageKeys.user, user.toJson());

  UserModel? getUserData() {
    final data = _box.read(StorageKeys.user);
    if (data == null) return null;
    return UserModel.fromJson(Map<String, dynamic>.from(data));
  }

  /// Clears session data only (keeps theme/locale settings).
  void clearSession() {
    _box.remove(StorageKeys.token);
    _box.remove(StorageKeys.userEmail);
    _box.remove(StorageKeys.user);
    _box.remove(StorageKeys.continueUrl);
    _box.remove(StorageKeys.pendingWelcomeIntro);
    _box.remove(StorageKeys.meetingAlertsEnabled);
    _box.remove(StorageKeys.meetingAlertLeadMinutes);
    clearCalendarConnection();
    _box.remove(StorageKeys.calendarExplicitlyDisconnected);
  }

  // ============================================================
  // CONTINUE ROUTE (Return-After-Auth)
  // ============================================================
  void setContinueRoute(String route) =>
      _box.write(StorageKeys.continueUrl, route);

  String? getContinueRoute() => _box.read(StorageKeys.continueUrl);

  void clearContinueRoute() => _box.remove(StorageKeys.continueUrl);

  String? consumeContinueRoute() {
    final route = getContinueRoute();
    if (route != null) {
      clearContinueRoute();
    }
    return route;
  }

  // ============================================================
  // ROUTE STACK
  // ============================================================
  void saveRouteStack(List<String> routes) {
    _box.write(StorageKeys.routes, routes);
  }

  List<String> getRouteStack() {
    final stack = _box.read(StorageKeys.routes);
    return stack is List ? List<String>.from(stack) : [];
  }

  void clearRouteStack() {
    _box.remove(StorageKeys.routes);
  }

  // ============================================================
  // SETTINGS (Theme & Locale)
  // ============================================================
  void setThemeName(String name) => _box.write(StorageKeys.theme, name);
  String? getThemeName() => _box.read(StorageKeys.theme);

  void setLocaleCode(String code) => _box.write(StorageKeys.locale, code);
  String? getLocaleCode() => _box.read(StorageKeys.locale);

  // ===== LIVE RECORDING LANGUAGE =====
  void setRecordingLanguage(String code) =>
      _box.write(StorageKeys.recordingLanguage, code);
  String? getRecordingLanguage() => _box.read(StorageKeys.recordingLanguage);

  // ===== LIVE CAPTIONS PANEL =====
  void setCaptionsVisible(bool visible) =>
      _box.write(StorageKeys.captionsVisible, visible);

  /// Whether the live caption panel shows on the recording sheet - defaults
  /// to on for anyone who has never toggled it.
  bool getCaptionsVisible() =>
      (_box.read(StorageKeys.captionsVisible) as bool?) ?? false;

  // ===== DEVICE CALENDAR SYNC =====
  void setCalendarTarget(Map<String, dynamic> target) =>
      _box.write(StorageKeys.calendarTarget, target);

  Map<String, dynamic>? getCalendarTarget() {
    final value = _box.read(StorageKeys.calendarTarget);
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

  Map<String, dynamic> getCalendarEventLinks() {
    final value = _box.read(StorageKeys.calendarLinks);
    return value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
  }

  void setCalendarEventLinks(Map<String, dynamic> links) =>
      _box.write(StorageKeys.calendarLinks, links);

  bool getCalendarConnected() =>
      (_box.read(StorageKeys.calendarConnected) as bool?) ?? false;

  void setCalendarConnected(bool connected) =>
      _box.write(StorageKeys.calendarConnected, connected);

  List<String> getCalendarSelectedIds() {
    final value = _box.read(StorageKeys.calendarSelectedIds);
    if (value is! List) return const [];
    return value
        .map((e) => e?.toString().trim() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
  }

  void setCalendarSelectedIds(List<String> ids) => _box.write(
    StorageKeys.calendarSelectedIds,
    ids.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList(),
  );

  String? getCalendarOwnerUserId() {
    final value = _box.read(StorageKeys.calendarOwnerUserId)?.toString().trim();
    return (value != null && value.isNotEmpty) ? value : null;
  }

  void setCalendarOwnerUserId(String? userId) {
    final clean = userId?.trim() ?? '';
    if (clean.isEmpty) {
      _box.remove(StorageKeys.calendarOwnerUserId);
    } else {
      _box.write(StorageKeys.calendarOwnerUserId, clean);
    }
  }

  bool getCalendarAllMode() =>
      (_box.read(StorageKeys.calendarAllMode) as bool?) ?? false;

  void setCalendarAllMode(bool enabled) =>
      _box.write(StorageKeys.calendarAllMode, enabled);

  bool getCalendarExplicitlyDisconnected() =>
      (_box.read(StorageKeys.calendarExplicitlyDisconnected) as bool?) ?? false;

  void setCalendarExplicitlyDisconnected(bool disconnected) =>
      _box.write(StorageKeys.calendarExplicitlyDisconnected, disconnected);

  void clearCalendarConnection() {
    _box.remove(StorageKeys.calendarConnected);
    _box.remove(StorageKeys.calendarSelectedIds);
    _box.remove(StorageKeys.calendarOwnerUserId);
    _box.remove(StorageKeys.calendarAllMode);
    _box.remove(StorageKeys.calendarTarget);
    _box.remove(StorageKeys.calendarLinks);
  }

  // ===== MEETING REMINDERS =====
  Map<String, dynamic> getMeetingReminders() {
    final value = _box.read(StorageKeys.meetingReminders);
    return value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
  }

  void setMeetingReminders(Map<String, dynamic> reminders) =>
      _box.write(StorageKeys.meetingReminders, reminders);

  Map<String, dynamic> getTriggeredOfflineReminders() {
    final value = _box.read(StorageKeys.triggeredOfflineReminders);
    return value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
  }

  void setTriggeredOfflineReminders(Map<String, dynamic> reminders) =>
      _box.write(StorageKeys.triggeredOfflineReminders, reminders);

  /// Meeting alerts: whether reminders fire before meetings at all
  /// (Settings → Meeting alerts; default on).
  bool getMeetingAlertsEnabled() =>
      (_box.read(StorageKeys.meetingAlertsEnabled) as bool?) ?? true;

  void setMeetingAlertsEnabled(bool enabled) =>
      _box.write(StorageKeys.meetingAlertsEnabled, enabled);

  /// How early a meeting alert fires, in minutes before the start
  /// (default 30).
  int getMeetingAlertLeadMinutes() =>
      (_box.read(StorageKeys.meetingAlertLeadMinutes) as int?) ?? 30;

  void setMeetingAlertLeadMinutes(int minutes) =>
      _box.write(StorageKeys.meetingAlertLeadMinutes, minutes);

  /// Upcoming calendar events whose missed-start prompt the user dismissed.
  Set<String> getDismissedMissedMeetings() {
    final value = _box.read(StorageKeys.dismissedMissedMeetings);
    if (value is List) {
      return value.map((e) => e.toString()).toSet();
    }
    return <String>{};
  }

  void dismissMissedMeeting(String eventId) {
    if (eventId.isEmpty) return;
    final current = getDismissedMissedMeetings()..add(eventId);
    // Cap stored history to avoid unbounded growth.
    final trimmed = current.length > 50
        ? current.toList().sublist(current.length - 50)
        : current.toList();
    _box.write(StorageKeys.dismissedMissedMeetings, trimmed);
  }

  /// First-run welcome intro: shown only after a brand-new signup.
  bool getWelcomeIntroSeen() =>
      (_box.read(StorageKeys.welcomeIntroSeen) as bool?) ?? false;

  void setWelcomeIntroSeen(bool seen) =>
      _box.write(StorageKeys.welcomeIntroSeen, seen);

  /// Set true right after a brand-new account finishes signup so Home opens
  /// WelcomeIntroPage once, and skipped for returning account sign-ins.
  bool getPendingWelcomeIntro() =>
      (_box.read(StorageKeys.pendingWelcomeIntro) as bool?) ?? false;

  void setPendingWelcomeIntro(bool pending) =>
      _box.write(StorageKeys.pendingWelcomeIntro, pending);

  dynamic readRaw(String key) => _box.read(key);

  void writeRaw(String key, dynamic value) => _box.write(key, value);

  void removeRaw(String key) => _box.remove(key);

  /// Atoms the user was already asked to allow Device Calendar access for
  /// (the summary mentioned a next meeting) - asked once per atom.
  Map<String, dynamic> getNextMeetingPrompts() {
    final value = _box.read(StorageKeys.nextMeetingPrompts);
    return value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
  }

  void setNextMeetingPrompts(Map<String, dynamic> prompts) =>
      _box.write(StorageKeys.nextMeetingPrompts, prompts);

  // ============================================================
  // APP VERSION FLAGS
  // ============================================================
  void setSkipPremium(bool skip) =>
      _box.write(StorageKeys.skipPremium, skip);

  bool getSkipPremium() => _box.read(StorageKeys.skipPremium) == true;

  // ============================================================
  // AUDIO PLAYBACK SESSION
  // ============================================================
  void saveAudioSession(Map<String, dynamic> session) {
    _box.write(StorageKeys.audioSession, session);
  }

  Map<String, dynamic>? getAudioSession() {
    final data = _box.read(StorageKeys.audioSession);
    if (data is! Map) return null;
    return Map<String, dynamic>.from(data);
  }

  void clearAudioSession() => _box.remove(StorageKeys.audioSession);

  // ============================================================
  // OFFLINE MEDIA DOWNLOADS
  // ============================================================
  Map<String, dynamic>? getMediaDownloadsIndex() {
    final data = _box.read(StorageKeys.mediaDownloads);
    if (data is! Map) return null;
    return Map<String, dynamic>.from(
      data.map((key, value) => MapEntry(key.toString(), value)),
    );
  }

  void saveMediaDownloadsIndex(Map<String, dynamic> index) {
    _box.write(StorageKeys.mediaDownloads, index);
  }

  void clearMediaDownloadsIndex() => _box.remove(StorageKeys.mediaDownloads);

  // ============================================================
  // BACKGROUND MEDIA UPLOADS
  // ============================================================
  Map<String, dynamic>? getMediaUploadsIndex() {
    final data = _box.read(StorageKeys.mediaUploads);
    if (data is! Map) return null;
    return Map<String, dynamic>.from(
      data.map((key, value) => MapEntry(key.toString(), value)),
    );
  }

  void saveMediaUploadsIndex(Map<String, dynamic> index) {
    _box.write(StorageKeys.mediaUploads, index);
  }

  void clearMediaUploadsIndex() => _box.remove(StorageKeys.mediaUploads);

  // ============================================================
  // RECORDING CRASH RECOVERY & OFFLINE QUEUE
  // ============================================================
  Map<String, dynamic>? getActiveRecordingCheckpoint() {
    final data = _box.read(StorageKeys.activeRecordingCheckpoint);
    if (data is! Map) return null;
    return Map<String, dynamic>.from(
      data.map((key, value) => MapEntry(key.toString(), value)),
    );
  }

  void saveActiveRecordingCheckpoint(Map<String, dynamic> checkpoint) {
    _box.write(StorageKeys.activeRecordingCheckpoint, checkpoint);
  }

  void clearActiveRecordingCheckpoint() =>
      _box.remove(StorageKeys.activeRecordingCheckpoint);

  List<Map<String, dynamic>> getPendingRecordings() {
    final raw = _box.read(StorageKeys.pendingRecordings);
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  void savePendingRecordings(List<Map<String, dynamic>> items) {
    _box.write(StorageKeys.pendingRecordings, items);
  }

  // ============================================================
  // UTILITY
  // ============================================================
  void clearAll() {
    final introSeen = getWelcomeIntroSeen();
    _box.erase();
    if (introSeen) setWelcomeIntroSeen(true);
  }
}
