// lib/services/google_calendar_api.service.dart
//
// The server-side Google Calendar connection (core's
// /v1/integrations/google_calendar family). This is the REAL Google account
// connection — OAuth consent opens in the browser and the tokens are held by
// the core — so it works even when the device calendar has no Google account
// synced into it (the iOS case where "connect" used to land in Apple
// Calendar).
import 'dart:io';

import 'package:get/get.dart';
import 'package:atomicos_mobile/config/app.config.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/api.service.dart';

class GoogleCalendarApiService extends GetxService {
  late final ApiService _api;

  /// Server-side connection state — mirrors GET /v1/integrations/google_calendar.
  final connected = false.obs;
  final configured = false.obs;
  final email = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _api = Get.find<ApiService>();
  }

  /// Scheme the OAuth callback must bounce back to, per platform/flavor:
  /// iOS registers `atomicos`; Android registers the flavor's scheme.
  static String get returnScheme {
    if (Platform.isIOS) return 'atomicos';
    return AppConfig.appEnv == AppEnvironment.uat ? 'atomicos-uat' : 'atomicos';
  }

  /// GET /v1/integrations/google_calendar
  Future<ApiResponse<Map<String, dynamic>>> status() async {
    final response = await _api.get(
      ServerRoutes.googleCalendar,
      showLoading: false,
    );
    return _api.parseResponse<Map<String, dynamic>>(
      response,
      (data) => Map<String, dynamic>.from(data as Map),
    );
  }

  /// Refreshes [connected]/[configured]/[email] from the server (silent).
  Future<ApiResponse<Map<String, dynamic>>> refreshStatus() async {
    final result = await status();
    final data = result.data;
    if (data != null) {
      connected.value = data['connected'] == true;
      configured.value = data['configured'] == true;
      email.value = data['email']?.toString() ?? '';
    }
    return result;
  }

  /// GET /v1/integrations/google_calendar/authorize — the Google consent URL.
  Future<ApiResponse<String>> authorizeUrl() async {
    final response = await _api.get(
      ServerRoutes.googleCalendarAuthorize,
      query: {'scheme': returnScheme},
      showLoading: false,
    );
    return _api.parseResponse<String>(
      response,
      (data) => data is Map ? data['url']?.toString() ?? '' : '',
    );
  }

  /// GET /v1/integrations/google_calendar/events?from=&to= — upcoming events
  /// from the connected Google account. Payload items: {id, title, start,
  /// end, all_day, link}.
  Future<ApiResponse<List<Map<String, dynamic>>>> events({
    DateTime? from,
    DateTime? to,
  }) async {
    final response = await _api.get(
      ServerRoutes.googleCalendarEvents,
      query: {
        if (from != null) 'from': from.toUtc().toIso8601String(),
        if (to != null) 'to': to.toUtc().toIso8601String(),
      },
      showLoading: false,
    );
    return _api.parseResponse<List<Map<String, dynamic>>>(
      response,
      (data) {
        final list = data is Map ? data['events'] : data;
        return list is List
            ? list
                  .whereType<Map>()
                  .map((entry) => Map<String, dynamic>.from(entry))
                  .toList()
            : <Map<String, dynamic>>[];
      },
    );
  }

  /// DELETE /v1/integrations/google_calendar — revokes + forgets server-side.
  Future<ApiResponse<bool>> disconnectServer() async {
    final response = await _api.delete(
      ServerRoutes.googleCalendar,
      showLoading: false,
    );
    final parsed = _api.parseResponse<bool>(response, (_) => true);
    if (parsed.success) {
      connected.value = false;
      email.value = '';
    }
    return parsed;
  }
}
