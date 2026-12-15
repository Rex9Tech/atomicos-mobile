// lib/controllers/socket.controller.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/components/components.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/services.dart';
import '../modules/ai/ai.dart';
import '../modules/atom_details/atom_details.dart';
import '../modules/home/home.dart';
import '../modules/molecule/molecule.dart';
import '../modules/auth/auth.dart';
import '../modules/payment/payment.dart';
import '../modules/notification/notification.dart';

/// Single, permanent socket event router.
///
/// Subscribes to [SocketService.stream] once for the lifetime of the app.
/// All snackbar display and per-controller data refresh go here.
/// No other controller should call `socket.stream.listen`.
///
/// To add a new notification type: edit [_showSnackbar] and/or [_dispatch].
/// SpeechLiveChannel events are forwarded to [SpeechService].
class SocketController extends GetxController {
  late final SocketService _socket;
  StreamSubscription<SocketMessage>? _sub;

  @override
  void onInit() {
    super.onInit();
    _socket = Get.find<SocketService>();
    _sub = _socket.stream.listen(_handleEvent);
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  // ============================================================
  // ENTRY POINT
  // ============================================================

  Future<void> _handleEvent(SocketMessage event) async {
    if (event.channel == SpeechKeys.channel ||
        ((event.channel == null || event.channel!.isEmpty) &&
            _isSpeechPayload(event))) {
      _handleSpeechEvent(event);
      return;
    }

    if (event.type != SocketKeys.notification) return;

    final eventType = EWsEventType.fromString(
      event.data?[SocketKeys.type]?.toString() ?? '',
    );
    final message = event.message ?? '';

    debugPrint('🔔 [SocketController] type=$eventType | message="$message"');

    // When IAM roles or access entitlements are revoked or changed, invalidate session so user re-authenticates fresh
    if (eventType == EWsEventType.iamUpdated ||
        eventType == EWsEventType.accessRevoked ||
        eventType == EWsEventType.accessUpdated ||
        eventType == EWsEventType.sessionExpired ||
        eventType == EWsEventType.sessionInvalidated) {
      _showSnackbar(
        event,
        eventType,
        message.isNotEmpty
            ? message
            : 'Your access has changed. Please sign in again.',
      );
      if (Get.isRegistered<AuthController>()) {
        Get.find<AuthController>().handleSessionExpired();
      }
      return;
    }

    await _dispatch(event, eventType);
    _showSnackbar(event, eventType, message);
  }

  void _handleSpeechEvent(SocketMessage event) {
    final eventType = ESpeechEventType.fromString(
      event.data?[SocketKeys.type]?.toString() ?? '',
    );
    debugPrint(
      '🎤 [SocketController] speech=$eventType | message="${event.message}"',
    );

    final speech = Get.isRegistered<SpeechService>() ? Get.find<SpeechService>() : null;
    final willAutoRecover =
        eventType == ESpeechEventType.error &&
        (speech?.shouldAutoRecoverSpeechError ?? false);

    speech?.onSpeechEvent(event, eventType);

    if (eventType == ESpeechEventType.error && !willAutoRecover) {
      final message = event.message ?? '';
      if (message.isNotEmpty) {
        AppSnackbar.error(message);
      }
    }
  }

  bool _isSpeechPayload(SocketMessage event) {
    final dataType = event.data?[SocketKeys.type]?.toString() ?? '';
    return dataType == SpeechKeys.partial ||
        dataType == SpeechKeys.finalPhrase ||
        dataType == SpeechKeys.diarized ||
        dataType == SpeechKeys.error;
  }

  // ============================================================
  // SNACKBAR - single source of truth for all socket toasts
  // ============================================================

  bool _isIntermediateAiEvent(SocketMessage event, EWsEventType eventType) {
    if (eventType != EWsEventType.aiResponseReady) return false;
    final opStatus = event.operationStatus?.toLowerCase();
    return opStatus == NotificationConstants.statusQueued ||
        opStatus == NotificationConstants.statusProcessing;
  }

  bool _isViewedInActiveAiRoom(SocketMessage event) {
    final ai = AiController.active;
    if (Get.currentRoute != AppRoutes.ai || ai == null) return false;
    final roomId = event.data?[AiKeys.roomId]?.toString() ?? '';
    return roomId.isEmpty || roomId == ai.currentRoomId.value;
  }

  @visibleForTesting
  bool shouldSuppressToast(SocketMessage event, EWsEventType eventType) {
    if (event.data?[NotificationKeys.silent] == true) return true;
    if (_isIntermediateAiEvent(event, eventType)) return true;

    if (eventType == EWsEventType.aiResponseReady ||
        eventType == EWsEventType.aiResponseFailed) {
      return _isViewedInActiveAiRoom(event);
    }

    final opStatus = event.operationStatus?.toLowerCase();
    final isFailed = opStatus == NotificationConstants.statusFailed;
    if (isFailed) return false;

    switch (eventType) {
      case EWsEventType.paymentFailed:
      case EWsEventType.assetCompressionFailed:
      case EWsEventType.ttsFailed:
      case EWsEventType.subscriptionCanceled:
      case EWsEventType.iamUpdated:
      case EWsEventType.accessRevoked:
      case EWsEventType.accessUpdated:
      case EWsEventType.sessionExpired:
      case EWsEventType.sessionInvalidated:
      case EWsEventType.signInAlert:
        return false;

      // Internal background pipeline stages are tracked in Notification Bell
      // and status pills without nagging users with popup toasts.
      case EWsEventType.assetCompressing:
      case EWsEventType.assetCompressed:
        return true;

      case EWsEventType.ttsReady:
        final ai = AiController.active;
        if (Get.currentRoute != AppRoutes.ai || ai == null) return false;
        final roomId = event.data?[AiKeys.roomId]?.toString() ?? '';
        return roomId.isEmpty || roomId == ai.currentRoomId.value;

      case EWsEventType.atomUpdated:
      case EWsEventType.assetProcessed:
      case EWsEventType.recordingCompleted:
        final details = AtomDetailsController.active;
        if (Get.currentRoute != AppRoutes.atomDetail || details == null) {
          return false;
        }
        final atomId = event.data?[AtomKeys.atomId]?.toString() ?? '';
        return atomId.isNotEmpty && atomId == details.atomId.value;

      default:
        return false;
    }
  }

  void _showSnackbar(
    SocketMessage event,
    EWsEventType eventType,
    String message,
  ) {
    if (shouldSuppressToast(event, eventType) || message.trim().isEmpty) {
      return;
    }

    final customTitle = event.title?.trim();
    final opStatus = event.operationStatus?.toLowerCase();
    final isFailed = opStatus == NotificationConstants.statusFailed;
    if (_isIntermediateAiEvent(event, eventType)) return;

    switch (eventType) {
      case EWsEventType.paymentSuccess:
      case EWsEventType.subscriptionCreated:
      case EWsEventType.subscriptionResumed:
      case EWsEventType.welcome:
      case EWsEventType.assetCompressed:
      case EWsEventType.ttsReady:
      case EWsEventType.recordingCompleted:
      case EWsEventType.atomUpdated:
      case EWsEventType.assetProcessed:
        final atomId = event.data?[AtomKeys.atomId]?.toString();
        final onTap = (atomId != null && atomId.isNotEmpty)
            ? () => AppRoutes.toAtomDetail(atomId: atomId)
            : null;
        if (isFailed) {
          AppSnackbar.error(message, title: customTitle, onTap: onTap);
        } else {
          AppSnackbar.success(message, title: customTitle, onTap: onTap);
        }
        break;

      case EWsEventType.aiResponseReady:
        // Tap was a no-op before - openNotificationRoom exists for this toast.
        AppSnackbar.success(
          message,
          title: customTitle,
          onTap: () => _openAiFromReadySnackbar(event),
        );
        break;

      case EWsEventType.aiResponseFailed:
        AppSnackbar.error(
          message,
          title: customTitle,
          onTap: () => _openAiFromReadySnackbar(event),
        );
        break;

      case EWsEventType.paymentFailed:
      case EWsEventType.subscriptionCanceled:
      case EWsEventType.assetCompressionFailed:
      case EWsEventType.ttsFailed:
        AppSnackbar.error(message, title: customTitle);
        break;

      case EWsEventType.assetCompressing:
      case EWsEventType.signInAlert:
        AppSnackbar.info(message, title: customTitle);
        break;

      case EWsEventType.iamUpdated:
      case EWsEventType.accessRevoked:
      case EWsEventType.sessionExpired:
        AppSnackbar.warning(message, title: customTitle);
        break;

      default:
        AppSnackbar.info(message, title: customTitle);
        break;
    }
  }

  /// Lands on the AI room from an "AI response ready" toast.
  void _openAiFromReadySnackbar(SocketMessage event) {
    final link = event.link?.trim();
    if (link != null && link.isNotEmpty) {
      unawaited(AppRoutes.handleDeepLink(link));
      return;
    }

    final roomId = event.data?[AiKeys.roomId]?.toString();
    final moleculeId = event.data?[CategoryKeys.categoryId]?.toString();
    final ai = AiController.active;

    // Already on chat: switch room in place instead of stacking another /ai.
    if (ai != null && Get.currentRoute == AppRoutes.ai) {
      if (roomId != null && roomId.isNotEmpty) {
        unawaited(
          ai.openNotificationRoom(
            roomId: roomId,
            moleculeId: moleculeId,
          ),
        );
      } else {
        unawaited(ai.loadHistory(ai.currentRoomId.value));
      }
      return;
    }

    AppRoutes.toAi(
      roomId: roomId,
      moleculeId: moleculeId,
    );
  }

  // ============================================================
  // DISPATCH - per-controller data refresh / navigation
  // ============================================================

  Future<void> _dispatch(SocketMessage event, EWsEventType eventType) async {
    // --- Payment ---
    if (Get.isRegistered<PaymentController>()) {
      await Get.find<PaymentController>().onSocketEvent(
        eventType,
        event.message,
      );
    }

    // --- AI (owned by the ai page instance, not a route registration) ---
    final isIntermediateAi = _isIntermediateAiEvent(event, eventType);
    final ai = AiController.active;
    if (ai != null && !isIntermediateAi) {
      final roomId = event.data?[AiKeys.roomId]?.toString();
      final messageId = event.data?[AiKeys.messageId]?.toString();
      await ai.onSocketEvent(
        eventType,
        roomId,
        messageId: messageId,
      );
    }

    // --- Notification ---
    if (Get.isRegistered<NotificationController>() && !isIntermediateAi) {
      final viewedInActiveAiRoom =
          (eventType == EWsEventType.aiResponseReady ||
              eventType == EWsEventType.aiResponseFailed) &&
          _isViewedInActiveAiRoom(event);
      Get.find<NotificationController>().onSocketNotification(
        event,
        markReadImmediately: viewedInActiveAiRoom,
      );
    }

    // --- Atoms / Molecules ---
    if (eventType == EWsEventType.atomUpdated ||
        eventType == EWsEventType.recordingCompleted ||
        eventType == EWsEventType.assetProcessed) {
      // An open atom-details page reloads itself when ITS atom changes -
      // audio processing finishing lands here, so summary/transcript appear
      // without leaving the page.
      final atomId = event.data?[AtomKeys.atomId]?.toString();
      if (atomId != null &&
          atomId.isNotEmpty &&
          AtomDetailsController.active?.atomId.value == atomId) {
        unawaited(AtomDetailsController.active!.loadAtom());
      }

      // The atom list now lives on the molecule screen; keep it fresh silently
      // while it is open (never blanking populated lists into skeletons).
      MoleculeController.active?.reload(silent: true);
      // Home's molecule cards show atom counts - keep them in step with the
      // event that just changed an atom. Expanded molecules also reload
      // their inline atom rows.
      Get.find<CategoryService>().refresh();
      if (Get.isRegistered<HomeController>()) {
        final home = Get.find<HomeController>();
        unawaited(home.refreshExpandedMolecules());
        unawaited(home.loadMeetings());
      }
    }

    // Keep user credit balance live after async AI/transcription spends.
    if ((eventType == EWsEventType.atomUpdated ||
            eventType == EWsEventType.recordingCompleted ||
            eventType == EWsEventType.assetProcessed ||
            (eventType == EWsEventType.aiResponseReady && !isIntermediateAi)) &&
        Get.isRegistered<AuthController>()) {
      unawaited(Get.find<AuthController>().getCurrentUser());
    }
  }
}
