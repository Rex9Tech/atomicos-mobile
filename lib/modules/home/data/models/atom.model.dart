import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/models/models.dart';

class AtomAssetModel {
  final String id;
  final String name;
  final String? title;
  final String url;
  final String type;
  final String format;
  final int? sizeBytes;
  final String status;
  final String? extractedText;

  const AtomAssetModel({
    required this.id,
    required this.name,
    this.title,
    required this.url,
    required this.type,
    required this.format,
    this.sizeBytes,
    this.status = '',
    this.extractedText,
  });

  String get readableTitle => AssetModel.cleanTitle(
    title: title,
    name: name,
    format: format,
    type: type,
  );

  /// The raw recording this atom was created from - it belongs in the player
  /// card, not the supporting-files list. Audio attached on purpose
  /// (`type: attachment`) still counts as a file.
  bool get isSourceRecording {
    final t = type.toLowerCase();
    final f = format.toLowerCase();
    return t != 'attachment' && (t == 'audio' || f == 'audio');
  }

  factory AtomAssetModel.fromJson(Map<String, dynamic> json) {
    return AtomAssetModel(
      id: json[ApiKeys.id]?.toString() ?? '',
      name: json[AtomKeys.name]?.toString() ?? '',
      title: json[AssetKeys.title]?.toString(),
      url: json[AtomKeys.url]?.toString() ?? '',
      type: json[AtomKeys.type]?.toString() ?? '',
      format: json[AtomKeys.format]?.toString() ?? '',
      sizeBytes: (json[AtomKeys.sizeBytes] as num?)?.toInt(),
      status: json[AtomKeys.status]?.toString() ?? '',
      extractedText: json['extracted_text']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      ApiKeys.id: id,
      AtomKeys.name: name,
      if (title != null) AssetKeys.title: title,
      AtomKeys.url: url,
      AtomKeys.type: type,
      AtomKeys.format: format,
      if (sizeBytes != null) AtomKeys.sizeBytes: sizeBytes,
      AtomKeys.status: status,
      if (extractedText != null) 'extracted_text': extractedText,
    };
  }
}

class AtomContactModel {
  final String id;
  final String contactId;
  final String displayName;
  final String email;
  final String? avatarUrl;
  final String source;
  final String? rsvpStatus;
  final String? speakerLabel;
  final bool isLinked;
  final bool hasVoiceProfile;

  const AtomContactModel({
    required this.id,
    required this.contactId,
    required this.displayName,
    required this.email,
    this.avatarUrl,
    this.source = 'calendar',
    this.rsvpStatus,
    this.speakerLabel,
    this.isLinked = false,
    this.hasVoiceProfile = false,
  });

  String get identityKey => email.trim().isNotEmpty
      ? email.trim().toLowerCase()
      : contactId.isNotEmpty
      ? contactId
      : displayName.trim().toLowerCase();

  factory AtomContactModel.fromJson(Map<String, dynamic> json) {
    final email = (json[AtomKeys.email]?.toString() ?? '').trim().toLowerCase();
    final rawName = (json[AtomKeys.displayName]?.toString() ?? '').trim();
    return AtomContactModel(
      id: json[ApiKeys.id]?.toString() ?? '',
      contactId: json[AtomKeys.contactId]?.toString() ?? '',
      displayName: rawName.isNotEmpty ? rawName : email,
      email: email,
      avatarUrl: json[AtomKeys.avatarUrl]?.toString(),
      source: json[AtomKeys.source]?.toString() ?? 'calendar',
      rsvpStatus: json[AtomKeys.rsvpStatus]?.toString(),
      speakerLabel: json[AtomKeys.speakerLabel]?.toString(),
      isLinked: json[AtomKeys.linked] == true,
      hasVoiceProfile: json[AtomKeys.hasVoiceProfile] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      ApiKeys.id: id,
      AtomKeys.contactId: contactId,
      AtomKeys.displayName: displayName,
      AtomKeys.email: email,
      if (avatarUrl != null) AtomKeys.avatarUrl: avatarUrl,
      AtomKeys.source: source,
      if (rsvpStatus != null) AtomKeys.rsvpStatus: rsvpStatus,
      if (speakerLabel != null) AtomKeys.speakerLabel: speakerLabel,
      AtomKeys.linked: isLinked,
      AtomKeys.hasVoiceProfile: hasVoiceProfile,
    };
  }
}

