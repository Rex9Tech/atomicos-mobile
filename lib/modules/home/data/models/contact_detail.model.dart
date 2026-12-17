import 'package:atomicos_mobile/constants/constants.dart';

/// Full contact profile with linked meetings, notes, and files returned by
/// `GET /v1/contacts/:id`.
class ContactDetailModel {
  final String id;
  final String displayName;
  final String email;
  final String? avatarUrl;
  final bool isLinked;
  final bool hasVoiceProfile;
  final String? lastMetAt;
  final int atomsCount;
  final List<ContactLinkedAtomModel> atoms;

  const ContactDetailModel({
    required this.id,
    required this.displayName,
    required this.email,
    this.avatarUrl,
    this.isLinked = false,
    this.hasVoiceProfile = false,
    this.lastMetAt,
    this.atomsCount = 0,
    this.atoms = const [],
  });

  factory ContactDetailModel.fromJson(Map<String, dynamic> json) {
    final rawAtoms = json['atoms'];
    final parsedAtoms = rawAtoms is List
        ? rawAtoms
              .whereType<Map>()
              .map(
                (e) =>
                    ContactLinkedAtomModel.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList(growable: false)
        : const <ContactLinkedAtomModel>[];

    final rawName = (json[AtomKeys.displayName]?.toString() ?? '').trim();
    final email = (json[AtomKeys.email]?.toString() ?? '').trim().toLowerCase();

    return ContactDetailModel(
      id: json[ApiKeys.id]?.toString() ?? '',
      displayName: rawName.isNotEmpty ? rawName : email,
      email: email,
      avatarUrl: json[AtomKeys.avatarUrl]?.toString(),
      isLinked: json[AtomKeys.linked] == true,
      hasVoiceProfile: json[AtomKeys.hasVoiceProfile] == true,
      lastMetAt: json['last_met_at']?.toString(),
      atomsCount: (json['atoms_count'] as num?)?.toInt() ?? parsedAtoms.length,
      atoms: parsedAtoms,
    );
  }
}

/// Compact atom summary listed inside [ContactDetailModel].
class ContactLinkedAtomModel {
  final String id;
  final String title;
  final String source;
  final String status;
  final int? durationSecs;
  final String? meetingStartedAt;
  final String? createdAt;
  final String? categoryId;
  final String? spaceName;

  const ContactLinkedAtomModel({
    required this.id,
    required this.title,
    required this.source,
    required this.status,
    this.durationSecs,
    this.meetingStartedAt,
    this.createdAt,
    this.categoryId,
    this.spaceName,
  });

  String? get displayDateIso =>
      (meetingStartedAt != null && meetingStartedAt!.isNotEmpty)
      ? meetingStartedAt
      : createdAt;

  factory ContactLinkedAtomModel.fromJson(Map<String, dynamic> json) {
    return ContactLinkedAtomModel(
      id: json[ApiKeys.id]?.toString() ?? '',
      title: json[AtomKeys.title]?.toString() ?? '',
      source: json[AtomKeys.source]?.toString() ?? 'note',
      status: json[AtomKeys.status]?.toString() ?? '',
      durationSecs: (json[AtomKeys.durationSecs] as num?)?.toInt(),
      meetingStartedAt: json[AtomKeys.meetingStartedAt]?.toString(),
      createdAt: json['created_at']?.toString(),
      categoryId: json[CategoryKeys.categoryId]?.toString(),
      spaceName: json['space_name']?.toString(),
    );
  }
}
