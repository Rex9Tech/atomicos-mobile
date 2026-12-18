/// Request/response keys for AI endpoints.
class AiKeys {
  const AiKeys._();

  static const message = 'message';
  static const messages = 'messages';
  static const processing = 'processing';
  static const roomTitle = 'room_title';
  static const roomId = 'room_id';
  static const messageId = 'message_id';
  static const title = 'title';
  static const room = 'room';
  static const role = 'role';
  static const content = 'content';
  static const metadata = 'metadata';
  static const messageCount = 'message_count';
  static const lastMessage = 'last_message';
  static const createdAt = 'created_at';
  static const updatedAt = 'updated_at';
  static const status = 'status';
  static const ttsStatus = 'tts_status';
  static const ttsError = 'tts_error';
  static const systemPrompt = 'system_prompt';
  static const calendarSnapshot = 'calendar_snapshot';
  static const temperature = 'temperature';
  static const maxTokens = 'max_tokens';
  static const error = 'error';
  static const assistantMessageId = 'assistant_message_id';
  static const usage = 'usage';
  static const model = 'model';
  static const splitId = 'split_id';
  static const chunkIndex = 'chunk_index';
  static const totalChunks = 'total_chunks';
  static const topic = 'topic';
  static const contextSummary = 'context_summary';
  static const assets = 'assets';
  static const url = 'url';
  static const type = 'type';
  static const audio = 'audio';
  static const tts = 'tts';
  static const name = 'name';
  static const format = 'format';
  static const extension = 'extension';
  static const sizeBytes = 'size_bytes';
  static const durationSecs = 'duration_secs';
  static const source = 'source';
  static const assetableType = 'assetable_type';
  static const assetableId = 'assetable_id';
  static const jobId = 'job_id';
  static const context = 'context';
  static const operationId = 'operation_id';
  static const operationType = 'operation_type';
  static const link = 'link';
  static const insufficientCredits = 'insufficient_credits';
  static const profileKey = 'profile_key';
  static const presets = 'presets';
  static const command = 'command';
  static const description = 'description';
  static const key = 'key';
  static const topicKey = 'topic_key';
  static const contactName = 'contact_name';
  static const createNew = 'create_new';
  static const scope = 'scope';
  static const search = 'search';
  static const isGeneral = 'is_general';
  static const transcript = 'transcript';
  static const action = 'action';
  static const prompt = 'prompt';
  static const route = 'route';
  static const label = 'label';
  static const targetId = 'target_id';
}

/// Canonical actions returned by `POST /v1/ai/voice-command`.
class AiVoiceCommandAction {
  const AiVoiceCommandAction._();

  static const ask = 'ask';
  static const startRecording = 'start_recording';
  static const openReminders = 'open_reminders';
  static const openContacts = 'open_contacts';
  static const openSearch = 'open_search';
  static const openSpace = 'open_space';
  static const openContact = 'open_contact';
  static const openAtom = 'open_atom';
}
