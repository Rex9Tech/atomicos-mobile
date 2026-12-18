// test/mocks/test_services.dart
// ignore_for_file: must_call_super
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:live_activities/models/url_scheme_data.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/modules/ai/ai.dart';
import 'package:atomicos_mobile/modules/auth/auth.dart';
import 'package:atomicos_mobile/modules/feedback/models/feedback.model.dart';
import 'package:atomicos_mobile/modules/feedback/services/feedback.service.dart';
import 'package:atomicos_mobile/modules/home/data/models/atom.model.dart';
import 'package:atomicos_mobile/modules/home/data/models/category.model.dart';
import 'package:atomicos_mobile/modules/home/data/models/contact_detail.model.dart';
import 'package:atomicos_mobile/modules/home/data/models/follow_up_draft.model.dart';
import 'package:atomicos_mobile/modules/home/data/models/prep_brief.model.dart';
import 'package:atomicos_mobile/modules/home/services/home.service.dart';
import 'package:atomicos_mobile/modules/notification/notification.dart';
import 'package:atomicos_mobile/modules/payment/payment.dart';
import 'package:atomicos_mobile/modules/recap/data/models/atom_recap.model.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:atomicos_mobile/modules/profile/profile.dart';
import 'package:atomicos_mobile/services/analytics.service.dart';
import 'package:atomicos_mobile/services/category.service.dart';
import 'package:atomicos_mobile/services/media.service.dart';
import 'package:atomicos_mobile/services/media_download.service.dart';
import 'package:atomicos_mobile/services/media_upload.service.dart';
import 'package:atomicos_mobile/services/meeting_reminder.service.dart';
import 'package:atomicos_mobile/services/network.service.dart';
import 'package:atomicos_mobile/services/permission.service.dart';
import 'package:atomicos_mobile/services/push_notification.service.dart';
import 'package:atomicos_mobile/services/socket.service.dart';
import 'package:atomicos_mobile/services/speech.service.dart';
import 'package:atomicos_mobile/services/version.service.dart';
import 'package:atomicos_mobile/modules/media/media.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

/// In-memory storage service that replaces GetStorage box for unit tests.
class FakeStorageService extends StorageService {
  final Map<String, dynamic> memory = {};

  @override
  void onInit() {}

  @override
  void setToken(String token) => memory[StorageKeys.token] = token;

  @override
  String? getToken() => memory[StorageKeys.token] as String?;

  @override
  void setRecordingLanguage(String code) =>
      memory[StorageKeys.recordingLanguage] = code;

  @override
  String? getRecordingLanguage() =>
      memory[StorageKeys.recordingLanguage] as String?;

  @override
  void setCaptionsVisible(bool visible) =>
      memory[StorageKeys.captionsVisible] = visible;

  @override
  bool getCaptionsVisible() =>
      (memory[StorageKeys.captionsVisible] as bool?) ?? false;

  @override
  bool getWelcomeIntroSeen() =>
      (memory[StorageKeys.welcomeIntroSeen] as bool?) ?? false;

  @override
  void setWelcomeIntroSeen(bool seen) =>
      memory[StorageKeys.welcomeIntroSeen] = seen;

  @override
  bool getPendingWelcomeIntro() =>
      (memory[StorageKeys.pendingWelcomeIntro] as bool?) ?? false;

  @override
  void setPendingWelcomeIntro(bool pending) =>
      memory[StorageKeys.pendingWelcomeIntro] = pending;

  @override
  dynamic readRaw(String key) => memory[key];

  @override
  void writeRaw(String key, dynamic value) => memory[key] = value;

  @override
  void removeRaw(String key) => memory.remove(key);

  @override
  void setUserEmail(String email) => memory[StorageKeys.userEmail] = email;

  @override
  String? getUserEmail() => memory[StorageKeys.userEmail] as String?;

  @override
  void setUserData(UserModel user) => memory[StorageKeys.user] = user.toJson();

