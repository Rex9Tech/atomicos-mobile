// lib/constants/storage.constants.dart

/// Centralized local storage keys matching rexone-web StorageKeys.
/// Prevents cross-platform state divergence and typo-related bugs.
class StorageKeys {
  const StorageKeys._();

  // Core Shared Keys (matching web StorageKeys exactly)
  static const locale = 'locale';
  static const token = 'token';
  static const user = 'user';
  static const theme = 'theme';
  static const continueUrl = 'continueUrl';

  // Mobile-specific session & navigation keys
  static const routes = 'routes';
  static const userEmail = 'user_email';
  static const remainingAttempts = 'remainingAttempts';
  static const hasFailureHistory = 'hasFailureHistory';
  static const skipPremium = 'skip_premium';
  static const audioSession = 'audio_session';
  static const mediaDownloads = 'media_downloads';
  static const mediaUploads = 'media_uploads';

  // Background recording crash recovery & offline sync queue
  static const activeRecordingCheckpoint = 'active_recording_checkpoint';
  static const pendingRecordings = 'pending_recordings';

  // Live recording language (SpeechService)
  static const recordingLanguage = 'recording_language';

  // Live captions panel visibility on the recording sheet
  static const captionsVisible = 'captions_visible';

  // Device-calendar sync
  static const calendarTarget = 'calendar_target';
  static const calendarLinks = 'calendar_event_links';
  static const calendarConnected = 'calendar_connected';
  static const calendarSelectedIds = 'calendar_selected_ids';
  static const calendarOwnerUserId = 'calendar_owner_user_id';
  static const calendarAllMode = 'calendar_all_mode';
  static const calendarExplicitlyDisconnected = 'calendar_explicitly_disconnected';

  // Meeting reminders & onboarding
  static const welcomeIntroSeen = 'welcome_intro_seen';
  static const pendingWelcomeIntro = 'pending_welcome_intro';
  static const meetingReminders = 'meeting_reminders';
  static const triggeredOfflineReminders = 'triggered_offline_reminders';
  static const nextMeetingPrompts = 'next_meeting_prompts';
  static const meetingAlertsEnabled = 'meeting_alerts_enabled';
  static const meetingAlertLeadMinutes = 'meeting_alert_lead_minutes';
  static const dismissedMissedMeetings = 'dismissed_missed_meetings';

  // Offline structured data cache (past atoms, categories, recap analytics)
  static const offlineAtomsCache = 'offline_atoms_cache';
  static const offlineCategoriesCache = 'offline_categories_cache';
  static const offlineRecapCache = 'offline_recap_cache';
}
