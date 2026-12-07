// lib/modules/agenda/controllers/agenda.controller.dart
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../../home/data/models/models.dart';
import '../../home/services/home.service.dart';

/// Full meetings agenda: day-grouped upcoming events (Device Calendar) and
/// recorded meeting atoms (the app's own atoms).
class AgendaController extends GetxController {
  late final HomeService _home;

  final RxString mode = 'upcoming'.obs;
  final RxList<Map<String, dynamic>> upcoming = <Map<String, dynamic>>[].obs;
  final RxList<AtomModel> previous = <AtomModel>[].obs;
  final RxBool calendarConnected = false.obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    _home = Get.find<HomeService>();
    load();
  }

  void setMode(String value) => mode.value = value;

  Future<void> connectDeviceCalendar() async {
    if (!Get.isRegistered<DeviceCalendarService>()) return;
    final device = Get.find<DeviceCalendarService>();
    final granted = await device.requestPermissions();
    calendarConnected.value = granted;
    if (granted) {
      await _loadUpcoming();
      if (Get.isRegistered<MeetingReminderService>()) {
        await Get.find<MeetingReminderService>().refresh();
      }
    } else {
      AppSnackbar.error(AppLocales.calendar.permissionDenied.tr);
    }
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      await Future.wait([_loadPrevious(), _loadUpcoming()]);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadPrevious() async {
    try {
      final result = await _home.getAtoms(
        page: 1,
        limit: 30,
        source: 'meeting',
      );
      if (result.success) previous.assignAll(result.records);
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
      return;
    }
    try {
      final hasPerm = await device.hasPermissions();
      calendarConnected.value = hasPerm;
      if (!hasPerm) {
        upcoming.clear();
        return;
      }
      final events = await device.upcomingEvents(
        horizon: const Duration(days: 30),
      );
      upcoming.assignAll(
        events
            .map(
              (m) => {
                'id': m.eventId,
                'title': m.title,
                'start': m.start.toIso8601String(),
                'end': m.end.toIso8601String(),
                'all_day': m.allDay,
              },
            )
            .toList(),
      );
    } catch (error) {
      debugPrint('📅 [AgendaController] upcoming error: $error');
    }
  }
}
