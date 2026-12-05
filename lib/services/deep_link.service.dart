// lib/services/deep_link.service.dart
import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/modules/agenda/agenda.dart';
import 'package:atomicos_mobile/modules/auth/auth.dart';
import 'package:atomicos_mobile/modules/home/home.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/google_calendar.service.dart';
import 'package:atomicos_mobile/services/meeting_reminder.service.dart';

class DeepLinkService extends GetxService {
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;

  Future<DeepLinkService> init() async {
    _setupDeepLinkListeners();
    return this;
  }

  void _setupDeepLinkListeners() {
    try {
      // 1. Listen for background & foreground link events
      _linkSubscription = _appLinks.uriLinkStream.listen(
        (uri) {
          debugPrint('🔗 [DeepLinkService] Received deep link: $uri');
          _handleUri(uri);
        },
        onError: (err) {
          debugPrint('❌ [DeepLinkService] Stream error: $err');
        },
      );

      // 2. Check for cold-start initial link
      _appLinks
          .getInitialLink()
          .then((uri) {
            if (uri != null) {
              debugPrint(
                '🔗 [DeepLinkService] Received initial deep link: $uri',
              );
              _handleUri(uri);
            }
          })
          .catchError((err) {
            debugPrint('⚠️ [DeepLinkService] Initial link error: $err');
          });
    } catch (e) {
      debugPrint('⚠️ [DeepLinkService] Platform channel setup error: $e');
    }
  }

  void _handleUri(Uri uri) {
    // Google Calendar OAuth return: `<scheme>://calendar-connected?status=…`
    // (the core's callback bounces the browser back here once the user has
    // approved — or denied — the Google consent).
    if (uri.host == 'calendar-connected') {
      unawaited(_handleCalendarReturn(uri));
      return;
    }

    AppRoutes.handleDeepLink(uri.toString());
  }

  Future<void> _handleCalendarReturn(Uri uri) async {
    final status = uri.queryParameters['status'] ?? 'failed';
    if (!Get.isRegistered<GoogleCalendarService>()) return;

    // Only meaningful when signed in. On a cold start the connection is
    // still stored server-side; the service re-syncs it when needed.
    final auth =
        Get.isRegistered<AuthController>() ? Get.find<AuthController>() : null;
    if (auth == null || !auth.isLoggedIn.value) return;

    final calendar = Get.find<GoogleCalendarService>();
    await calendar.syncServerStatus();

    if (status == 'ok' && calendar.serverConnected.value) {
      final reminders = Get.find<MeetingReminderService>();
      await reminders.refresh();
      if (Get.currentRoute != AppRoutes.home) {
        AppRoutes.toHome();
      }
      if (Get.isRegistered<HomeController>()) {
        unawaited(Get.find<HomeController>().loadMeetings());
      }
      if (Get.isRegistered<AgendaController>()) {
        unawaited(Get.find<AgendaController>().load());
      }
      AppSnackbar.success(
        AppLocales.calendar.connectDone.trParams({
          'count': '${reminders.armedCount}',
        }),
      );
    } else {
      AppSnackbar.error(AppLocales.calendar.connectFailed.tr);
    }
  }

  @override
  void onClose() {
    _linkSubscription?.cancel();
    super.onClose();
  }
}
