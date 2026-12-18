// lib/modules/agenda/controllers/agenda.controller.dart
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/services/services.dart';

import 'package:atomicos_mobile/modules/setting/setting.dart';
import '../../auth/auth.dart';
import '../../home/controllers/home.controller.dart';
import '../../home/data/models/models.dart';
import '../../home/services/home.service.dart';
import '../../home/widgets/meetings_block.dart';

class PersonMeetingsGroup {
  const PersonMeetingsGroup({
    required this.name,
    required this.normalizedKey,
    required this.meetings,
    this.contactId,
    this.email,
    this.avatarUrl,
    this.lastMetAt,
    this.isAtomicUser = false,
    this.hasVoiceProfile = false,
  });

  final String name;
  final String normalizedKey;
  final List<AtomModel> meetings;
  final String? contactId;
  final String? email;
  final String? avatarUrl;
  final DateTime? lastMetAt;
  final bool isAtomicUser;
  final bool hasVoiceProfile;
}

/// Full meetings & knowledge agenda: Calendar Timeline | People | Reminders.
class AgendaController extends GetxController with WidgetsBindingObserver {
  AgendaController({this.initialTab, this.initialContactId});

  static AgendaController? active;
  AgendaController? _previousActive;

  final String? initialTab;
  final String? initialContactId;
  late final HomeService _home;

  final RxString activeTab = 'timeline'.obs; // 'timeline' | 'people' | 'reminders'
  final RxString mode = 'upcoming'.obs;
  final RxList<Map<String, dynamic>> upcoming = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> pastCalendar =
      <Map<String, dynamic>>[].obs;
  final RxList<AtomModel> previous = <AtomModel>[].obs;
  final RxBool calendarConnected = false.obs;
  final RxBool isLoading = false.obs;

  // Calendar timeline filter
  final Rx<DateTime> focusedWeekStart = _mondayOf(DateTime.now()).obs;
  final Rxn<DateTime> selectedDate = Rxn<DateTime>();

  // People lens
  final RxnString expandedPerson = RxnString();
  String _initialContactId = '';

  // Centralized reminders lens
  final RxList<Map<String, dynamic>> reminders = <Map<String, dynamic>>[].obs;
  final RxBool isLoadingReminders = false.obs;
  final RxBool showCompletedReminders = false.obs;
  final RxnString togglingReminderKey = RxnString();

  static DateTime _mondayOf(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  static String dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static bool isEventStillUpcoming(Map<String, dynamic> event, DateTime now) {
    if (event['all_day'] == true) {
      final today = DateTime(now.year, now.month, now.day);
      final end = parseMeetingTime(event['end']) ?? parseMeetingTime(event['start']);
      if (end == null) return false;
      final endDay = DateTime(end.year, end.month, end.day);
      return !endDay.isBefore(today);
    }
    final end = parseMeetingTime(event['end']) ?? parseMeetingTime(event['start']);
    return end != null && end.isAfter(now);
  }

  @override
  void onInit() {
    super.onInit();
    _previousActive = active;
    active = this;
    WidgetsBinding.instance.addObserver(this);
    _home = Get.find<HomeService>();
    final args = Get.arguments;
    final rawTab = initialTab?.trim().isNotEmpty == true
        ? initialTab!.trim()
        : (args is Map && args['tab'] != null ? args['tab'].toString() : '');
    if (rawTab == 'timeline' || rawTab == 'people' || rawTab == 'reminders') {
      activeTab.value = rawTab;
    }
    if (initialContactId?.trim().isNotEmpty == true) {
      _initialContactId = initialContactId!.trim();
    } else if (args is Map && args['contact_id'] != null) {
      _initialContactId = args['contact_id'].toString().trim();
    }
    load();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    if (active == this) {
      active = (_previousActive != null && !_previousActive!.isClosed)
          ? _previousActive
          : null;
    }
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !isClosed) {
      unawaited(refreshUpcomingMeetings());
    }
  }

  void setActiveTab(String value) {
    activeTab.value = value;
  }

  void setMode(String value) => mode.value = value;

  bool get isShowingAll => selectedDate.value == null;

  void toggleShowAll() => isShowingAll ? selectToday() : showAllDates();

  void selectDate(DateTime? date) {
    if (date == null) {
      selectedDate.value = null;
      return;
    }
    selectedDate.value = DateTime(date.year, date.month, date.day);
  }

