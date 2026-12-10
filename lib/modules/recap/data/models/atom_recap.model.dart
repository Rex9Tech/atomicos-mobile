// lib/modules/recap/data/models/atom_recap.model.dart
import 'package:atomicos_mobile/constants/constants.dart';

class RecapCountEntry {
  final String name;
  final int count;

  const RecapCountEntry({required this.name, required this.count});

  factory RecapCountEntry.fromJson(Map<String, dynamic> json) {
    return RecapCountEntry(
      name: json[AtomKeys.name]?.toString() ?? '',
      count: (json[AtomKeys.count] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      AtomKeys.name: name,
      AtomKeys.count: count,
    };
  }
}

class RecapTopNeuron {
  final String id;
  final String name;
  final int atomsCount;

  const RecapTopNeuron({
    required this.id,
    required this.name,
    required this.atomsCount,
  });

  factory RecapTopNeuron.fromJson(Map<String, dynamic> json) {
    return RecapTopNeuron(
      id: json[ApiKeys.id]?.toString() ?? '',
      name: json[AtomKeys.name]?.toString() ?? '',
      atomsCount: (json[AtomKeys.atomsCount] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      ApiKeys.id: id,
      AtomKeys.name: name,
      AtomKeys.atomsCount: atomsCount,
    };
  }
}

class AtomRecapModel {
  final String period;
  final String periodLabel;
  final int atomsCount;
  final int meetingsCount;
  final int notesCount;
  final int totalMinutes;
  final String? busiestWeekday;
  final int uniquePeopleCount;
  final List<RecapCountEntry> topPeople;
  final List<RecapCountEntry> topOrganizations;
  final List<RecapCountEntry> topKeywords;
  final RecapTopNeuron? topNeuron;
  final String personaKey;

  const AtomRecapModel({
    required this.period,
    required this.periodLabel,
    required this.atomsCount,
    required this.meetingsCount,
    required this.notesCount,
    required this.totalMinutes,
    this.busiestWeekday,
    required this.uniquePeopleCount,
    this.topPeople = const [],
    this.topOrganizations = const [],
    this.topKeywords = const [],
    this.topNeuron,
    required this.personaKey,
  });

  factory AtomRecapModel.fromJson(Map<String, dynamic> json) {
    List<RecapCountEntry> parseEntries(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => RecapCountEntry.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.name.isNotEmpty)
          .toList(growable: false);
    }

    final rawNeuron = json[AtomKeys.topNeuron];
    return AtomRecapModel(
      period: json[AtomKeys.period]?.toString() ?? 'week',
      periodLabel: json[AtomKeys.periodLabel]?.toString() ?? '',
      atomsCount: (json[AtomKeys.atomsCount] as num?)?.toInt() ?? 0,
      meetingsCount: (json[AtomKeys.meetingsCount] as num?)?.toInt() ?? 0,
      notesCount: (json[AtomKeys.notesCount] as num?)?.toInt() ?? 0,
      totalMinutes: (json[AtomKeys.totalMinutes] as num?)?.toInt() ?? 0,
      busiestWeekday: json[AtomKeys.busiestWeekday]?.toString(),
      uniquePeopleCount:
          (json[AtomKeys.uniquePeopleCount] as num?)?.toInt() ?? 0,
      topPeople: parseEntries(json[AtomKeys.topPeople]),
      topOrganizations: parseEntries(json[AtomKeys.topOrganizations]),
      topKeywords: parseEntries(json[AtomKeys.topKeywords]),
      topNeuron: rawNeuron is Map
          ? RecapTopNeuron.fromJson(Map<String, dynamic>.from(rawNeuron))
          : null,
      personaKey: json[AtomKeys.personaKey]?.toString() ?? 'fresh_start',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      AtomKeys.period: period,
      AtomKeys.periodLabel: periodLabel,
      AtomKeys.atomsCount: atomsCount,
      AtomKeys.meetingsCount: meetingsCount,
      AtomKeys.notesCount: notesCount,
      AtomKeys.totalMinutes: totalMinutes,
      if (busiestWeekday != null) AtomKeys.busiestWeekday: busiestWeekday,
      AtomKeys.uniquePeopleCount: uniquePeopleCount,
      AtomKeys.topPeople: topPeople.map((e) => e.toJson()).toList(growable: false),
      AtomKeys.topOrganizations:
          topOrganizations.map((e) => e.toJson()).toList(growable: false),
      AtomKeys.topKeywords:
          topKeywords.map((e) => e.toJson()).toList(growable: false),
      if (topNeuron != null) AtomKeys.topNeuron: topNeuron!.toJson(),
      AtomKeys.personaKey: personaKey,
    };
  }
}