class AtomModel {
  final String id;
  final String title;
  final String source;
  final String status;
  final int? durationSecs;
  final int? participantsCount;
  final List<dynamic> summaryBlocks;
  final List<dynamic> transcriptSegments;
  final Map<String, dynamic> entities;
  final String? note;
  final String? roomId;
  final String? recordingStatus;

  /// The recording the atom was finished from (meeting flow) - retry target.
  /// Recordings use UUID string ids.
  final String? recordingId;
  final Map<String, dynamic> metadata;
  final List<AtomAssetModel> assets;
  final List<AtomContactModel> contacts;
  final String? categoryId;

  /// When this meeting started (ISO-8601, server-persisted) - auto-populated
  /// from recording start or edited from the details header.
  final String? meetingStartedAt;

  /// When this meeting ended (ISO-8601, server-persisted).
  final String? meetingEndedAt;
  final String? shareToken;
  final String? sharedAt;
  final String? shareUrl;
  final String createdAt;
  final String updatedAt;

  /// Multi-slot smart reminders resolved from the AI summary (`metadata['reminders']`).
  List<Map<String, dynamic>> get reminders {
    final raw = metadata[AtomKeys.reminders];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList(growable: false);
  }

  /// Compact AI-generated keynote phrases stored separately from manual [note].
  List<String> get smartNotes {
    final raw = metadata[AtomKeys.smartNotes];
    if (raw is! List) return const [];
    return raw
        .map((entry) => entry?.toString().trim() ?? '')
        .where((entry) => entry.isNotEmpty)
        .toList(growable: false);
  }

  /// AI-proposed reminders awaiting user confirmation or dismissal.
  List<Map<String, dynamic>> get proposedReminders => reminders
      .where(
        (item) =>
            item[AtomKeys.status]?.toString().toLowerCase() ==
            AtomReminderStatuses.proposed,
      )
      .toList(growable: false);

  /// User-confirmed (or legacy) active reminders, excluding dismissed ones.
  List<Map<String, dynamic>> get confirmedReminders => reminders
      .where((item) {
        final raw = item[AtomKeys.status]?.toString().toLowerCase();
        return raw != AtomReminderStatuses.proposed &&
            raw != AtomReminderStatuses.dismissed;
      })
      .toList(growable: false);

  /// True when this atom originated from a live or uploaded meeting recording.
  bool get isMeeting => source == 'meeting';

  /// True once full-audio speaker diarization has been applied to this atom.
  bool get isDiarized => metadata[AtomKeys.diarized] == true;

  /// True while post-finish multi-speaker diarization is queued or running.
  bool get isDiarizing =>
      isMeeting &&
      metadata[AtomKeys.diarizationQueued] == true &&
      !isDiarized;