  void jumpToDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    focusedWeekStart.value = _mondayOf(normalized);
    selectedDate.value = normalized;
    activeTab.value = 'timeline';
  }

  void shiftWeek(int deltaWeeks) {
    focusedWeekStart.value = focusedWeekStart.value.add(
      Duration(days: deltaWeeks * 7),
    );
  }

  void goToTodayWeek() {
    final now = DateTime.now();
    focusedWeekStart.value = _mondayOf(now);
    selectedDate.value = DateTime(now.year, now.month, now.day);
  }

  /// Selects Today in the current week and filters timeline items to today.
  void selectToday() => goToTodayWeek();

  /// Clears date filtering so the timeline displays all upcoming & past meetings.
  void showAllDates() {
    selectedDate.value = null;
  }

  Set<String> get activeDateKeys {
    final keys = <String>{};
    for (final event in upcoming) {
      final dt = parseMeetingTime(event['start']);
      if (dt != null) keys.add(dateKey(dt));
    }
    for (final event in pastCalendar) {
      final dt = parseMeetingTime(event['start']);
      if (dt != null) keys.add(dateKey(dt));
    }
    for (final atom in previous) {
      final dt =
          parseMeetingTime(atom.meetingStartedAt) ??
          DateTime.tryParse(atom.createdAt)?.toLocal();
      if (dt != null) keys.add(dateKey(dt));
    }
    return keys;
  }

  List<Map<String, dynamic>> get filteredUpcoming {
    final now = DateTime.now();
    final target = selectedDate.value;
    final key = target == null ? null : dateKey(target);
    return upcoming
        .where((event) {
          if (!isEventStillUpcoming(event, now)) return false;
          if (key == null) return true;
          final dt = parseMeetingTime(event['start']);
          return dt != null && dateKey(dt) == key;
        })
        .toList(growable: false);
  }

  List<Map<String, dynamic>> get filteredPastCalendar {
    final now = DateTime.now();
    final target = selectedDate.value;
    final key = target == null ? null : dateKey(target);
    final combined = <Map<String, dynamic>>[
      ...pastCalendar,
      ...upcoming.where((event) => !isEventStillUpcoming(event, now)),
    ];
    final recorded = filteredPrevious;
    final seenIds = <String>{};

    return combined
        .where((event) {
          final id = event['id']?.toString() ?? '';
          final start = parseMeetingTime(event['start']);
          final dedupKey = id.isNotEmpty
              ? '$id|${start?.millisecondsSinceEpoch ?? 0}'
              : '${event['title']}|${start?.millisecondsSinceEpoch ?? 0}';
          if (!seenIds.add(dedupKey)) return false;
          if (key != null && (start == null || dateKey(start) != key)) {
            return false;
          }
          final cleanTitle =
              (event['title']?.toString() ?? '').trim().toLowerCase();
          if (cleanTitle.isEmpty) return false;
          final alreadyRecorded = recorded.any((atom) {
            if (atom.title.trim().toLowerCase() != cleanTitle) return false;
            final atomTime =
                parseMeetingTime(atom.meetingStartedAt) ??
                DateTime.tryParse(atom.createdAt)?.toLocal();
            if (atomTime == null || start == null) return true;
            return atomTime.difference(start).inMinutes.abs() <= 45;
          });
          return !alreadyRecorded;
        })
        .toList(growable: false);
  }

  List<AtomModel> get filteredPrevious {
    final target = selectedDate.value;
    if (target == null) return previous;
    final key = dateKey(target);
    return previous
        .where((atom) {
          final dt =
              parseMeetingTime(atom.meetingStartedAt) ??
              DateTime.tryParse(atom.createdAt)?.toLocal();
          return dt != null && dateKey(dt) == key;
        })
        .toList(growable: false);
  }

  List<PersonMeetingsGroup> get peopleGroups {
    final byKey = <String, List<AtomModel>>{};
    final contactIds = <String, String>{};
    final displayNames = <String, String>{};
    final emails = <String, String>{};
    final avatars = <String, String>{};
    final linkedFlags = <String, bool>{};
    final voiceFlags = <String, bool>{};

    final owner = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>().currentUser.value
        : null;
    final ownerEmail = owner?.email.trim().toLowerCase() ?? '';
    final ownerName = owner?.name?.trim().toLowerCase() ?? '';

    bool isOwnerIdentity({String? email, String? name}) {
      final cleanEmail = (email ?? '').trim().toLowerCase();
      if (ownerEmail.isNotEmpty && cleanEmail == ownerEmail) return true;
      final cleanName = (name ?? '').trim().toLowerCase();
      if (ownerName.isNotEmpty && cleanName == ownerName) return true;
      return false;
    }

    for (final atom in previous) {
      if (atom.contacts.isNotEmpty) {
        for (final contact in atom.contacts) {
          final key = contact.identityKey;
          if (key.isEmpty) continue;
          if (isOwnerIdentity(email: contact.email, name: contact.displayName)) {
            continue;
          }
          displayNames.putIfAbsent(key, () => contact.displayName);
          if (contact.id.isNotEmpty) {
            contactIds.putIfAbsent(key, () => contact.id);
          }
          if (contact.email.isNotEmpty) {
            emails.putIfAbsent(key, () => contact.email);
          }
          final avatar = contact.avatarUrl?.trim();
          if (avatar != null && avatar.isNotEmpty) {
            avatars.putIfAbsent(key, () => avatar);
          }
          if (contact.isLinked) linkedFlags[key] = true;
          if (contact.hasVoiceProfile) voiceFlags[key] = true;

          final bucket = byKey.putIfAbsent(key, () => <AtomModel>[]);
          if (!bucket.any((existing) => existing.id == atom.id)) {
            bucket.add(atom);
          }
        }
        continue;
      }

      for (final rawName in atom.peopleNames) {
        if (AtomModel.isPlaceholderSpeaker(rawName)) continue;
        if (isOwnerIdentity(name: rawName)) continue;
        final key = rawName.toLowerCase();
        displayNames.putIfAbsent(key, () => rawName);
        final bucket = byKey.putIfAbsent(key, () => <AtomModel>[]);
        if (!bucket.any((existing) => existing.id == atom.id)) {
          bucket.add(atom);
        }
      }
    }

    final groups = <PersonMeetingsGroup>[];
    byKey.forEach((key, atoms) {
      DateTime? latest;
      for (final atom in atoms) {
        final dt =
            parseMeetingTime(atom.meetingStartedAt) ??
            DateTime.tryParse(atom.createdAt)?.toLocal();
        if (dt != null && (latest == null || dt.isAfter(latest))) {
          latest = dt;
        }
      }
      groups.add(
        PersonMeetingsGroup(
          name: displayNames[key] ?? key,
          normalizedKey: key,
          meetings: atoms,
          contactId: contactIds[key],
          email: emails[key],
          avatarUrl: avatars[key],
          lastMetAt: latest,
          isAtomicUser: linkedFlags[key] == true,
          hasVoiceProfile: voiceFlags[key] == true,
        ),
      );
    });

    groups.sort((a, b) {
      final countCmp = b.meetings.length.compareTo(a.meetings.length);
      if (countCmp != 0) return countCmp;
      final aMs = a.lastMetAt?.millisecondsSinceEpoch ?? 0;
      final bMs = b.lastMetAt?.millisecondsSinceEpoch ?? 0;
      return bMs.compareTo(aMs);
    });
    return groups;
  }

  void togglePersonExpanded(String key) {
    expandedPerson.value = expandedPerson.value == key ? null : key;
  }

  int get activeRemindersCount =>
      reminders.where((r) => r[AtomKeys.completed] != true).length;

  int get completedRemindersCount =>
      reminders.where((r) => r[AtomKeys.completed] == true).length;

  List<Map<String, dynamic>> get visibleReminders {
    final wantCompleted = showCompletedReminders.value;
    return reminders
        .where((r) => (r[AtomKeys.completed] == true) == wantCompleted)
        .toList(growable: false);
  }

  Future<void> connectDeviceCalendar() async {
    await connectDeviceCalendarFlow();
  }

  /// Refreshes only the upcoming device-calendar slice without hitting remote APIs.
  Future<void> refreshUpcomingMeetings() => _loadUpcoming();

  Future<void> load() async {
    isLoading.value = true;
    try {
      await Future.wait([
        _loadPrevious(),
        _loadUpcoming(),
        loadReminders(),
      ]);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadReminders() async {
    isLoadingReminders.value = true;
    try {
      final result = await _home.getReminders(
        status: AtomReminderStatuses.confirmed,
      );
      if (result.success && result.data != null) {
        reminders.assignAll(result.data!);
      }
    } catch (error) {
      debugPrint('⏰ [AgendaController] loadReminders error: $error');
    } finally {
      isLoadingReminders.value = false;
    }
  }

  Future<void> toggleReminder(
    String atomId,
    String reminderId,
    bool completed,
  ) async {
    final opKey = '$atomId:$reminderId';
    if (togglingReminderKey.value != null) return;
    final idx = reminders.indexWhere(
      (r) =>
          r[AtomKeys.atomId]?.toString() == atomId &&
          r[ApiKeys.id]?.toString() == reminderId,
    );
    if (idx < 0) return;

    final previousItem = Map<String, dynamic>.from(reminders[idx]);
    // In-place optimistic mutation per Client Law M10.
    reminders[idx] = {...previousItem, AtomKeys.completed: completed};
    togglingReminderKey.value = opKey;

    try {
      final result = await _home.toggleReminder(
        atomId: atomId,
        reminderId: reminderId,
        completed: completed,
      );
      if (result.success) {
        if (result.data != null) {
          await _syncCalendarAfterReminderMutation(result.data!);
        }
      } else {
        reminders[idx] = previousItem;
        AppSnackbar.error(
          result.message.isNotEmpty
              ? result.message
              : AppLocales.user.updateFailed.tr,
        );
      }
    } catch (_) {
      reminders[idx] = previousItem;
      AppSnackbar.error(AppLocales.user.updateFailed.tr);
    } finally {
      togglingReminderKey.value = null;
    }
  }

  Future<bool> editReminder({
    required String atomId,
    required String reminderId,
    required String title,
    DateTime? dueAtLocal,
  }) async {
    final cleanTitle = title.trim();
    if (atomId.isEmpty || reminderId.isEmpty || cleanTitle.isEmpty) {
      return false;
    }
    final existing = reminders.firstWhereOrNull(
      (r) =>
          r[AtomKeys.atomId]?.toString() == atomId &&
          r[ApiKeys.id]?.toString() == reminderId,
    );
    if (existing != null && existing[AtomKeys.completed] == true) {
      return false;
    }
    final dueUtc = dueAtLocal != null ? AppDateTime.toUtcIso(dueAtLocal) : null;

    try {
      final result = await _home.updateReminder(
        atomId: atomId,
        reminderId: reminderId,
        status: AtomReminderStatuses.confirmed,
        title: cleanTitle,
        dueAtUtc: dueUtc,
      );
      if (result.success) {
        final idx = reminders.indexWhere(
          (r) =>
              r[AtomKeys.atomId]?.toString() == atomId &&
              r[ApiKeys.id]?.toString() == reminderId,
        );
        if (idx >= 0) {
          reminders[idx] = {
            ...reminders[idx],
            AtomKeys.title: cleanTitle,
            AtomKeys.dueAt: ?dueUtc,
          };
        }
        if (result.data != null) {
          await _syncCalendarAfterReminderMutation(result.data!);
        }
        AppSnackbar.success(AppLocales.atom.remindersConfirmed.tr);
        return true;
      }
      AppSnackbar.error(
        result.message.isNotEmpty
            ? result.message
            : AppLocales.user.updateFailed.tr,
      );
    } catch (_) {
      AppSnackbar.error(AppLocales.user.updateFailed.tr);
    }
    return false;
  }

  Future<void> dismissReminder(String atomId, String reminderId) async {
    if (atomId.isEmpty || reminderId.isEmpty) return;

    try {
      final result = await _home.updateReminder(
        atomId: atomId,
        reminderId: reminderId,
        status: AtomReminderStatuses.dismissed,
      );
      if (result.success) {
        // In-place removal per Client Law M10.
        reminders.removeWhere(
          (r) =>
              r[AtomKeys.atomId]?.toString() == atomId &&
              r[ApiKeys.id]?.toString() == reminderId,
        );
        if (Get.isRegistered<DeviceCalendarService>()) {
          await Get.find<DeviceCalendarService>().removeReminderEvent(
            atomId,
            reminderId,
          );
        }
        if (result.data != null) {
          syncAtomLocal(result.data!);
        }
        _notifyExternalSchedules();
        AppSnackbar.success(AppLocales.atom.remindersDismissed.tr);
      } else {
        AppSnackbar.error(
          result.message.isNotEmpty
              ? result.message
              : AppLocales.user.updateFailed.tr,
        );
      }
    } catch (_) {
      AppSnackbar.error(AppLocales.user.updateFailed.tr);
    }
  }

  Future<void> _loadPrevious() async {
    try {
      final result = await _home.getAtoms(
        page: 1,
        limit: 100,
      );
      if (result.success) {
        previous.assignAll(result.records);
        if (_initialContactId.isNotEmpty) {
          final match = peopleGroups.firstWhereOrNull(
            (g) => g.contactId == _initialContactId,
          );
          if (match != null) {
            expandedPerson.value = match.normalizedKey;
          }
          _initialContactId = '';
        }
      }
    } catch (error) {
      debugPrint('📅 [AgendaController] previous error: $error');
    }
  }

  Future<void> _loadUpcoming() async {
    final device = Get.isRegistered<DeviceCalendarService>()
        ? Get.find<DeviceCalendarService>()
        : null;
    if (device == null || !device.isSupported) {
      calendarConnected.value = false;
      upcoming.clear();
      pastCalendar.clear();
      return;
    }
    try {
      final connected = await device.isConnected();
      calendarConnected.value = connected;
      if (!connected) {
        upcoming.clear();
        pastCalendar.clear();
        return;
      }
      unawaited(device.startWatching());
      final now = DateTime.now();
      final events = await device.upcomingEvents(
        horizon: const Duration(days: 30),
        windowStart: DateTime(now.year, now.month, now.day),
        includeAllDay: true,
      );
      final stillUpcoming = <Map<String, dynamic>>[];
      final endedEvents = <Map<String, dynamic>>[];
      for (final m in events) {
        final payload = <String, dynamic>{
          'id': m.eventId,
          'title': m.title,
          'start': m.start.toIso8601String(),
          'end': m.end.toIso8601String(),
          'all_day': m.allDay,
          'contacts': m.contacts
              .map((c) => c.toApiJson())
              .toList(growable: false),
        };
        if (isEventStillUpcoming(payload, now)) {
          stillUpcoming.add(payload);
        } else {
          endedEvents.add(payload);
        }
      }
      upcoming.assignAll(stillUpcoming);
      pastCalendar.assignAll(endedEvents.reversed.toList(growable: false));
    } catch (error) {
      debugPrint('📅 [AgendaController] upcoming error: $error');
    }
  }

  /// Syncs an updated atom into Agenda's in-memory meeting and reminder lists.
  void syncAtomLocal(AtomModel updated) {
    final prevIdx = previous.indexWhere((a) => a.id == updated.id);
    if (prevIdx >= 0) {
      previous[prevIdx] = updated;
    }

    if (!updated.metadata.containsKey(AtomKeys.reminders)) return;

    final remaining = reminders
        .where((r) => r[AtomKeys.atomId]?.toString() != updated.id)
        .toList();
    for (final item in updated.confirmedReminders) {
      remaining.add({
        ...item,
        AtomKeys.atomId: updated.id,
        AtomKeys.atomTitle: updated.title,
      });
    }
    reminders.assignAll(remaining);
  }

  /// Removes a deleted atom's meetings and reminders from Agenda in-place.
  void removeAtomLocal(String atomId) {
    previous.removeWhere((a) => a.id == atomId);
    reminders.removeWhere((r) => r[AtomKeys.atomId]?.toString() == atomId);
  }

  Future<void> _syncCalendarAfterReminderMutation(AtomModel updated) async {
    syncAtomLocal(updated);
    if (Get.isRegistered<DeviceCalendarService>()) {
      final device = Get.find<DeviceCalendarService>();
      if (device.isSupported && await device.isConnected()) {
        await device.syncRemindersForAtom(
          atomId: updated.id,
          atomTitle: updated.title,
          reminders: updated.reminders,
          description: AppLocales.calendar.nextMeetingEventDescription.tr,
        );
      }
    }
    _notifyExternalSchedules();
  }

  void _notifyExternalSchedules() {
    unawaited(_loadUpcoming());
    if (Get.isRegistered<HomeController>()) {
      unawaited(Get.find<HomeController>().refreshUpcomingMeetings());
    }
    if (Get.isRegistered<MeetingReminderService>()) {
      unawaited(Get.find<MeetingReminderService>().refresh());
    }
  }
}
