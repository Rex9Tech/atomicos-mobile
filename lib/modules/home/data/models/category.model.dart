// lib/modules/home/data/models/category.model.dart
import 'package:atomicos_mobile/constants/constants.dart';

/// Admin-managed atom category (a "molecule") shown on Home and in the
/// create-flow picker.
class CategoryModel {
  final String id;
  final String name;
  final String slug;
  final String? description;
  final int position;

  /// Kept atoms inside this Space (server-computed, shown on home cards).
  final int atomsCount;

  /// Chatrooms inside this Space (server-computed).
  final int roomsCount;

  final bool isGeneralFlag;

  bool get isGeneral =>
      isGeneralFlag || slug.trim().toLowerCase() == 'general';

  const CategoryModel({
    required this.id,
    required this.name,
    this.slug = '',
    this.description,
    this.position = 0,
    this.atomsCount = 0,
    this.roomsCount = 0,
    this.isGeneralFlag = false,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final slug = json[CategoryKeys.slug]?.toString() ?? '';
    return CategoryModel(
      id: json[ApiKeys.id]?.toString() ?? '',
      name: json[CategoryKeys.name]?.toString() ?? '',
      slug: slug,
      description: json[CategoryKeys.description]?.toString(),
      position: json[CategoryKeys.position] as int? ?? 0,
      atomsCount: json[CategoryKeys.atomsCount] as int? ?? 0,
      roomsCount: json[CategoryKeys.roomsCount] as int? ?? 0,
      isGeneralFlag:
          json[CategoryKeys.isGeneral] == true ||
          slug.trim().toLowerCase() == 'general',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      ApiKeys.id: id,
      CategoryKeys.name: name,
      CategoryKeys.slug: slug,
      if (description != null) CategoryKeys.description: description,
      CategoryKeys.position: position,
      CategoryKeys.atomsCount: atomsCount,
      CategoryKeys.roomsCount: roomsCount,
      CategoryKeys.isGeneral: isGeneral,
    };
  }

  CategoryModel copyWith({
    String? name,
    String? slug,
    String? description,
    int? position,
    int? atomsCount,
    int? roomsCount,
    bool? isGeneralFlag,
  }) {
    return CategoryModel(
      id: id,
      name: name ?? this.name,
      slug: slug ?? this.slug,
      description: description ?? this.description,
      position: position ?? this.position,
      atomsCount: atomsCount ?? this.atomsCount,
      roomsCount: roomsCount ?? this.roomsCount,
      isGeneralFlag: isGeneralFlag ?? this.isGeneralFlag,
    );
  }
}
