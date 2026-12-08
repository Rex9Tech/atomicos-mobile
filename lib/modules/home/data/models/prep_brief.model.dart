// lib/modules/home/data/models/prep_brief.model.dart
import 'package:atomicos_mobile/constants/constants.dart';

class PrepBriefActionItem {
  final String atomId;
  final String atomTitle;
  final String reminderId;
  final String title;
  final String? dueAt;

  const PrepBriefActionItem({
    required this.atomId,
    required this.atomTitle,
    required this.reminderId,
    required this.title,
    this.dueAt,
  });

  factory PrepBriefActionItem.fromJson(Map<String, dynamic> json) {
    return PrepBriefActionItem(
      atomId: json[AtomKeys.atomId]?.toString() ?? '',
      atomTitle: json[AtomKeys.atomTitle]?.toString() ?? '',
      reminderId: json[AtomKeys.reminderId]?.toString() ?? '',
      title: json[AtomKeys.title]?.toString() ?? '',
      dueAt: json[AtomKeys.dueAt]?.toString(),
    );
  }
}

class PrepBriefRelatedAtom {
  final String id;
  final String title;
  final String source;
  final String date;

  const PrepBriefRelatedAtom({
    required this.id,
    required this.title,
    required this.source,
    required this.date,
  });

  factory PrepBriefRelatedAtom.fromJson(Map<String, dynamic> json) {
    return PrepBriefRelatedAtom(
      id: json[ApiKeys.id]?.toString() ?? '',
      title: json[AtomKeys.title]?.toString() ?? '',
      source: json[AtomKeys.source]?.toString() ?? '',
      date: json[AtomKeys.date]?.toString() ?? '',
    );
  }
}

class PrepBriefModel {
  final String title;
  final bool hasHistory;
  final String? summary;
  final List<String> bullets;
  final List<PrepBriefActionItem> openActions;
  final List<PrepBriefRelatedAtom> relatedAtoms;

  const PrepBriefModel({
    required this.title,
    required this.hasHistory,
    this.summary,
    this.bullets = const [],
    this.openActions = const [],
    this.relatedAtoms = const [],
  });

  factory PrepBriefModel.fromJson(Map<String, dynamic> json) {
    return PrepBriefModel(
      title: json[AtomKeys.title]?.toString() ?? '',
      hasHistory: json[AtomKeys.hasHistory] == true,
      summary: json[AtomKeys.summary]?.toString(),
      bullets: json[AtomKeys.bullets] is List
          ? (json[AtomKeys.bullets] as List)
                .map((e) => e.toString())
                .where((e) => e.isNotEmpty)
                .toList(growable: false)
          : const [],
      openActions: json[AtomKeys.openActions] is List
          ? (json[AtomKeys.openActions] as List)
                .whereType<Map>()
                .map(
                  (e) =>
                      PrepBriefActionItem.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList(growable: false)
          : const [],
      relatedAtoms: json[AtomKeys.relatedAtoms] is List
          ? (json[AtomKeys.relatedAtoms] as List)
                .whereType<Map>()
                .map(
                  (e) =>
                      PrepBriefRelatedAtom.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList(growable: false)
          : const [],
    );
  }
}