  @override
  UserModel? getUserData() {
    final data = memory[StorageKeys.user];
    if (data == null) return null;
    return UserModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  @override
  void clearSession() {
    memory.remove(StorageKeys.token);
    memory.remove(StorageKeys.userEmail);
    memory.remove(StorageKeys.user);
    memory.remove(StorageKeys.continueUrl);
    memory.remove(StorageKeys.pendingWelcomeIntro);
    memory.remove(StorageKeys.meetingAlertsEnabled);
    memory.remove(StorageKeys.meetingAlertLeadMinutes);
    clearCalendarConnection();
    memory.remove(StorageKeys.calendarExplicitlyDisconnected);
  }

  @override
  void setContinueRoute(String route) =>
      memory[StorageKeys.continueUrl] = route;

  @override
  String? getContinueRoute() => memory[StorageKeys.continueUrl] as String?;

  @override
  void clearContinueRoute() => memory.remove(StorageKeys.continueUrl);

  @override
  String? consumeContinueRoute() {
    final route = getContinueRoute();
    if (route != null) {
      clearContinueRoute();
    }
    return route;
  }

  @override
  void saveRouteStack(List<String> routes) {
    memory[StorageKeys.routes] = List<String>.from(routes);
  }

  @override
  List<String> getRouteStack() {
    final stack = memory[StorageKeys.routes];
    return stack is List ? List<String>.from(stack) : [];
  }

  @override
  void clearRouteStack() {
    memory.remove(StorageKeys.routes);
  }

  @override
  void setCalendarTarget(Map<String, dynamic> target) =>
      memory[StorageKeys.calendarTarget] = target;

  @override
  Map<String, dynamic>? getCalendarTarget() {
    final value = memory[StorageKeys.calendarTarget];
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

  @override
  Map<String, dynamic> getCalendarEventLinks() {
    final value = memory[StorageKeys.calendarLinks];
    return value is Map ? Map<String, dynamic>.from(value) : {};
  }

  @override
  void setCalendarEventLinks(Map<String, dynamic> links) =>
      memory[StorageKeys.calendarLinks] = links;

  @override
  bool getCalendarConnected() =>
      (memory[StorageKeys.calendarConnected] as bool?) ?? false;

  @override
  void setCalendarConnected(bool connected) =>
      memory[StorageKeys.calendarConnected] = connected;

  @override
  List<String> getCalendarSelectedIds() {
    final value = memory[StorageKeys.calendarSelectedIds];
    if (value is! List) return const [];
    return value
        .map((e) => e?.toString().trim() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
  }

  @override
  void setCalendarSelectedIds(List<String> ids) =>
      memory[StorageKeys.calendarSelectedIds] = ids
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();

  @override
  String? getCalendarOwnerUserId() {
    final value = memory[StorageKeys.calendarOwnerUserId]?.toString().trim();
    return (value != null && value.isNotEmpty) ? value : null;
  }

  @override
  void setCalendarOwnerUserId(String? userId) {
    final clean = userId?.trim() ?? '';
    if (clean.isEmpty) {
      memory.remove(StorageKeys.calendarOwnerUserId);
    } else {
      memory[StorageKeys.calendarOwnerUserId] = clean;
    }
  }

  @override
  bool getCalendarAllMode() =>
      (memory[StorageKeys.calendarAllMode] as bool?) ?? false;

  @override
  void setCalendarAllMode(bool enabled) =>
      memory[StorageKeys.calendarAllMode] = enabled;

  @override
  bool getCalendarExplicitlyDisconnected() =>
      (memory[StorageKeys.calendarExplicitlyDisconnected] as bool?) ?? false;

  @override
  void setCalendarExplicitlyDisconnected(bool disconnected) =>
      memory[StorageKeys.calendarExplicitlyDisconnected] = disconnected;

  @override
  void clearCalendarConnection() {
    memory.remove(StorageKeys.calendarConnected);
    memory.remove(StorageKeys.calendarSelectedIds);
    memory.remove(StorageKeys.calendarOwnerUserId);
    memory.remove(StorageKeys.calendarAllMode);
    memory.remove(StorageKeys.calendarTarget);
    memory.remove(StorageKeys.calendarLinks);
  }

  @override
  Map<String, dynamic> getMeetingReminders() {
    final value = memory[StorageKeys.meetingReminders];
    return value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
  }

  @override
  void setMeetingReminders(Map<String, dynamic> reminders) =>
      memory[StorageKeys.meetingReminders] = reminders;

  @override
  Map<String, dynamic> getTriggeredOfflineReminders() {
    final value = memory[StorageKeys.triggeredOfflineReminders];
    return value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
  }

  @override
  void setTriggeredOfflineReminders(Map<String, dynamic> reminders) =>
      memory[StorageKeys.triggeredOfflineReminders] = reminders;

  @override
  bool getMeetingAlertsEnabled() =>
      (memory[StorageKeys.meetingAlertsEnabled] as bool?) ?? true;

  @override
  void setMeetingAlertsEnabled(bool enabled) =>
      memory[StorageKeys.meetingAlertsEnabled] = enabled;

  @override
  int getMeetingAlertLeadMinutes() =>
      (memory[StorageKeys.meetingAlertLeadMinutes] as int?) ?? 10;

  @override
  void setMeetingAlertLeadMinutes(int minutes) =>
      memory[StorageKeys.meetingAlertLeadMinutes] = minutes;

  @override
  Map<String, dynamic> getNextMeetingPrompts() {
    final value = memory[StorageKeys.nextMeetingPrompts];
    return value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
  }

  @override
  void setNextMeetingPrompts(Map<String, dynamic> prompts) =>
      memory[StorageKeys.nextMeetingPrompts] = prompts;

  @override
  void setThemeName(String name) => memory[StorageKeys.theme] = name;

  @override
  String? getThemeName() => memory[StorageKeys.theme] as String?;

  @override
  void setLocaleCode(String code) => memory[StorageKeys.locale] = code;

  @override
  String? getLocaleCode() => memory[StorageKeys.locale] as String?;

  @override
  void setSkipPremium(bool skip) => memory[StorageKeys.skipPremium] = skip;

  @override
  bool getSkipPremium() => memory[StorageKeys.skipPremium] == true;

  @override
  void saveAudioSession(Map<String, dynamic> session) {
    memory[StorageKeys.audioSession] = Map<String, dynamic>.from(session);
  }

  @override
  Map<String, dynamic>? getAudioSession() {
    final data = memory[StorageKeys.audioSession];
    if (data is! Map) return null;
    return Map<String, dynamic>.from(data);
  }

  @override
  void clearAudioSession() => memory.remove(StorageKeys.audioSession);

  @override
  Map<String, dynamic>? getMediaDownloadsIndex() {
    final data = memory[StorageKeys.mediaDownloads];
    if (data is! Map) return null;
    return Map<String, dynamic>.from(
      data.map((key, value) => MapEntry(key.toString(), value)),
    );
  }

  @override
  void saveMediaDownloadsIndex(Map<String, dynamic> index) {
    memory[StorageKeys.mediaDownloads] = Map<String, dynamic>.from(index);
  }

  @override
  void clearMediaDownloadsIndex() => memory.remove(StorageKeys.mediaDownloads);

  @override
  Map<String, dynamic>? getMediaUploadsIndex() {
    final data = memory[StorageKeys.mediaUploads];
    if (data is! Map) return null;
    return Map<String, dynamic>.from(
      data.map((key, value) => MapEntry(key.toString(), value)),
    );
  }

  @override
  void saveMediaUploadsIndex(Map<String, dynamic> index) {
    memory[StorageKeys.mediaUploads] = Map<String, dynamic>.from(index);
  }

  @override
  void clearMediaUploadsIndex() => memory.remove(StorageKeys.mediaUploads);

  @override
  Map<String, dynamic>? getActiveRecordingCheckpoint() {
    final data = memory[StorageKeys.activeRecordingCheckpoint];
    if (data is! Map) return null;
    return Map<String, dynamic>.from(data);
  }

  @override
  void saveActiveRecordingCheckpoint(Map<String, dynamic> checkpoint) {
    memory[StorageKeys.activeRecordingCheckpoint] = Map<String, dynamic>.from(
      checkpoint,
    );
  }

  @override
  void clearActiveRecordingCheckpoint() =>
      memory.remove(StorageKeys.activeRecordingCheckpoint);

  @override
  List<Map<String, dynamic>> getPendingRecordings() {
    final raw = memory[StorageKeys.pendingRecordings];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  @override
  void savePendingRecordings(List<Map<String, dynamic>> items) {
    memory[StorageKeys.pendingRecordings] = items
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  @override
  void clearAll() => memory.clear();
}

/// Fake background upload queue: records enqueued uploads instead of touching
/// the native downloader. Use for screens that queue files for background
/// upload (atom create, atom attachments, live recordings).
class FakeMediaUploadService extends MediaUploadService {
  /// Every queued upload, in call order.
  final List<MediaUploadModel> enqueued = [];

  @override
  void onInit() {}

  @override
  Future<MediaUploadModel> enqueueUpload({
    required String filePath,
    required String filename,
    String? type,
    String folder = 'atoms',
    int? durationSecs,
    String followUpType = MediaUploadConstants.followUpNone,
    String? categoryId,
    String? language,
    String? atomId,
    String? recordingId,
    int? segmentSequenceIndex,
    int? segmentStartedAtSecs,
    int? segmentEndedAtSecs,
    bool segmentIsFinal = false,
    bool deleteSourceAfter = false,
    String? displayName,
  }) async {
    final entry = MediaUploadModel(
      taskId: 'fake_upload_${enqueued.length}',
      name: filename,
      displayName: displayName ?? filename,
      type: type,
      folder: folder,
      durationSecs: durationSecs,
      followUpType: followUpType,
      categoryId: categoryId,
      language: language,
      atomId: atomId,
      recordingId: recordingId,
      segmentSequenceIndex: segmentSequenceIndex,
      segmentStartedAtSecs: segmentStartedAtSecs,
      segmentEndedAtSecs: segmentEndedAtSecs,
      segmentIsFinal: segmentIsFinal,
      localPath: filePath,
      deleteSourceAfter: deleteSourceAfter,
    );
    enqueued.add(entry);
    return entry;
  }
}

/// Fake Socket Service allowing manual stream emission.
class FakeSocketService extends SocketService {
  final StreamController<SocketMessage> testStreamController =
      StreamController<SocketMessage>.broadcast();

  String? lastConnectedToken;
  bool wasDisconnected = false;

  @override
  Stream<SocketMessage> get stream => testStreamController.stream;

  @override
  void onInit() {}

  @override
  void onClose() {
    testStreamController.close();
  }

  @override
  void connect(String? token) {
    lastConnectedToken = token;
    isConnected.value = true;
  }

  @override
  void disconnect() {
    wasDisconnected = true;
    isConnected.value = false;
  }

  void emit(SocketMessage message) {
    testStreamController.add(message);
  }
}

/// Fake Analytics Service that records logged events in memory.
class FakeAnalyticsService extends AnalyticsService {
  final List<String> loggedEvents = [];
  final Map<String, String> userProperties = {};
  String? currentUserId;

  @override
  void onInit() {}

  @override
  void logEvent(String name, {Map<String, Object>? parameters}) {
    loggedEvents.add(name);
  }

  @override
  void setUserId(String userId) {
    currentUserId = userId;
  }

  @override
  void setUserProperty(String name, String value) {
    userProperties[name] = value;
  }

  @override
  void clearUserId() {
    currentUserId = null;
  }
}

/// Fake Push Notification Service without OneSignal dependencies.
class FakePushNotificationService extends GetxService
    implements PushNotificationService {
  bool permissionRequested = false;
  UserModel? syncedUser;
  bool userCleared = false;
  bool platformInitialized = false;

  /// Local-notification calls, recorded so tests can assert scheduling.
  final scheduledLocalNotifications = <Map<String, Object?>>[];
  final cancelledLocalNotificationIds = <int>[];

  @override
  bool get isLocalNotificationsReady => true;

  @override
  bool shouldDisplayForegroundNotification(Map<String, dynamic>? data) => true;

  @override
  Stream<UrlSchemeData>? liveActivityUrlSchemeStream() => null;

  @override
  void onInit() {}

  @override
  Future<void> initializePlatform() async {
    platformInitialized = true;
  }

  @override
  Future<void> initializeLocalOnly() async {}

  @override
  Future<void> createAndroidChannel(AndroidNotificationChannel channel) async {}

  @override
  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    required NotificationDetails details,
    String? payload,
  }) async {}

  @override
  Future<void> scheduleLocalNotification({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required NotificationDetails details,
    String? payload,
  }) async {
    scheduledLocalNotifications.add({
      'id': id,
      'when': when,
      'title': title,
      'body': body,
      'payload': payload,
    });
  }

  @override
  Future<void> cancelLocalNotification(int id) async {
    cancelledLocalNotificationIds.add(id);
  }

  @override
  Future<bool> createLiveActivity(
    String activityId,
    Map<String, dynamic> data,
  ) async => true;

  @override
  Future<void> updateLiveActivity(
    String activityId,
    Map<String, dynamic> data,
  ) async {}

  @override
  Future<void> endLiveActivity(String activityId) async {}

  @override
  Future<void>? permissionRequest;

  @override
  Future<void> requestPermission() async {
    permissionRequested = true;
  }

  @override
  Future<void> syncUser(UserModel user) async {
    syncedUser = user;
  }

  @override
  Future<void> clearUser() async {
    userCleared = true;
  }
}

/// Fake meeting reminder service: records refresh calls instead of touching
/// the device calendar or local notifications.
class FakeMeetingReminderService extends MeetingReminderService {
  int refreshCalls = 0;

  @override
  void onInit() {}

  @override
  Future<void> refresh() async {
    refreshCalls++;
  }

  @override
  Future<void> cancelAll() async {}

  @override
  Future<void> ensureLiveSync() async {}
}

/// Fake AuthService with configurable mock responses.
class FakeAuthService extends GetxService implements AuthService {
  ApiResponse<UserPeekModel>? peekUserResponse;
  ApiResponse<UserModel>? signInResponse;
  ApiResponse<UserModel>? signUpResponse;
  ApiResponse<void>? sendOtpResponse;
  ApiResponse<UserModel>? confirmOtpResponse;
  ApiResponse<UserModel>? googleSignInResponse;
  ApiResponse<UserModel>? googleSignInCompleteResponse;
  ApiResponse<UserModel>? currentUserResponse;
  ApiResponse<void>? forgotPasswordResponse;
  ApiResponse<void>? signOutResponse;

  @override
  Future<ApiResponse<UserPeekModel>> peekUser(String email) async {
    return peekUserResponse ??
        ApiResponse.success(
          message: 'OK',
          statusCode: 200,
          data: UserPeekModel(userExists: true, confirmed: true),
        );
  }

  @override
  Future<ApiResponse<UserModel>> signIn(SignInRequest request) async {
    return signInResponse ??
        ApiResponse.success(
          message: 'OK',
          statusCode: 200,
          data: UserModel(id: 'u1', email: 'test@example.com'),
          meta: const {AuthKeys.token: 'jwt_test_token'},
        );
  }

  @override
  Future<ApiResponse<UserModel>> signInWithToken(
    SignInTokenRequest request,
  ) async {
    return ApiResponse.success(
      message: 'OK',
      statusCode: 200,
      data: UserModel(id: 'u1', email: 'test@example.com'),
      meta: const {AuthKeys.token: 'token'},
    );
  }

  @override
  Future<ApiResponse<UserModel>> signInWithGoogle(
    SignInGoogleRequest request,
  ) async {
    return googleSignInResponse ??
        ApiResponse.success(
          message: 'OK',
          statusCode: 200,
          data: UserModel(id: 'u1', email: 'test@example.com'),
          meta: const {
            AuthKeys.token: 'token',
            AuthKeys.passwordRequired: false,
          },
        );
  }

  @override
  Future<ApiResponse<UserModel>> googleSignInComplete(
    GoogleSignInCompleteRequest request,
  ) async {
    return googleSignInCompleteResponse ??
        ApiResponse.success(
          message: 'OK',
          statusCode: 200,
          data: UserModel(id: 'u1', email: 'test@example.com'),
          meta: const {AuthKeys.token: 'token'},
        );
  }

  @override
  Future<ApiResponse<UserModel>> signUp(SignUpRequest request) async {
    return signUpResponse ??
        ApiResponse.success(
          message: 'Created',
          statusCode: 201,
          data: UserModel(id: 'u2', email: 'test@example.com'),
        );
  }

  @override
  Future<ApiResponse<void>> sendConfirmationOTPCode(
    SendConfirmationOtpRequest request,
  ) async {
    return sendOtpResponse ??
        ApiResponse.success(message: 'Code sent', statusCode: 200);
  }

  @override
  Future<ApiResponse<UserModel>> confirmOTPCode(
    ConfirmOtpRequest request,
  ) async {
    return confirmOtpResponse ??
        ApiResponse.success(
          message: 'Verified',
          statusCode: 200,
          data: UserModel(id: 'u1', email: 'test@example.com'),
          meta: const {AuthKeys.token: 'valid_token'},
        );
  }

  @override
  Future<ApiResponse<UserModel>> getCurrentUser() async {
    return currentUserResponse ??
        ApiResponse.success(
          message: 'OK',
          statusCode: 200,
          data: UserModel(id: 'u1', email: 'test@example.com'),
        );
  }

  @override
  Future<ApiResponse<void>> forgotPassword(
    ForgotPasswordRequest request,
  ) async {
    return forgotPasswordResponse ??
        ApiResponse.success(message: 'Reset sent', statusCode: 200);
  }

  @override
  Future<ApiResponse<void>> signOut() async {
    return signOutResponse ??
        ApiResponse.success(message: 'Signed out', statusCode: 200);
  }
}

/// Fake Notification Service with in-memory notification management.
class FakeNotificationService extends NotificationService {
  PaginatedResponse<NotificationModel>? notificationsResponse;
  int unreadCount = 0;
  final List<String> markedReadIds = [];
  final List<String> deletedIds = [];
  bool markedAllRead = false;

  @override
  void onInit() {}

  @override
  Future<PaginatedResponse<NotificationModel>> getNotifications({
    int page = 1,
    int limit = 20,
    String filter = NotificationConstants.filterAll,
  }) async {
    return notificationsResponse ??
        const PaginatedResponse<NotificationModel>(
          records: [],
          message: 'OK',
          statusCode: 200,
          success: true,
        );
  }

  @override
  Future<int> getUnreadCount() async => unreadCount;

  @override
  Future<ApiResponse<NotificationModel>> markAsRead(String id) async {
    markedReadIds.add(id);
    return ApiResponse.success(
      message: 'Marked read',
      statusCode: 200,
      data: NotificationModel(
        id: id,
        title: 'Title',
        message: 'Message',
        read: true,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> markAllAsRead() async {
    markedAllRead = true;
    return ApiResponse.success(message: 'All read', statusCode: 200, data: {});
  }

  @override
  Future<ApiResponse<void>> deleteNotification(String id) async {
    deletedIds.add(id);
    return ApiResponse.success(message: 'Deleted', statusCode: 200);
  }
}

/// Fake Feedback Service.
class FakeFeedbackService extends FeedbackService {
  ApiResponse<FeedbackModel>? submitResponse;
  Map<String, dynamic>? lastSubmittedData;

  @override
  void onInit() {}

  @override
  Future<ApiResponse<FeedbackModel>> submitFeedback(
    Map<String, dynamic> data,
  ) async {
    lastSubmittedData = data;
    return submitResponse ??
        ApiResponse.success(
          message: 'Feedback received',
          statusCode: 201,
          data: FeedbackModel(
            id: 'f1',
            content: data[FeedbackKeys.content]?.toString() ?? '',
            rating: data[FeedbackKeys.rating] as int? ?? 10,
            category: 'general',
            priority: 'medium',
            status: 'received',
            platform: 'android',
            createdAt: DateTime.now(),
          ),
        );
  }
}

/// Fake Payment Service.
class FakePaymentService extends PaymentService {
  PaginatedResponse<ProductModel>? productsResponse;
  PaginatedResponse<SubscriptionModel>? subscriptionsResponse;
  PaginatedResponse<PurchaseModel>? purchasesResponse;
  PaginatedResponse<AccessModel>? accessesResponse;
  ApiResponse<Map<String, dynamic>>? checkoutResponse;
  ApiResponse<Map<String, dynamic>>? sessionStatusResponse;
  ApiResponse<SubscriptionModel>? cancelResponse;
  ApiResponse<SubscriptionModel>? resumeResponse;

  int? lastGetProductsPage;
  int? lastGetProductsLimit;
  String? lastGetProductsSearch;
  bool? lastGetProductsRecurring;
  String? lastCheckedSessionId;

  @override
  void onInit() {}

  @override
  Future<PaginatedResponse<ProductModel>> getProducts({
    int? page,
    int? limit,
    String? search,
    bool? recurring,
    bool showLoading = false,
  }) async {
    lastGetProductsPage = page;
    lastGetProductsLimit = limit;
    lastGetProductsSearch = search;
    lastGetProductsRecurring = recurring;
    return productsResponse ??
        const PaginatedResponse<ProductModel>(
          records: [],
          message: 'OK',
          statusCode: 200,
          success: true,
        );
  }

  @override
  Future<PaginatedResponse<SubscriptionModel>> getSubscriptions({
    int? page,
    int? limit,
    bool showLoading = false,
  }) async {
    return subscriptionsResponse ??
        const PaginatedResponse<SubscriptionModel>(
          records: [],
          message: 'OK',
          statusCode: 200,
          success: true,
        );
  }

  @override
  Future<PaginatedResponse<PurchaseModel>> getPurchases({
    int? page,
    int? limit,
    bool showLoading = false,
  }) async {
    return purchasesResponse ??
        const PaginatedResponse<PurchaseModel>(
          records: [],
          message: 'OK',
          statusCode: 200,
          success: true,
        );
  }

  @override
  Future<PaginatedResponse<AccessModel>> getActiveAccesses({
    int? page,
    int? limit,
    bool showLoading = false,
  }) async {
    return accessesResponse ??
        const PaginatedResponse<AccessModel>(
          records: [],
          message: 'OK',
          statusCode: 200,
          success: true,
        );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> createCheckout(
    CreateCheckoutRequest request,
  ) async {
    return checkoutResponse ??
        ApiResponse.success(
          message: 'Checkout created',
          statusCode: 200,
          data: {
            PaymentKeys.checkoutUrl: 'https://checkout.stripe.com/test_session',
            PaymentKeys.sessionId: 'cs_test_session',
          },
        );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> getSessionStatus(
    String sessionId,
  ) async {
    lastCheckedSessionId = sessionId;
    return sessionStatusResponse ??
        ApiResponse.success(
          message: 'Session status retrieved',
          statusCode: 200,
          data: const {'status': 'complete', 'payment_status': 'paid'},
        );
  }

  @override
  Future<ApiResponse<SubscriptionModel>> cancelSubscription(String id) async {
    return cancelResponse ??
        ApiResponse.success(
          message: 'Subscription canceled',
          statusCode: 200,
          data: SubscriptionModel.fromJson({'id': id, 'status': 'canceled'}),
        );
  }

  @override
  Future<ApiResponse<SubscriptionModel>> resumeSubscription(String id) async {
    return resumeResponse ??
        ApiResponse.success(
          message: 'Subscription resumed',
          statusCode: 200,
          data: SubscriptionModel.fromJson({'id': id, 'status': 'active'}),
        );
  }

  ApiResponse<CouponValidationModel>? validateCouponResponse;

  @override
  Future<ApiResponse<CouponValidationModel>> validateCoupon(
    String code,
    String productId,
  ) async {
    return validateCouponResponse ??
        ApiResponse.success(
          message: 'Coupon is valid',
          statusCode: 200,
          data: CouponValidationModel(
            valid: true,
            discountAmount: 200,
            finalAmount: 800,
            originalAmount: 1000,
            currency: 'usd',
            coupon: CouponModel(
              id: 'c-test-1',
              title: 'Test Coupon',
              code: code,
              couponType: CouponTypes.fixed,
              amount: 200,
              currency: 'usd',
              maxUsage: 100,
              maxUsagePerUser: 1,
              usedCount: 0,
              targetRoleIds: const [],
              targetUserIds: const [],
              targetProductIds: const [],
              active: true,
              exhausted: false,
              expired: false,
            ),
          ),
        );
  }
}

/// Fake AI Service.
class FakeAiService extends AiService {
  PaginatedResponse<AiRoomModel>? roomsResponse;
  PaginatedResponse<AiMessageModel>? historyResponse;
  ApiResponse<AiMessageModel>? chatResponse;
  ApiResponse<AiRoomModel>? createRoomResponse;

  /// The most recent [createRoom] request - lets tests assert which molecule
  /// a room was opened for.
  CreateRoomRequest? lastCreateRoomRequest;
  ApiResponse<AiRoomModel>? renameRoomResponse;
  ApiResponse<void>? deleteRoomResponse;
  ApiResponse<void>? clearHistoryResponse;

  /// Records the room id of the most recent [getHistory] call.
  String? lastHistoryRoomId;

  /// Optional scripted response for [routeVoiceCommand] in tests.
  VoiceCommandResult? voiceCommandResult;
  final List<String> routedVoiceTranscripts = [];

  @override
  Future<VoiceCommandResult> routeVoiceCommand(String transcript) async {
    routedVoiceTranscripts.add(transcript);
    return voiceCommandResult ??
        VoiceCommandResult(action: 'ask', prompt: transcript.trim());
  }

  /// The most recent [chat] request - lets tests assert the composed context.
  AiChatRequest? lastChatRequest;

  /// Total [getHistory] calls made.
  int historyCalls = 0;

  /// When set, the FIRST [getHistory] call awaits this before returning -
  /// lets tests park an older request while a newer one completes.
  Completer<void>? delayFirstHistory;

  @override
  void onInit() {}

  @override
  Future<PaginatedResponse<AiRoomModel>> getRooms({
    int? page,
    int? limit = 25,
    String? categoryId,
    String? scope,
    String? search,
  }) async {
    return roomsResponse ??
        const PaginatedResponse<AiRoomModel>(
          records: [],
          message: 'OK',
          statusCode: 200,
          success: true,
        );
  }

  @override
  Future<ApiResponse<AiRoomModel>> moveRoomSpace(
    String roomId,
    String? categoryId,
  ) async {
    return ApiResponse.success(
      message: 'Room moved',
      statusCode: 200,
      data: AiRoomModel(
        id: roomId,
        title: 'Moved Chat',
        messageCount: 0,
        createdAt: DateTime.now().toIso8601String(),
        updatedAt: DateTime.now().toIso8601String(),
        processing: false,
        categoryId: categoryId,
        isGeneral: categoryId == null || categoryId.isEmpty,
      ),
    );
  }

  @override
  Future<PaginatedResponse<AiMessageModel>> getHistory({String? roomId}) async {
    lastHistoryRoomId = roomId;
    historyCalls++;
    // Capture the response at call time so a later field change cannot leak
    // into this request's result.
    final captured =
        historyResponse ??
        const PaginatedResponse<AiMessageModel>(
          records: [],
          message: 'OK',
          statusCode: 200,
          success: true,
        );
    if (historyCalls == 1 && delayFirstHistory != null) {
      await delayFirstHistory!.future;
    }
    return captured;
  }

  @override
  Future<ApiResponse<AiMessageModel>> chat(AiChatRequest request) async {
    lastChatRequest = request;
    return chatResponse ??
        ApiResponse.success(
          message: 'Chat response queued',
          statusCode: 200,
          data: AiMessageModel(
            id: 'mock_msg_1',
            role: 'assistant',
            content: 'Mock response',
            roomId: request.roomId ?? 'default_room',
            createdAt: DateTime.now().toIso8601String(),
          ),
          meta: {AiKeys.roomId: request.roomId ?? 'default_room'},
        );
  }

  @override
  Future<ApiResponse<AiRoomModel>> createRoom(CreateRoomRequest request) async {
    lastCreateRoomRequest = request;
    return createRoomResponse ??
        ApiResponse.success(
          message: 'Created',
          statusCode: 201,
          data: AiRoomModel(
            id: 'new_room_1',
            title: request.title,
            messageCount: 0,
            createdAt: DateTime.now().toIso8601String(),
            updatedAt: DateTime.now().toIso8601String(),
            processing: false,
          ),
        );
  }

  @override
  Future<ApiResponse<AiRoomModel>> renameRoom(
    String roomId,
    String title,
  ) async {
    return renameRoomResponse ??
        ApiResponse.success(
          message: 'Room renamed',
          statusCode: 200,
          data: AiRoomModel(
            id: roomId,
            title: title,
            messageCount: 0,
            createdAt: DateTime.now().toIso8601String(),
            updatedAt: DateTime.now().toIso8601String(),
            processing: false,
          ),
        );
  }

  @override
  Future<ApiResponse<void>> deleteRoom(String roomId) async {
    return deleteRoomResponse ??
        ApiResponse.success(message: 'Room deleted', statusCode: 200);
  }

  @override
  Future<ApiResponse<void>> clearHistory({String? roomId}) async {
    return clearHistoryResponse ??
        ApiResponse.success(message: 'History cleared', statusCode: 200);
  }

  @override
  Future<List<AiPresetModel>> getPresets() async =>
      AiPresetModel.fallbackDefaults;
}

/// Fake Home Service avoiding network calls.
class FakeHomeService extends GetxService implements HomeService {
  /// Paged atom responses: `pages[0]` = page 1. When empty, every call
  /// returns an empty page (previous behavior).
  final List<List<AtomModel>> pages = [];

  /// Every requested page number, in call order (pagination assertions).
  final List<int?> requestedPages = [];

  /// Every requested category id, in call order (filter assertions).
  final List<String?> requestedCategoryIds = [];

  /// When true, [getAtoms] throws - exercises load-more failure paths.
  bool throwOnGetAtoms = false;

  /// Every requested source, in call order (meetings-block assertions).
  final List<String?> requestedSources = [];

  @override
  Future<PaginatedResponse<AtomModel>> getAtoms({
    int? page,
    int? limit,
    String? search,
    String? status,
    String? source,
    String? categoryId,
  }) async {
    final current = page ?? 1;
    requestedPages.add(current);
    requestedCategoryIds.add(categoryId);
    requestedSources.add(source);

    if (throwOnGetAtoms) throw Exception('offline');

    if (pages.isEmpty) {
      return const PaginatedResponse<AtomModel>(
        records: [],
        message: 'Atoms fetched',
        statusCode: 200,
        success: true,
      );
    }

    final index = current - 1;
    final records = index >= 0 && index < pages.length
        ? pages[index]
        : <AtomModel>[];
    final hasNext = current < pages.length;

    return PaginatedResponse<AtomModel>(
      records: records,
      pagination: PaginationMeta(
        currentPage: current,
        totalPages: pages.length,
        totalCount: pages.fold(0, (sum, page) => sum + page.length),
        limit: limit ?? 20,
        nextPage: hasNext ? current + 1 : null,
        prevPage: current > 1 ? current - 1 : null,
      ),
      message: 'Atoms fetched',
      statusCode: 200,
      success: true,
    );
  }

  @override
  Future<ApiResponse<AtomModel>> getAtom(String id) async =>
      ApiResponse.success(
        message: 'Atom fetched',
        statusCode: 200,
        data: AtomModel.fromJson(const {}),
      );

  /// Every attach call as `[atomId, assetId]`, in order.
  final List<List<String>> attachedAssetCalls = [];

  @override
  Future<ApiResponse<AtomAssetModel>> attachAsset({
    required String atomId,
    required String assetId,
  }) async {
    attachedAssetCalls.add([atomId, assetId]);
    return ApiResponse.success(
      message: 'Asset attached',
      statusCode: 201,
      data: AtomAssetModel.fromJson(const {}),
    );
  }

  @override
  Future<ApiResponse<AtomModel>> renameAtom({
    required String atomId,
    required String title,
  }) async => ApiResponse.success(
    message: 'Atom renamed',
    statusCode: 200,
    data: AtomModel.fromJson(const {}),
  );

  @override
  Future<ApiResponse<AtomModel>> saveNote({
    required String atomId,
    required String note,
  }) async => ApiResponse.success(
    message: 'Note saved',
    statusCode: 200,
    data: AtomModel.fromJson(const {}),
  );

  /// Every category id sent to [setCategory], in call order (null = cleared).
  final List<String?> requestedCategoryUpdates = [];

  @override
  Future<ApiResponse<AtomModel>> setCategory({
    required String atomId,
    required String? categoryId,
  }) async {
    requestedCategoryUpdates.add(categoryId);
    return ApiResponse.success(
      message: 'Category updated',
      statusCode: 200,
      data: AtomModel.fromJson({
        ApiKeys.id: atomId,
        CategoryKeys.categoryId: ?categoryId,
      }),
    );
  }

  /// Every meeting-date value sent to [setMeetingDate], in call order
  /// (null = clear).
  final List<String?> requestedMeetingDates = [];

  @override
  Future<ApiResponse<AtomModel>> setMeetingDate({
    required String atomId,
    required String? meetingStartedAt,
  }) async {
    requestedMeetingDates.add(meetingStartedAt);
    return ApiResponse.success(
      message: 'Meeting date updated',
      statusCode: 200,
      data: AtomModel.fromJson({
        ApiKeys.id: atomId,
        // The real server always returns the atom's timestamps; the chip's
        // fallback relies on created_at.
        AtomKeys.createdAt: '2026-10-01T08:00:00Z',
        AtomKeys.updatedAt: '2026-10-01T08:00:00Z',
        AtomKeys.meetingStartedAt: ?meetingStartedAt,
      }),
    );
  }

  /// Canned speaker suggestions per atom id for [getSpeakerSuggestions].
  final Map<String, List<String>> speakerSuggestions = {};

  /// Every atom id sent to [getSpeakerSuggestions], in call order.
  final List<String> requestedSpeakerSuggestions = [];

  @override
  Future<List<String>> getSpeakerSuggestions(String atomId) async {
    requestedSpeakerSuggestions.add(atomId);
    return speakerSuggestions[atomId] ?? const <String>[];
  }

  /// Every (atomId, segments) payload sent to [updateTranscriptSegments],
  /// in call order (speaker-rename assertions).
  final List<List<Object>> transcriptUpdateCalls = [];

  @override
  Future<ApiResponse<AtomModel>> updateTranscriptSegments({
    required String atomId,
    required List<Map<String, dynamic>> segments,
  }) async {
    transcriptUpdateCalls.add([atomId, segments]);
    return ApiResponse.success(
      message: 'Transcript updated',
      statusCode: 200,
      data: AtomModel.fromJson({
        ApiKeys.id: atomId,
        AtomKeys.transcriptSegments: segments,
        AtomKeys.createdAt: '2026-10-01T08:00:00Z',
        AtomKeys.updatedAt: '2026-10-01T08:00:00Z',
      }),
    );
  }

  final List<Map<String, dynamic>> speakerAssignCalls = [];

  @override
  Future<ApiResponse<AtomModel>> assignSpeaker({
    required String atomId,
    required String oldSpeaker,
    required String newSpeaker,
    bool isOwner = false,
    String? email,
    String? contactId,
    int? segmentIndex,
    bool applyToAll = true,
  }) async {
    speakerAssignCalls.add({
      AtomKeys.atomId: atomId,
      AtomKeys.oldSpeaker: oldSpeaker,
      AtomKeys.newSpeaker: newSpeaker,
      AtomKeys.isOwner: isOwner,
      AtomKeys.email: ?email,
      AtomKeys.contactId: ?contactId,
      AtomKeys.segmentIndex: ?segmentIndex,
      AtomKeys.applyToAll: applyToAll,
    });
    return ApiResponse.success(
      message: 'Speaker assigned',
      statusCode: 200,
      data: AtomModel.fromJson({
        ApiKeys.id: atomId,
        AtomKeys.transcriptSegments: [
          {'speaker': newSpeaker, 'text': 'Hello'},
        ],
        AtomKeys.createdAt: '2026-10-01T08:00:00Z',
        AtomKeys.updatedAt: '2026-10-01T08:00:00Z',
      }),
    );
  }

  /// Every atom id sent to [deleteAtom], in call order.
  final List<String> deletedAtomIds = [];

  /// When true, [deleteAtom] throws - exercises the failure path.
  bool throwOnDelete = false;

  @override
  Future<ApiResponse<dynamic>> deleteAtom(String atomId) async {
    if (throwOnDelete) throw Exception('offline');
    deletedAtomIds.add(atomId);
    return ApiResponse.success(message: 'Deleted', statusCode: 200);
  }

  @override
  Future<ApiResponse<AtomRecapModel>> getRecap({String period = 'week'}) async =>
      ApiResponse.success(
        message: 'Recap loaded',
        statusCode: 200,
        data: AtomRecapModel(
          period: period,
          periodLabel: period,
          atomsCount: 0,
          meetingsCount: 0,
          notesCount: 0,
          totalMinutes: 0,
          uniquePeopleCount: 0,
          personaKey: 'fresh_start',
        ),
      );

  @override
  Future<ApiResponse<PrepBriefModel>> getPrepBrief({
    required String title,
    List<String> contacts = const [],
    String? startAt,
  }) async => ApiResponse.success(
    message: 'Prep brief loaded',
    statusCode: 200,
    data: PrepBriefModel(title: title, hasHistory: false),
  );

  final List<Map<String, dynamic>> fakeReminders = [];

  @override
  Future<ApiResponse<List<Map<String, dynamic>>>> getReminders({
    String status = 'confirmed',
  }) async => ApiResponse.success(
    message: 'Reminders loaded',
    statusCode: 200,
    data: List<Map<String, dynamic>>.from(fakeReminders),
  );

  @override
  Future<ApiResponse<AtomModel>> toggleReminder({
    required String atomId,
    required String reminderId,
    required bool completed,
  }) async => updateReminder(
    atomId: atomId,
    reminderId: reminderId,
    completed: completed,
  );

  final List<Map<String, dynamic>> recordedReminderUpdates = [];
  final List<Map<String, dynamic>> recordedReminderConfirms = [];

  @override
  Future<ApiResponse<AtomModel>> updateReminder({
    required String atomId,
    required String reminderId,
    bool? completed,
    String? status,
    String? title,
    String? dueAtUtc,
  }) async {
    recordedReminderUpdates.add({
      'atom_id': atomId,
      'reminder_id': reminderId,
      'completed': ?completed,
      'status': ?status,
      'title': ?title,
      'due_at': ?dueAtUtc,
    });
    return ApiResponse.success(
      message: 'Reminder updated',
      statusCode: 200,
      data: AtomModel.fromJson({
        ApiKeys.id: atomId,
        AtomKeys.createdAt: '2026-10-01T08:00:00Z',
        AtomKeys.updatedAt: '2026-10-01T08:00:00Z',
      }),
    );
  }

  @override
  Future<ApiResponse<AtomModel>> confirmReminders({
    required String atomId,
    List<String>? confirmIds,
    List<String>? dismissIds,
  }) async {
    recordedReminderConfirms.add({
      'atom_id': atomId,
      'confirm_ids': ?confirmIds,
      'dismiss_ids': ?dismissIds,
    });
    return ApiResponse.success(
      message: 'Reminders confirmed',
      statusCode: 200,
      data: AtomModel.fromJson({
        ApiKeys.id: atomId,
        AtomKeys.createdAt: '2026-10-01T08:00:00Z',
        AtomKeys.updatedAt: '2026-10-01T08:00:00Z',
      }),
    );
  }

  @override
  Future<ApiResponse<FollowUpDraftModel>> generateFollowUpDraft({
    required String atomId,
  }) async => ApiResponse.success(
    message: 'Follow-up drafted',
    statusCode: 200,
    data: const FollowUpDraftModel(subject: '', body: ''),
  );

  @override
  Future<ApiResponse<AtomModel>> enableShare({required String atomId}) async =>
      ApiResponse.success(
        message: 'Sharing enabled',
        statusCode: 200,
        data: AtomModel.fromJson({
          ApiKeys.id: atomId,
          AtomKeys.shareToken: 'tok_test',
          AtomKeys.sharedAt: '2026-10-01T08:00:00Z',
          AtomKeys.createdAt: '2026-10-01T08:00:00Z',
          AtomKeys.updatedAt: '2026-10-01T08:00:00Z',
        }),
      );

  @override
  Future<ApiResponse<AtomModel>> revokeShare({required String atomId}) async =>
      ApiResponse.success(
        message: 'Sharing revoked',
        statusCode: 200,
        data: AtomModel.fromJson({
          ApiKeys.id: atomId,
          AtomKeys.createdAt: '2026-10-01T08:00:00Z',
          AtomKeys.updatedAt: '2026-10-01T08:00:00Z',
        }),
      );

  @override
  Future<ApiResponse<ContactDetailModel>> getContactDetail(
    String contactId,
  ) async => ApiResponse.success(
    message: 'Contact loaded',
    statusCode: 200,
    data: ContactDetailModel(
      id: contactId,
      displayName: 'Test Contact',
      email: 'test@example.com',
    ),
  );
}

/// Fake Recording Service avoiding network calls.
class FakeRecordingService extends GetxService implements RecordingService {
  int? lastUpdatedDurationSecs;
  int? lastFinishDurationSecs;

  /// Response returned by [finish] - tests can point it at a specific atom.
  ApiResponse<RecordingModel>? finishResponse;

  @override
  Future<ApiResponse<RecordingModel>> start(
    String title, {
    String? language,
    List<Map<String, dynamic>>? contacts,
  }) async =>
      ApiResponse.success(
        message: 'Recording started',
        statusCode: 201,
        data: RecordingModel.fromJson(const {}),
      );

  @override
  Future<ApiResponse<RecordingModel>> getRecording(String id) async =>
      ApiResponse.success(
        message: 'Recording fetched',
        statusCode: 200,
        data: RecordingModel.fromJson(const {}),
      );

  @override
  Future<ApiResponse<RecordingModel>> updateRecording(
    String id, {
    String? status,
    int? durationSecs,
  }) async {
    lastUpdatedDurationSecs = durationSecs;
    return ApiResponse.success(
      message: 'Recording updated',
      statusCode: 200,
      data: RecordingModel.fromJson(const {}),
    );
  }

  final List<Map<String, dynamic>> appendTranscriptCalls = [];
  final List<Map<String, dynamic>> registerSegmentCalls = [];

  @override
  Future<ApiResponse<Map<String, dynamic>>> appendTranscripts(
    String id, {
    required int sequenceIndex,
    String? text,
    int? startedAtSecs,
    int? endedAtSecs,
    List<Map<String, dynamic>>? segments,
  }) async {
    appendTranscriptCalls.add({
      'id': id,
      'sequenceIndex': sequenceIndex,
      'text': text,
      'startedAtSecs': startedAtSecs,
      'endedAtSecs': endedAtSecs,
      'segments': segments,
    });
    return ApiResponse.success(
      message: 'Transcript updated',
      statusCode: 200,
      data: {'next_sequence_index': sequenceIndex + 1},
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> registerSegment(
    String id, {
    required String assetId,
    required int sequenceIndex,
    int? durationSecs,
    int? startedAtSecs,
    int? endedAtSecs,
    bool isFinal = false,
  }) async {
    registerSegmentCalls.add({
      'id': id,
      'assetId': assetId,
      'sequenceIndex': sequenceIndex,
      'durationSecs': durationSecs,
      'startedAtSecs': startedAtSecs,
      'endedAtSecs': endedAtSecs,
      'isFinal': isFinal,
    });
    return ApiResponse.success(
      message: 'Segment recorded',
      statusCode: 200,
      data: {'recording_id': id, 'total_segments': registerSegmentCalls.length},
    );
  }

  @override
  Future<ApiResponse<RecordingModel>> finish(
    String id, {
    int? durationSecs,
    bool? hasAudio,
    bool? segmentsComplete,
    String? language,
    String? transcript,
    String? note,
    List<Map<String, dynamic>>? segments,
    List<Map<String, dynamic>>? contacts,
  }) async {
    lastFinishDurationSecs = durationSecs;
    return finishResponse ??
        ApiResponse.success(
          message: 'Recording finished',
          statusCode: 200,
          data: RecordingModel.fromJson(const {}),
        );
  }

  /// Records [reprocess] calls so tests can assert the retry path.
  final reprocessCalls = <String>[];
  final uploadFailedCalls = <Map<String, dynamic>>[];

  @override
  Future<ApiResponse<RecordingModel>> reprocess(String id) async {
    reprocessCalls.add(id);
    return ApiResponse.success(
      message: 'Summary is being generated again',
      statusCode: 200,
      data: RecordingModel.fromJson(const {}),
    );
  }

  @override
  Future<ApiResponse<RecordingModel>> reportUploadFailed(
    String id, {
    required String reason,
    int? statusCode,
    int? fileSizeBytes,
    int? durationSecs,
    bool? terminal,
  }) async {
    uploadFailedCalls.add({
      'id': id,
      'reason': reason,
      'statusCode': statusCode,
      'fileSizeBytes': fileSizeBytes,
      'durationSecs': durationSecs,
      'terminal': terminal,
    });
    return ApiResponse.success(
      message: 'Upload failure recorded',
      statusCode: 200,
      data: RecordingModel.fromJson(const {}),
    );
  }
}

/// Fake Speech Service avoiding native audio recorder / player channels.
class FakeSpeechService extends GetxService
    with WidgetsBindingObserver
    implements SpeechService {
  @override
  final RxBool isListening = false.obs;
  @override
  final RxBool isReconnectingCaptions = false.obs;
  @override
  final RxDouble voiceLevel = 0.0.obs;
  @override
  final RxBool isPlaying = false.obs;
  @override
  final RxString liveText = ''.obs;
  @override
  final RxList<LiveSpeakerSegment> liveSegments = <LiveSpeakerSegment>[].obs;

  @override
  bool get isListenSessionActive => isListening.value;

  @override
  bool get shouldAutoRecoverSpeechError => false;

  @override
  bool get isBusy => isListenSessionActive || isPlaying.value;

  @override
  String get sttLanguage => 'my-MM';

  @override
  final RxString recordingLanguage = ''.obs;

  @override
  String get activeRecordingLanguage => recordingLanguage.value.isNotEmpty
      ? recordingLanguage.value
      : sttLanguage;

  @override
  bool allowBackgroundListening = false;
  @override
  Future<void> Function()? beforeTtsPlayback;

  SocketMessage? lastSpeechEvent;
  ESpeechEventType? lastSpeechEventType;

  @override
  void onSpeechEvent(SocketMessage event, ESpeechEventType eventType) {
    lastSpeechEvent = event;
    lastSpeechEventType = eventType;
  }

  @override
  Future<ESpeechListenResult> startListening({
    String seed = '',
    String? capturePath,
    bool allowOfflineCapture = false,
    bool liveStt = true,
  }) async {
    isListening.value = true;
    return liveStt
        ? ESpeechListenResult.started
        : ESpeechListenResult.capturedOffline;
  }

  @override
  Future<bool> setLiveSttEnabled(bool enabled) async => enabled;

  @override
  Future<void> ensureLiveStreamHealthy() async {}

  @override
  Future<void> runWatchdogCheck({DateTime? now}) async {}

  @override
  void processAudioChunkForTest(Uint8List chunk) {}

  /// Path returned by [finishCapture] - tests set it to a real temp WAV file
  /// so the captured-length logic can be exercised.
  String? captureResultPath;

  @override
  Future<String?> finishCapture() async => captureResultPath;

  String? rotateCaptureResultPath;

  @override
  Future<String?> rotateCapture(String nextPath) async => rotateCaptureResultPath;

  @override
  Future<void> openCaptureForTest(String path) async {}

  @override
  void writeCaptureForTest(Uint8List chunk) {}

  @override
  Future<void> stopListening({Duration? finalPhraseGrace}) async {
    isListening.value = false;
  }

  @override
  Future<void> cancelListening() async {
    isListening.value = false;
  }

  @override
  Future<void> stopPlayback() async {
    isPlaying.value = false;
  }

  @override
  Future<void> playUrl(String url) async {
    isPlaying.value = true;
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> textToSpeech(
    String messageId, {
    bool showLoading = false,
  }) async {
    return ApiResponse.success(
      message: 'TTS generation started',
      statusCode: 200,
      data: {SpeechKeys.messageId: messageId},
    );
  }

  @override
  Future<ApiResponse<String>> speechToTextFromFile(
    dynamic audioBytes, {
    String filename = 'audio.wav',
    bool showLoading = true,
    String? language,
  }) async {
    return ApiResponse.success(
      message: 'STT complete',
      statusCode: 200,
      data: 'mock transcription',
    );
  }

  @override
  Future<ApiResponse<String>> speechToTextFromUrl(
    String audioUrl, {
    bool showLoading = true,
    String? language,
  }) async {
    return ApiResponse.success(
      message: 'STT complete',
      statusCode: 200,
      data: 'mock transcription',
    );
  }
}

/// In-memory fake NetworkService for unit and widget tests.
class FakeNetworkService extends GetxService implements NetworkService {
  @override
  final bool autoInit = false;

  @override
  final RxBool isOnline = true.obs;

  @override
  final RxBool isBannerVisible = false.obs;

  @override
  final RxBool isRestored = false.obs;

  @override
  void onInit() {}

  @override
  void onClose() {}

  @override
  void initConnectivity([dynamic customConnectivity]) {}

  @override
  void handleInitialConnectivity(dynamic results) {}

  @override
  void handleConnectivityChange(dynamic results) {}

  @override
  void simulateOffline() {
    isOnline.value = false;
    isRestored.value = false;
    isBannerVisible.value = true;
  }

  @override
  void simulateOnline() {
    isOnline.value = true;
    isRestored.value = true;
    isBannerVisible.value = true;
  }

  @override
  void reset() {
    isOnline.value = true;
    isBannerVisible.value = false;
    isRestored.value = false;
  }
}

/// Fake Permission Service.
class FakePermissionService extends PermissionService {
  bool allowedResult = true;
  bool ensureCameraResult = true;
  bool requestMicResult = true;
  bool promptSettingsCalled = false;
  bool promptPhotosCalled = false;

  @override
  void onInit() {}

  @override
  Future<bool> isAllowed(Permission permission) async => allowedResult;

  @override
  Future<bool> request(Permission permission) async => allowedResult;

  @override
  Future<bool> ensure(
    Permission permission, {
    required String title,
    required String message,
  }) async => allowedResult;

  @override
  Future<void> promptSettings({
    required String title,
    required String message,
  }) async {
    promptSettingsCalled = true;
  }

  @override
  Future<bool> requestMicrophone() async => requestMicResult;

  @override
  Future<void> promptMicrophoneSettings() async {
    promptSettingsCalled = true;
  }

  @override
  Future<bool> ensureCamera() async => ensureCameraResult;

  @override
  Future<void> promptPhotosSettings() async {
    promptPhotosCalled = true;
  }

  @override
  Future<void> promptPhotosIfDenied() async {
    if (!allowedResult) {
      promptPhotosCalled = true;
    }
  }
}

/// Fake Version Service.
class FakeVersionService extends VersionService {
  ApiResponse<VersionModel>? currentResponse;
  String? lastRequestedVersion;
  bool throwOnGet = false;

  @override
  void onInit() {}

  int? lastRequestedBuildNumber;

  @override
  Future<ApiResponse<VersionModel>> getCurrent({
    required String version,
    int? buildNumber,
  }) async {
    lastRequestedVersion = version;
    lastRequestedBuildNumber = buildNumber;
    if (throwOnGet) throw Exception('offline');
    return currentResponse ??
        ApiResponse.success(
          message: 'OK',
          statusCode: 200,
          data: VersionModel(id: 'av1', number: '1.0.0'),
        );
  }

  ApiResponse<UserVersionModel>? userVersionResponse;
  String? lastReportedVersion;
  int? lastReportedBuildNumber;
  bool throwOnReport = false;

  @override
  Future<ApiResponse<UserVersionModel>> reportUserVersion({
    required String version,
    required int buildNumber,
  }) async {
    lastReportedVersion = version;
    lastReportedBuildNumber = buildNumber;
    if (throwOnReport) throw Exception('offline');
    return userVersionResponse ??
        ApiResponse.success(
          message: 'OK',
          statusCode: 200,
          data: UserVersionModel(
            id: 'install_1',
            number: version,
            buildNumber: buildNumber,
            platform: 'android',
          ),
        );
  }
}

/// Fake Media Service.
class FakeMediaService extends MediaService {
  ApiResponse<AssetModel>? uploadResponse;
  PaginatedResponse<AssetModel>? assetsResponse;
  final Map<String, ApiResponse<MediaPlaybackModel>> playbackByAssetId = {};
  String? lastPlaybackAssetId;
  String? lastUploadedFilePath;
  String? lastUploadedType;
  String? lastUploadedAssetableType;
  String? lastUploadedAssetableId;
  int? lastUploadedDurationSecs;
  String? lastAssetsType;
  int? lastAssetsPage;
  int? lastAssetsLimit;

  /// Every uploaded file path, in call order.
  final List<String> uploadedFilePaths = [];

  /// Every uploaded filename (may be null), in call order.
  final List<String?> uploadedFilenames = [];

  @override
  void onInit() {}

  @override
  Future<ApiResponse<MediaPlaybackModel>> getAssetPlayback(
    String assetId,
  ) async {
    lastPlaybackAssetId = assetId;
    return playbackByAssetId[assetId] ??
        ApiResponse.error(message: 'Playback unavailable', statusCode: 404);
  }

  @override
  Future<PaginatedResponse<AssetModel>> getAssets({
    String? type,
    int page = 1,
    int limit = 10,
  }) async {
    lastAssetsType = type;
    lastAssetsPage = page;
    lastAssetsLimit = limit;
    return assetsResponse ??
        const PaginatedResponse<AssetModel>(
          records: [],
          message: 'OK',
          statusCode: 200,
          success: true,
        );
  }

  @override
  Future<ApiResponse<AssetModel>> uploadImage({
    required String filePath,
    String? filename,
    String? type,
    String? assetableType,
    String? assetableId,
    int? durationSecs,
    String? folder,
    String? title,
    String? description,
    Progress? uploadProgress,
    bool showLoading = true,
  }) async {
    lastUploadedFilePath = filePath;
    lastUploadedType = type;
    lastUploadedAssetableType = assetableType;
    lastUploadedAssetableId = assetableId;
    lastUploadedDurationSecs = durationSecs;
    uploadedFilePaths.add(filePath);
    uploadedFilenames.add(filename);

    return uploadResponse ??
        ApiResponse.success(
          message: 'Uploaded',
          statusCode: 200,
          data: AssetModel(
            id: 'a1',
            name: 'avatar.png',
            url: 'https://example.com/avatar.png',
            type: type ?? 'avatar',
            source: AssetKeys.sourceUpload,
            sizeBytes: 1024,
            format: 'png',
            assetableType: assetableType ?? 'User',
            assetableId: assetableId ?? 'u1',
          ),
          meta: const {
            AssetKeys.storageDetails: {
              AssetKeys.storageKey: 'avatars/a1.png',
              AssetKeys.bytes: 1024,
              AssetKeys.format: 'png',
            },
          },
        );
  }
}

/// Lightweight offline download double for controller unit tests.
class FakeMediaDownloadService extends MediaDownloadService {
  bool clearedAll = false;
  Exception? downloadError;

  @override
  void onInit() {}

  @override
  Future<void> initializeDownloader() async {}

  @override
  Future<void> downloadAsset(AssetModel asset) async {
    if (downloadError != null) throw downloadError!;
    entries[asset.id] = MediaDownloadModel(
      assetId: asset.id,
      state: EMediaDownloadState.ready,
      progress: 1,
      title: asset.displayTitle,
      mediaFormat: asset.format,
      mediaPath: '${asset.id}.enc',
      downloadedAt: DateTime.now(),
    );
    entries.refresh();
  }

  @override
  Future<void> cancelDownload(String assetId) async {
    entries.remove(assetId);
    entries.refresh();
  }

  @override
  Future<void> pauseDownload(String assetId) async {
    final entry = entries[assetId];
    if (entry == null) return;
    entries[assetId] = entry.copyWith(state: EMediaDownloadState.paused);
    entries.refresh();
  }

  @override
  Future<void> resumeDownload(String assetId) async {
    final entry = entries[assetId];
    if (entry == null) return;
    entries[assetId] = entry.copyWith(state: EMediaDownloadState.downloading);
    entries.refresh();
  }

  @override
  Future<void> deleteDownload(String assetId) async {
    entries.remove(assetId);
    entries.refresh();
  }

  @override
  Future<void> clearAllDownloads() async {
    entries.clear();
    entries.refresh();
    clearedAll = true;
  }
}

/// Lightweight audio player double for controller unit tests.
class FakeAudioPlayerService extends AudioPlayerService {
  bool playResult = true;
  int? lastPlayedIndex;
  int? lastQueueIndex;

  @override
  void onInit() {}

  @override
  Future<void> setAssets(List<AssetModel> next) async {
    assets.assignAll(next);
  }

  @override
  Future<bool> playQueueAt(int index) async {
    lastQueueIndex = index;
    if (index < 0 || index >= queue.length) return false;
    queueIndex.value = index;
    final asset = queue[index];

    if (asset.isAudioMedia) {
      final audioIndex = assets.indexWhere((item) => item.id == asset.id);
      if (audioIndex < 0) return false;
      return play(audioIndex);
    }

    if (asset.isVideoMedia && Get.isRegistered<VideoPlayerService>()) {
      final video = Get.find<VideoPlayerService>();
      final videoIndex = video.assets.indexWhere((item) => item.id == asset.id);
      if (videoIndex < 0) return false;
      return video.play(videoIndex);
    }

    return false;
  }

  @override
  Future<bool> play([int? index]) async {
    if (assets.isEmpty) return true;
    lastPlayedIndex = (index ?? currentIndex.value).clamp(0, assets.length - 1);
    hasSession.value = true;
    currentIndex.value = lastPlayedIndex!;
    return playResult;
  }

  @override
  Future<bool> toggle() async => playResult;
}

/// Lightweight video player double for controller unit tests.
class FakeVideoPlayerService extends VideoPlayerService {
  bool playResult = true;
  int? lastPlayedIndex;
  bool toggleCalled = false;

  @override
  Future<void> setAssets(List<AssetModel> next) async {
    assets.assignAll(next);
  }

  @override
  Future<bool> play(int index) async {
    if (assets.isEmpty) return true;
    lastPlayedIndex = index.clamp(0, assets.length - 1);
    hasSession.value = true;
    currentIndex.value = lastPlayedIndex!;
    return playResult;
  }

  @override
  Future<void> toggle() async {
    toggleCalled = true;
  }
}

/// Fake Profile Service.
class FakeProfileService extends ProfileService {
  ApiResponse<UserModel>? updateResponse;
  UpdateUserRequest? lastUpdateRequest;

  @override
  void onInit() {}

  @override
  Future<ApiResponse<UserModel>> updateCurrentUser(
    UpdateUserRequest request,
  ) async {
    lastUpdateRequest = request;
    return updateResponse ??
        ApiResponse.success(
          message: 'Profile updated',
          statusCode: 200,
          data: UserModel(
            id: 'u1',
            name: request.name,
            username: request.username,
            email: 'test@example.com',
            photo: 'https://example.com/new_avatar.png',
          ),
        );
  }
}

/// Fake Category Service - in-memory taxonomy for chips / pickers / admin UI.
class FakeCategoryService extends CategoryService {
  @override
  void onInit() {}

  /// Categories returned by [refresh]; set before use in tests.
  List<CategoryModel> seed = [];

  bool iamIsAdmin = false;
  bool iamLoaded = false;

  @override
  Future<ApiResponse<List<CategoryModel>>> list() async => ApiResponse.success(
    message: 'Categories',
    statusCode: 200,
    data: categories.toList(),
  );

  @override
  Future<void> refresh() async {
    if (seed.isNotEmpty) categories.assignAll(seed);
  }

  @override
  Future<void> loadIam({bool force = false}) async {
    isAdmin.value = iamIsAdmin;
    iamLoaded = true;
  }

  @override
  Future<ApiResponse<CategoryModel>> create(String name) async {
    final model = CategoryModel(id: 'cat-${categories.length + 1}', name: name);
    categories.add(model);
    return ApiResponse.success(
      message: 'Created',
      statusCode: 201,
      data: model,
    );
  }

  @override
  Future<ApiResponse<CategoryModel>> delete(String id) async {
    categories.removeWhere((category) => category.id == id);
    return ApiResponse.success(
      message: 'Deleted',
      statusCode: 200,
      data: CategoryModel(id: id, name: ''),
    );
  }
}
