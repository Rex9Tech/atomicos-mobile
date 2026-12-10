// lib/controllers/connectivity_sync.controller.dart
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/modules/atom_details/atom_details.dart';
import 'package:atomicos_mobile/modules/auth/auth.dart';
import 'package:atomicos_mobile/modules/home/home.dart';
import 'package:atomicos_mobile/modules/molecule/molecule.dart';
import 'package:atomicos_mobile/modules/notification/notification.dart';
import 'package:atomicos_mobile/modules/recap/recap.dart';
import 'package:atomicos_mobile/services/services.dart';

/// Permanent coordinator handling seamless Offline <-> Online transitions.
///
/// When connectivity returns:
/// - Reconnects ActionCable WebSocket cleanly even if prior retries exhausted.
/// - Resumes any pending offline audio/media uploads without data loss.
/// - Silently reconciles user profile, neurons, recent/expanded atoms, active
///   detail/molecule views, recap analytics, and unread notification badge
///   without flashing skeleton loaders or resetting scroll position.
class ConnectivitySyncController extends GetxController {
  late final NetworkService _network;
  Worker? _onlineWorker;
  bool _wasOnline = true;

  @override
  void onInit() {
    super.onInit();
    _network = Get.find<NetworkService>();
    _wasOnline = _network.isOnline.value;
    _onlineWorker = ever<bool>(_network.isOnline, _onConnectivityChanged);
  }

  @override
  void onClose() {
    _onlineWorker?.dispose();
    super.onClose();
  }

  void _onConnectivityChanged(bool online) {
    if (!online) {
      _wasOnline = false;
      return;
    }

    if (_wasOnline) return;
    _wasOnline = true;
    debugPrint('🔄 [ConnectivitySync] Back online - syncing silently');

    if (Get.isRegistered<SocketService>()) {
      Get.find<SocketService>().reconnectIfNeeded();
    }

    if (Get.isRegistered<MediaUploadService>()) {
      unawaited(Get.find<MediaUploadService>().retryPendingOnReconnect());
    }

    final isLoggedIn =
        Get.isRegistered<AuthController>() &&
        Get.find<AuthController>().isLoggedIn.value;
    if (!isLoggedIn) return;

    unawaited(Get.find<AuthController>().getCurrentUser());

    if (Get.isRegistered<CategoryService>()) {
      unawaited(Get.find<CategoryService>().refresh());
    }

    if (Get.isRegistered<HomeController>()) {
      final home = Get.find<HomeController>();
      unawaited(home.loadRecentAtoms());
      unawaited(home.loadMeetings());
      unawaited(home.refreshExpandedMolecules());
    }

    final activeMolecule = MoleculeController.active;
    if (activeMolecule != null) {
      unawaited(activeMolecule.reload(silent: true));
    }

    final activeDetails = AtomDetailsController.active;
    if (activeDetails != null) {
      unawaited(activeDetails.loadAtom());
    }

    if (Get.isRegistered<RecapController>()) {
      unawaited(Get.find<RecapController>().load());
    }

    if (Get.isRegistered<NotificationController>()) {
      unawaited(Get.find<NotificationController>().fetchUnreadCount());
    }
  }
}
