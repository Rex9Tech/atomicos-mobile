import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/services.dart';

import 'package:atomicos_mobile/modules/setting/setting.dart';
import '../data/models/models.dart';
import '../services/home.service.dart';
import '../../notification/controllers/notification.controller.dart';

/// Home-page lifecycle only: version reporting/update checks, the one-time
/// notification permission prompt and the user's molecules refresh.
///
/// The atoms list no longer lives here - Home renders the user's molecules
/// and each molecule screen owns its own atom list ([MoleculeController]).
class HomeController extends GetxController with WidgetsBindingObserver {
  final VersionService _version = Get.find<VersionService>();
  final CategoryService _categories = Get.find<CategoryService>();
  final StorageService _storage = Get.find<StorageService>();
  final HomeService _home = Get.find<HomeService>();
  OfflineCacheService? get _cache =>
      Get.isRegistered<OfflineCacheService>()
          ? Get.find<OfflineCacheService>()
          : null;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    if (Get.testMode) return;
    // Deferred one frame: the controller is constructed lazily while the
    // first HomePage build is still running, and mutating Rx state inside a
    // build phase trips flutter's markNeedsBuild guard.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Molecules and recent atoms refresh silently so the home list keeps its
      // last state on failure.
      _categories.refresh();
      loadRecentAtoms();
      loadMeetings();
      if (Get.isRegistered<NotificationController>()) {
        Get.find<NotificationController>().fetchUnreadCount();
      }
      _maybeShowWelcomeIntro();
    });
    // Best-effort telemetry - staggered so it doesn't compete for the first
    // socket while the workspace request is still in flight.
    Future<void>.delayed(const Duration(seconds: 3), reportUserVersion);
    // Ask for notification access on entry: the background-recording
    // notification (with its Pause/Stop controls) depends on it.
    Future<void>.delayed(const Duration(milliseconds: 900), _promptNotifications);
  }

  /// Shows the first-run welcome intro deterministically for fresh signups
  /// only (never for existing accounts signing in on a new install).
  Future<void> _maybeShowWelcomeIntro() async {
    if (_storage.getWelcomeIntroSeen()) return;
    if (!_storage.getPendingWelcomeIntro()) return;
    if (Get.currentRoute == AppRoutes.welcomeIntro) return;

    _storage.setPendingWelcomeIntro(false);
    _storage.setWelcomeIntroSeen(true);
    AppRoutes.toWelcomeIntro();
  }

  /// Prompts for notification permission once ever (persisted) - testers saw it
  /// on every launch. Skipped entirely when it is already granted.
  Future<void> _promptNotifications() async {
    final permissions = Get.find<PermissionService>();
    if (permissions.notificationPromptShown) return;
    permissions.notificationPromptShown = true;

    // Sign-in already showed the system popup; whatever the user picked
    // there is their answer.
    final systemRequest = Get.isRegistered<PushNotificationService>()
        ? Get.find<PushNotificationService>().permissionRequest
        : null;
    if (systemRequest != null) {
      await systemRequest;
      await permissions.markNotificationPromptAsked();
      return;
    }

    if (await permissions.isNotificationAllowed()) return;

    // Ask once, ever: after the first prompt, the choice is the user's.
    if (permissions.notificationPromptAskedBefore) return;

    final context = Get.context;
    if (context == null || !context.mounted) return;

    // Persist before showing, so even a crash mid-dialog counts as asked.
    await permissions.markNotificationPromptAsked();
    if (!context.mounted) return;

    final enable = await AppDialog.confirm(
      context: context,
      title: AppLocales.permission.notificationTitle.tr,
      message: AppLocales.permission.notificationMessage.tr,
      confirmLabel: AppLocales.permission.notificationEnable.tr,
      confirmColor: context.colors.primary,
      cancelColor: context.colors.textSecondary,
    );

    if (enable) {
      await permissions.ensureNotification(
        title: AppLocales.permission.notificationTitle.tr,
        message: AppLocales.permission.notificationMessage.tr,
      );
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkVersionOnResume();
      loadMeetings();
    }
  }

  Future<void> reportUserVersion() async {
    try {
      await _version.reportUserVersion(
        version: AppInfo.version,
        buildNumber: AppInfo.buildNumberInt,
      );
    } catch (error) {
      debugPrint('Error: $error');
    }
  }

  Future<void> _checkVersionOnResume() async {
    try {
      final result = await _version.getCurrent(
        version: AppInfo.version,
        buildNumber: AppInfo.buildNumberInt,
      );
      if (result.success && result.data != null) {
        final version = result.data!;
        _storage.setSkipPremium(version.skipPremium);

        if (version.mustUpdate) {
          AppRoutes.toSplash();
          return;
        }

        if (version.updateRequired) {
          final context = Get.context;
          if (context != null && context.mounted) {
            final title = (version.title?.trim().isNotEmpty == true)
                ? version.title!.trim()
                : AppLocales.update.title.tr;
            final message = (version.description?.trim().isNotEmpty == true)
                ? version.description!.trim()
                : AppLocales.update.message.tr;
            await AppDialog.update(
              context: context,
              title: title,
              message: message,
              onUpdate: () async {
                if (version.storeUrl != null && version.storeUrl!.isNotEmpty) {
                  final uri = Uri.tryParse(version.storeUrl!);
                  if (uri != null) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                }
              },
            );
          }
        }
      }
    } catch (error) {
      debugPrint('Resume version check error: $error');
    }
  }

  // ============================================================
  // MOLECULE EXPANSION (home accordion)
  // ============================================================

  /// Molecules the user expanded inline on home.
  final RxSet<String> expandedMolecules = <String>{}.obs;

  /// First-page atoms per expanded molecule - lazily fetched on first
  /// expand and kept fresh by socket atom events via
  /// [refreshExpandedMolecules].
  final RxMap<String, List<AtomModel>> moleculeAtoms =
      <String, List<AtomModel>>{}.obs;

  /// Molecules whose inline atoms are currently loading.
  final RxSet<String> loadingMolecules = <String>{}.obs;

  /// Toggles a molecule's inline atom list on home; the first expand loads
  /// it, later expands reuse the cache.
  Future<void> toggleMolecule(String moleculeId) async {
    if (expandedMolecules.contains(moleculeId)) {
      expandedMolecules.remove(moleculeId);
      return;
    }
    expandedMolecules.add(moleculeId);
    if (!moleculeAtoms.containsKey(moleculeId)) {
      await _loadMoleculeAtoms(moleculeId);
    }
  }

  Future<void> _loadMoleculeAtoms(String moleculeId) async {
    loadingMolecules.add(moleculeId);
    try {
      final result = await _home.getAtoms(
        categoryId: moleculeId,
        page: 1,
        limit: 20,
      );
      if (result.success) {
        moleculeAtoms[moleculeId] = result.records;
        _cache?.cacheAtoms(result.records);
      } else if (!moleculeAtoms.containsKey(moleculeId)) {
        final cached = _cache?.getCachedAtoms(categoryId: moleculeId) ?? [];
        if (cached.isNotEmpty) {
          moleculeAtoms[moleculeId] = cached;
        }
      }
    } catch (error) {
      debugPrint('🏠 [HomeController] molecule atoms error: $error');
      if (!moleculeAtoms.containsKey(moleculeId)) {
        final cached = _cache?.getCachedAtoms(categoryId: moleculeId) ?? [];
        if (cached.isNotEmpty) {
          moleculeAtoms[moleculeId] = cached;
        }
      }
    } finally {
      loadingMolecules.remove(moleculeId);
    }
  }

  /// Most recent atoms across the workspace - surfaced directly on Home so
  /// users can reopen their latest capture (including uncategorised atoms) in
  /// one tap without hunting inside molecules.
  final RxList<AtomModel> recentAtoms = <AtomModel>[].obs;

  /// True while the initial recent-atoms load is in flight.
  final RxBool isLoadingRecent = false.obs;

  Future<void> loadRecentAtoms() async {
    if (recentAtoms.isEmpty) {
      final cached = _cache?.getCachedAtoms(limit: 6) ?? const [];
      if (cached.isNotEmpty) {
        recentAtoms.assignAll(cached);
      } else {
        isLoadingRecent.value = true;
      }
    }
    try {
      final result = await _home.getAtoms(page: 1, limit: 20);
      if (result.success) {
        _cache?.cacheAtoms(result.records);
        recentAtoms.assignAll(result.records.take(6).toList());
      }
    } catch (error) {
      debugPrint('🏠 [HomeController] recent atoms error: $error');
    } finally {
      isLoadingRecent.value = false;
    }
  }

  // ===== MEETINGS BLOCK (top of Home) =====

  /// Upcoming events from the device calendar (payload items:
  /// {id, title, start, end, all_day}).
  final RxList<Map<String, dynamic>> upcomingMeetings =
      <Map<String, dynamic>>[].obs;

  /// Recently finished meeting atoms (newest first).
  final RxList<AtomModel> previousMeetings = <AtomModel>[].obs;

  /// True while the upcoming fetch is in flight.
  final RxBool isLoadingUpcoming = false.obs;

  /// True when native device calendar permission is granted.
  final RxBool calendarConnected = false.obs;

  /// Loads the meetings block: previous from meeting atoms; upcoming from the
  /// native device calendar when permissions are granted.
  Future<void> loadMeetings() async {
    await Future.wait([_loadPreviousMeetings(), _loadUpcomingMeetings()]);
  }

  /// Refreshes only the upcoming device-calendar slice without hitting remote APIs.
  Future<void> refreshUpcomingMeetings() => _loadUpcomingMeetings();

  /// Requests native device calendar permission and refreshes meetings + reminders.
  Future<void> connectDeviceCalendar() async {
    await connectDeviceCalendarFlow();
  }

  Future<void> _loadPreviousMeetings() async {
    if (previousMeetings.isEmpty) {
      final cached =
          _cache?.getCachedAtoms(source: 'meeting', limit: 5) ?? const [];
      if (cached.isNotEmpty) {
        previousMeetings.assignAll(cached);
      }
    }
    try {
      final result = await _home.getAtoms(page: 1, limit: 5, source: 'meeting');
      if (result.success) {
        previousMeetings.assignAll(result.records);
        _cache?.cacheAtoms(result.records);
      }
    } catch (error) {
      debugPrint('🏠 [HomeController] previous meetings error: $error');
    }
  }

  Future<void> _loadUpcomingMeetings() async {
    final device = Get.isRegistered<DeviceCalendarService>()
        ? Get.find<DeviceCalendarService>()
        : null;
    if (device == null || !device.isSupported) {
      calendarConnected.value = false;
      upcomingMeetings.clear();
      return;
    }

    isLoadingUpcoming.value = true;
    try {
      final connected = await device.isConnected();
      calendarConnected.value = connected;
      if (!connected) {
        upcomingMeetings.clear();
        return;
      }
      unawaited(device.startWatching());

      final now = DateTime.now();
      final events = await device.upcomingEvents(
        horizon: const Duration(days: 7),
        includeAllDay: true,
      );
      upcomingMeetings.assignAll(
        events
            .where((m) => m.isStillUpcoming(now))
            .map(
              (m) => {
                'id': m.eventId,
                'title': m.title,
                'start': m.start.toIso8601String(),
                'end': m.end.toIso8601String(),
                'all_day': m.allDay,
                'contacts': m.contacts
                    .map((c) => c.toApiJson())
                    .toList(growable: false),
              },
            )
            .toList(),
      );
    } catch (error) {
      debugPrint('🏠 [HomeController] upcoming meetings error: $error');
    } finally {
      isLoadingUpcoming.value = false;
    }
  }

  /// Pull-to-refresh entry point: refreshes molecules, expanded inline atoms,
  /// and the recent-atoms strip together.
  Future<void> refreshAll() async {
    await Future.wait([
      _categories.refresh(),
      loadRecentAtoms(),
      loadMeetings(),
      refreshExpandedMolecules(),
    ]);
  }

  /// Removes a deleted atom from all cached home lists in-place (Law M10).
  void removeAtomLocal(String atomId) {
    _cache?.removeAtom(atomId);
    recentAtoms.removeWhere((a) => a.id == atomId);
    previousMeetings.removeWhere((a) => a.id == atomId);
    var changedMap = false;
    for (final entry in moleculeAtoms.entries.toList()) {
      final filtered = entry.value.where((a) => a.id != atomId).toList();
      if (filtered.length != entry.value.length) {
        moleculeAtoms[entry.key] = filtered;
        changedMap = true;
      }
    }
    if (changedMap) {
      moleculeAtoms.refresh();
    }
  }

  /// Updates an edited/renamed/moved atom across all cached home lists
  /// in-place without triggering a full reload (Law M10).
  void updateAtomLocal(AtomModel updated, {String? previousCategoryId}) {
    _cache?.upsertAtom(updated);
    final recentIdx = recentAtoms.indexWhere((a) => a.id == updated.id);
    if (recentIdx != -1) {
      recentAtoms[recentIdx] = updated;
    }

    final meetingIdx = previousMeetings.indexWhere((a) => a.id == updated.id);
    if (meetingIdx != -1) {
      previousMeetings[meetingIdx] = updated;
    }

    var changedMap = false;
    final nextCategoryId = updated.categoryId;

    for (final entry in moleculeAtoms.entries.toList()) {
      final list = List<AtomModel>.from(entry.value);
      final idx = list.indexWhere((a) => a.id == updated.id);
      if (entry.key == nextCategoryId) {
        if (idx != -1) {
          list[idx] = updated;
        } else {
          list.insert(0, updated);
        }
        moleculeAtoms[entry.key] = list;
        changedMap = true;
      } else if (idx != -1 || entry.key == previousCategoryId) {
        if (idx != -1) {
          list.removeAt(idx);
          moleculeAtoms[entry.key] = list;
          changedMap = true;
        }
      }
    }

    if (changedMap) {
      moleculeAtoms.refresh();
    }
  }

  /// Socket atom events: keep every expanded molecule's inline list and the
  /// recent-atoms strip fresh.
  Future<void> refreshExpandedMolecules() async {
    await loadRecentAtoms();
    for (final moleculeId in expandedMolecules.toList()) {
      await _loadMoleculeAtoms(moleculeId);
    }
  }

  /// The home surface became visible again - refresh silently so items that
  /// changed elsewhere are current even if a socket event was missed.
  Future<void> onHomeVisible() async {
    _categories.refresh();
    await refreshExpandedMolecules();
  }
}
