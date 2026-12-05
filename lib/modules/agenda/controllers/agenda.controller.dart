// lib/modules/agenda/controllers/agenda.controller.dart
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../../home/data/models/models.dart';
import '../../home/services/home.service.dart';

/// Full meetings agenda: day-grouped upcoming events (Google Calendar) and
/// recorded meeting atoms (the app's own atoms).
class AgendaController extends GetxController {
  late final HomeService _home;

  final RxString mode = 'upcoming'.obs;
  final RxList<Map<String, dynamic>> upcoming = <Map<String, dynamic>>[].obs;
  final RxList<AtomModel> past = <AtomModel>[].obs;
  final RxBool calendarConnected = false.obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    _home = Get.find<HomeService>();
    load();
  }

  void setMode(String value) => mode.value = value;

  Future<void> load() async {
    isLoading.value = true;
    try {
      await Future.wait([_loadPast(), _loadUpcoming()]);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadPast() async {
    try {
      final result = await _home.getAtoms(
        page: 1,
        limit: 30,
        source: 'meeting',
      );
      if (result.success) past.assignAll(result.records);
    } catch (error) {
      debugPrint('📅 [AgendaController] past error: $error');
    }
  }

  Future<void> _loadUpcoming() async {
    final api = Get.isRegistered<GoogleCalendarApiService>()
        ? Get.find<GoogleCalendarApiService>()
        : null;
    if (api == null) return;
    try {
      await api.refreshStatus();
      calendarConnected.value = api.connected.value;
      if (!api.connected.value) {
        upcoming.clear();
        return;
      }
      final now = DateTime.now();
      final result = await api.events(
        from: now.subtract(const Duration(hours: 1)),
        to: now.add(const Duration(days: 30)),
      );
      if (result.success && result.data != null) {
        upcoming.assignAll(result.data!);
      }
    } catch (error) {
      debugPrint('📅 [AgendaController] upcoming error: $error');
    }
  }
}
