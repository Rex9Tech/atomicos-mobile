// lib/routes/server_routes.dart

class ServerRoutes {
  static const String apiVersion = '/v1';

  /// Helper to prefix versioned API routes with [apiVersion].
  /// Change [apiVersion] or override to easily replace versions.
  static String api(String path) => '$apiVersion$path';

  /// Helper to prefix versioned Admin API routes.
  static String adminApi(String path) => '$apiVersion/admin$path';

  // ============================================================
  // PUBLIC SERVER ROUTES (Authentication - Unversioned)
  // ============================================================
  static const String peekUser = '/peek';
  static const String signIn = '/signin';
  static const String signInWithToken = '/signin/token';
  static const String signInWithGoogle = '/signin/google';
  static const String signInGoogleComplete = '/signin/google/complete';
  static const String signUp = '/signup';
  static const String sendConfirmationCode = '/confirmation/send_code';
  static const String confirmCode = '/confirmation/confirm_code';
  static const String forgotPassword = '/password/forgot';
  static const String resetPassword = '/password/reset';

  // ============================================================
  // PROTECTED SERVER ROUTES (Authentication - Unversioned)
  // ============================================================
  static const String signOut = '/signout';

  // ============================================================
  // PROTECTED VERSIONED ROUTES (/v1/...)
  // ============================================================

  // Telemetry & Logs
  static String get clientLogs => api('/client/logs');

  // App versions
  static String get currentVersion => api('/client/versions/current');
  static String get userVersion => api('/client/versions/user-version');

  // Users
  static String get currentUser => api('/users/current');
  static String get currentUserIam => api('/users/current/iam');

  // Media - the core serves uploads at /v1/media/upload (assets#create_upload).
  // '/assets/upload' does NOT exist: a Sept-2026 rename (bed242f) slipped in
  // unpaired and broke every mobile upload with a 404 "Not Found". Do not
  // reintroduce it.
  static String get uploadAsset => api('/media/upload');
  static String get assetUploadsInit => api('/assets/uploads/init');
  static String assetUploadParts(String id) => api('/assets/uploads/$id/parts');
  static String assetUploadComplete(String id) =>
      api('/assets/uploads/$id/complete');
  static String assetUploadAbort(String id) => api('/assets/uploads/$id');
  static String get assets => api('/assets');
  static String assetPlayback(String id) => api('/assets/$id/playback');

  // Accesses
  static String get accesses => api('/accesses');
  static String get activeAccesses => api('/accesses/active');
  static String get checkAccesses => api('/accesses/check');

  // Payments
  static String get paymentSession => api('/payment/session');
  static String paymentSessionStatus(String sessionId) =>
      api('/payment/session/$sessionId');
  static String paymentMmpaySessionStatus(String orderId) =>
      api('/payment/mmpay/session/$orderId');
  static String get paymentProducts => api('/payment/products');
  static String get paymentSubscriptions => api('/payment/subscriptions');
  static String paymentSubscriptionCancel(String id) =>
      api('/payment/subscriptions/$id/cancel');
  static String paymentSubscriptionResume(String id) =>
      api('/payment/subscriptions/$id/resume');
  static String get paymentPurchases => api('/payment/purchases');
  static String get paymentCouponsValidate => api('/payment/coupons/validate');
  static String get paymentVerify => api('/payment/verify');

  // AI
  static String get aiChat => api('/ai/chat');
  static String get aiVoiceCommand => api('/ai/voice-command');
  static String get aiHistory => api('/ai/history');
  static String get aiPresets => api('/ai/presets');
  static String get aiClear => api('/ai/clear');
  static String get aiRename => api('/ai/rename');
  static String get aiRooms => api('/ai/rooms');
  static String aiDeleteRoom(String id) => api('/ai/rooms/$id');
  static String chatRoom(String id) => api('/chat/rooms/$id');
  static String get aiSummarize => api('/ai/summarize');
  static String get aiTranslate => api('/ai/translate');
  static String get aiAnalyze => api('/ai/analyze');
  static String get aiDecisions => api('/ai/decisions');
  static String get aiTasks => api('/ai/tasks');
  static String get aiReport => api('/ai/report');

  // Atoms
  static String get atoms => api('/atoms');
  static String atomDetail(String id) => api('/atoms/$id');
  static String get atomFromNote => api('/atoms/from-note');
  static String get atomFromUrl => api('/atoms/from-url');
  static String get atomFromAsset => api('/atoms/from-asset');
  static String get atomFromShare => api('/atoms/from-share');
  static String atomAssets(String id) => api('/atoms/$id/assets');
  static String atomSpeakerSuggestions(String id) =>
      api('/atoms/$id/speaker-suggestions');
  static String atomAssignSpeaker(String id) => api('/atoms/$id/speakers/assign');
  static String get atomRecap => api('/atoms/recap');
  static String get atomReminders => api('/atoms/reminders');
  static String get atomPrepBrief => api('/atoms/prep-brief');
  static String atomRemindersConfirm(String atomId) =>
      api('/atoms/$atomId/reminders/confirm');
  static String atomReminder(String atomId, String reminderId) =>
      api('/atoms/$atomId/reminders/$reminderId');
  static String atomFollowUpDraft(String id) =>
      api('/atoms/$id/follow-up-draft');
  static String atomShare(String id) => api('/atoms/$id/share');

  // ===== CATEGORIES =====
  static String get categories => api('/categories');
  static String category(String id) => api('/categories/$id');
  static String get adminCategories => adminApi('/categories');
  static String adminCategory(String id) => adminApi('/categories/$id');

  // Recordings
  static String get recordings => api('/recordings');
  static String recordingDetail(String id) => api('/recordings/$id');
  static String recordingTranscripts(String id) =>
      api('/recordings/$id/transcripts');
  static String recordingSegments(String id) =>
      api('/recordings/$id/segments');
  static String recordingFinish(String id) => api('/recordings/$id/finish');
  static String recordingReprocess(String id) =>
      api('/recordings/$id/reprocess');
  static String recordingUploadFailed(String id) =>
      api('/recordings/$id/upload-failed');

  // Speech service api
  static String get textToSpeech => api('/speech/tts');
  static String get speechToText => api('/speech/stt');
  // Settings
  static String get publicSettings => api('/settings/public');
  static String get settingsPreferences => api('/settings/preferences');

  // Feedback
  static String get feedbacks => api('/feedbacks');

  // Notifications
  static String get notifications => api('/notifications');
  static String get unreadNotificationsCount =>
      api('/notifications/unread_count');
  static String readNotification(String id) => api('/notifications/$id/read');
  static String get readAllNotifications => api('/notifications/read_all');
  static String deleteNotification(String id) => api('/notifications/$id');

  // Admin API
  static String get adminUsers => adminApi('/users');
  static String get adminFeedbacks => adminApi('/feedbacks');
  static String get adminNotifications => adminApi('/notifications');
  static String get adminNotificationsDispatch =>
      adminApi('/notifications/dispatch');
}