  /// Extracted person names prioritizing synced contacts before falling
  /// back to entities and labeled transcript segments, ignoring generic labels.
  List<String> get peopleNames {
    final seen = <String>{};
    final result = <String>[];

    void consider(String? raw) {
      final clean = (raw ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
      if (clean.length < 2) return;
      if (isPlaceholderSpeaker(clean)) return;
      final lower = clean.toLowerCase();
      if (seen.add(lower)) {
        result.add(clean);
      }
    }

    if (contacts.isNotEmpty) {
      for (final contact in contacts) {
        consider(contact.displayName);
      }
      return result;
    }

    final rawPeople = entities['people'];
    if (rawPeople is List) {
      for (final entry in rawPeople) {
        consider(entry?.toString());
      }
    }
    for (final seg in transcriptSegments) {
      if (seg is Map) {
        consider(seg['speaker']?.toString());
      }
    }
    return result;
  }

  static bool isPlaceholderSpeaker(String? raw) {
    final clean = (raw ?? '').trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
    if (clean.isEmpty) return true;
    if (_ignoredSpeakerNames.contains(clean)) return true;
    if (RegExp(r'^(speaker|unknown|person|participant|voice)\s*\d*$').hasMatch(clean)) {
      return true;
    }
    return _animalPlaceholderRegex.hasMatch(clean);
  }

  static final RegExp _animalPlaceholderRegex = RegExp(
    r'^(blazing|burning|little|cosmic|swift|gentle|golden|mighty|clever|silver|brave|breezy|silent|bright|steady|wild)\s+'
    r'(fox|tiger|rabbit|panda|falcon|bear|otter|wolf|owl|dolphin|lion|koala|hawk|lynx|stag|heron)(\s+\d+)?$',
  );

  static const Set<String> _ignoredSpeakerNames = {
    'speaker',
    'unknown',
    'host',
    'guest',
    'user',
    'me',
    'bro',
    'narrator',
    'interviewer',
  };

  const AtomModel({
    required this.id,
    required this.title,
    required this.source,
    required this.status,
    this.durationSecs,
    this.participantsCount,
    this.summaryBlocks = const [],
    this.transcriptSegments = const [],
    this.entities = const {},
    this.note,
    this.roomId,
    this.recordingStatus,
    this.recordingId,
    this.metadata = const {},
    this.assets = const [],
    this.contacts = const [],
    this.categoryId,
    this.meetingStartedAt,
    this.meetingEndedAt,
    this.shareToken,
    this.sharedAt,
    this.shareUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AtomModel.fromJson(Map<String, dynamic> json) {
    final rawAssets = json[AtomKeys.assets];
    final assets = rawAssets is List
        ? rawAssets
              .whereType<Map>()
              .map((e) => AtomAssetModel.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : <AtomAssetModel>[];
    final rawContacts = json[AtomKeys.contacts];
    final contacts = rawContacts is List
        ? rawContacts
              .whereType<Map>()
              .map(
                (e) => AtomContactModel.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList(growable: false)
        : const <AtomContactModel>[];

    return AtomModel(
      id: json[ApiKeys.id]?.toString() ?? '',
      title: json[AtomKeys.title]?.toString() ?? '',
      source: json[AtomKeys.source]?.toString() ?? '',
      status: json[AtomKeys.status]?.toString() ?? '',
      durationSecs: _toInt(json[AtomKeys.durationSecs]),
      participantsCount: _toInt(json[AtomKeys.participantsCount]),
      summaryBlocks: json[AtomKeys.summaryBlocks] is List
          ? List<dynamic>.from(json[AtomKeys.summaryBlocks] as List)
          : const [],
      transcriptSegments: json[AtomKeys.transcriptSegments] is List
          ? List<dynamic>.from(json[AtomKeys.transcriptSegments] as List)
          : const [],
      entities: json[AtomKeys.entities] is Map
          ? Map<String, dynamic>.from(json[AtomKeys.entities] as Map)
          : const {},
      note: json[AtomKeys.note]?.toString(),
      roomId: json[AtomKeys.roomId]?.toString(),
      recordingStatus: json[AtomKeys.recordingStatus]?.toString(),
      recordingId: json[AtomKeys.recordingId]?.toString(),
      metadata: json[AtomKeys.metadata] is Map
          ? Map<String, dynamic>.from(json[AtomKeys.metadata] as Map)
          : const {},
      assets: assets,
      contacts: contacts,
      categoryId: json[CategoryKeys.categoryId]?.toString(),
      meetingStartedAt: json[AtomKeys.meetingStartedAt]?.toString(),
      meetingEndedAt: json[AtomKeys.meetingEndedAt]?.toString(),
      shareToken: json[AtomKeys.shareToken]?.toString(),
      sharedAt: json[AtomKeys.sharedAt]?.toString(),
      shareUrl: json[AtomKeys.shareUrl]?.toString(),
      createdAt: json[AtomKeys.createdAt]?.toString() ?? '',
      updatedAt: json[AtomKeys.updatedAt]?.toString() ?? '',
    );
  }

  static int? _toInt(dynamic v) =>
      v is int ? v : int.tryParse(v?.toString() ?? '');

  Map<String, dynamic> toJson() {
    return {
      ApiKeys.id: id,
      AtomKeys.title: title,
      AtomKeys.source: source,
      AtomKeys.status: status,
      if (durationSecs != null) AtomKeys.durationSecs: durationSecs,
      if (participantsCount != null)
        AtomKeys.participantsCount: participantsCount,
      AtomKeys.summaryBlocks: summaryBlocks,
      AtomKeys.transcriptSegments: transcriptSegments,
      if (entities.isNotEmpty) AtomKeys.entities: entities,
      if (note != null) AtomKeys.note: note,
      if (roomId != null) AtomKeys.roomId: roomId,
      if (recordingStatus != null) AtomKeys.recordingStatus: recordingStatus,
      if (recordingId != null) AtomKeys.recordingId: recordingId,
      AtomKeys.metadata: metadata,
      AtomKeys.assets: assets.map((a) => a.toJson()).toList(growable: false),
      if (contacts.isNotEmpty)
        AtomKeys.contacts: contacts.map((c) => c.toJson()).toList(growable: false),
      if (categoryId != null) CategoryKeys.categoryId: categoryId,
      if (meetingStartedAt != null) AtomKeys.meetingStartedAt: meetingStartedAt,
      if (meetingEndedAt != null) AtomKeys.meetingEndedAt: meetingEndedAt,
      if (shareToken != null) AtomKeys.shareToken: shareToken,
      if (sharedAt != null) AtomKeys.sharedAt: sharedAt,
      if (shareUrl != null) AtomKeys.shareUrl: shareUrl,
      AtomKeys.createdAt: createdAt,
      AtomKeys.updatedAt: updatedAt,
    };
  }

  static const Object _unset = Object();

  AtomModel copyWith({
    String? title,
    Object? categoryId = _unset,
  }) {
    return AtomModel(
      id: id,
      title: title ?? this.title,
      source: source,
      status: status,
      durationSecs: durationSecs,
      participantsCount: participantsCount,
      summaryBlocks: summaryBlocks,
      transcriptSegments: transcriptSegments,
      entities: entities,
      note: note,
      roomId: roomId,
      recordingStatus: recordingStatus,
      recordingId: recordingId,
      metadata: metadata,
      assets: assets,
      contacts: contacts,
      categoryId: identical(categoryId, _unset)
          ? this.categoryId
          : categoryId as String?,
      meetingStartedAt: meetingStartedAt,
      meetingEndedAt: meetingEndedAt,
      shareToken: shareToken,
      sharedAt: sharedAt,
      shareUrl: shareUrl,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// Returns a copy with [reminderId]'s completed state updated (optimistic UI).
  AtomModel withReminderCompleted(String reminderId, bool completed) {
    final nextReminders = reminders.map((item) {
      if (item[ApiKeys.id]?.toString() == reminderId) {
        return {...item, AtomKeys.completed: completed};
      }
      return item;
    }).toList(growable: false);

    return AtomModel(
      id: id,
      title: title,
      source: source,
      status: status,
      durationSecs: durationSecs,
      participantsCount: participantsCount,
      summaryBlocks: summaryBlocks,
      transcriptSegments: transcriptSegments,
      entities: entities,
      note: note,
      roomId: roomId,
      recordingStatus: recordingStatus,
      recordingId: recordingId,
      metadata: {...metadata, AtomKeys.reminders: nextReminders},
      assets: assets,
      contacts: contacts,
      categoryId: categoryId,
      meetingStartedAt: meetingStartedAt,
      meetingEndedAt: meetingEndedAt,
      shareToken: shareToken,
      sharedAt: sharedAt,
      shareUrl: shareUrl,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
