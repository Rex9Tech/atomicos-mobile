/// Request/response keys for the Atom domain endpoints.
class AtomKeys {
  const AtomKeys._();

  static const atom = 'atom';
  static const title = 'title';
  static const atomId = 'atom_id';
  static const atomTitle = 'atom_title';
  static const meetingStartedAt = 'meeting_started_at';
  static const meetingEndedAt = 'meeting_ended_at';
  static const reminders = 'reminders';
  static const smartNotes = 'smart_notes';
  static const source = 'source';
  static const status = 'status';
  static const durationSecs = 'duration_secs';
  static const participantsCount = 'participants_count';
  static const summaryBlocks = 'summary_blocks';
  static const transcriptSegments = 'transcript_segments';
  static const entities = 'entities';
  static const note = 'note';
  static const roomId = 'room_id';
  static const recordingStatus = 'recording_status';
  static const recordingId = 'recording_id';
  static const metadata = 'metadata';
  static const assets = 'assets';
  static const search = 'search';
  static const text = 'text';
  static const url = 'url';
  static const assetId = 'asset_id';
  static const language = 'language';
  static const createdAt = 'created_at';
  static const updatedAt = 'updated_at';
  static const shareToken = 'share_token';
  static const sharedAt = 'shared_at';
  static const shareUrl = 'share_url';
  static const completed = 'completed';
  static const recap = 'recap';
  static const prepBrief = 'prep_brief';
  static const draft = 'draft';
  static const subject = 'subject';
  static const body = 'body';
  static const period = 'period';
  static const contacts = 'contacts';
  static const contactId = 'contact_id';
  static const displayName = 'display_name';
  static const email = 'email';
  static const avatarUrl = 'avatar_url';
  static const rsvpStatus = 'rsvp_status';
  static const speakerLabel = 'speaker_label';
  static const linked = 'linked';
  static const hasVoiceProfile = 'has_voice_profile';
  static const oldSpeaker = 'old_speaker';
  static const newSpeaker = 'new_speaker';
  static const isOwner = 'is_owner';
  static const segmentIndex = 'segment_index';
  static const applyToAll = 'apply_to_all';
  static const kind = 'kind';
  static const isCurrentUser = 'is_current_user';
  static const startAt = 'start_at';
  static const reminderId = 'reminder_id';
  static const remindAt = 'remind_at';
  static const confirmIds = 'confirm_ids';
  static const dismissIds = 'dismiss_ids';
  static const failureReason = 'failure_reason';
  static const diarized = 'diarized';
  static const diarizationQueued = 'diarization_queued';
  static const dueAt = 'due_at';
  static const openActions = 'open_actions';
  static const relatedAtoms = 'related_atoms';
  static const hasHistory = 'has_history';
  static const summary = 'summary';
  static const tasks = 'tasks';
  static const bullets = 'bullets';
  static const date = 'date';
  static const count = 'count';
  static const atomsCount = 'atoms_count';
  static const periodLabel = 'period_label';
  static const meetingsCount = 'meetings_count';
  static const notesCount = 'notes_count';
  static const totalMinutes = 'total_minutes';
  static const busiestWeekday = 'busiest_weekday';
  static const uniquePeopleCount = 'unique_people_count';
  static const topPeople = 'top_people';
  static const topOrganizations = 'top_organizations';
  static const topKeywords = 'top_keywords';
  static const topNeuron = 'top_neuron';
  static const personaKey = 'persona_key';

  // Asset sub-fields (nested under `assets`)
  static const name = 'name';
  static const type = 'type';
  static const format = 'format';
  static const sizeBytes = 'size_bytes';
}

/// Canonical server `Atom::Metadata#failure_reason` values.
class AtomFailureReasons {
  const AtomFailureReasons._();

  static const insufficientCredits = 'insufficient_credits';
}

/// Canonical confirmation lifecycle states for AI-extracted reminders.
class AtomReminderStatuses {
  const AtomReminderStatuses._();

  static const proposed = 'proposed';
  static const confirmed = 'confirmed';
  static const dismissed = 'dismissed';
}

/// Canonical kinds for AI-extracted reminders.
class AtomReminderKinds {
  const AtomReminderKinds._();

  static const meeting = 'meeting';
  static const task = 'task';
}
