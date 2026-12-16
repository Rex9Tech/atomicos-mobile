import 'package:atomicos_mobile/constants/constants.dart';

class AtomFromNoteRequest {
  final String title;
  final String note;
  final String? summary;
  final List<String>? tasks;
  final String? categoryId;

  const AtomFromNoteRequest({
    required this.title,
    required this.note,
    this.summary,
    this.tasks,
    this.categoryId,
  });

  Map<String, dynamic> toJson() {
    final cleanSummary = summary?.trim();
    final cleanTasks = tasks
        ?.map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList(growable: false);
    return {
      AtomKeys.title: title,
      AtomKeys.note: note,
      if (cleanSummary != null && cleanSummary.isNotEmpty)
        AtomKeys.summary: cleanSummary,
      if (cleanTasks != null && cleanTasks.isNotEmpty)
        AtomKeys.tasks: cleanTasks,
      if (categoryId != null && categoryId!.isNotEmpty)
        CategoryKeys.categoryId: categoryId,
    };
  }
}

class AtomFromUrlRequest {
  final String? title;
  final String url;
  final String? categoryId;

  const AtomFromUrlRequest({
    this.title,
    required this.url,
    this.categoryId,
  });

  Map<String, dynamic> toJson() => {
    if (title != null && title!.isNotEmpty) AtomKeys.title: title,
    AtomKeys.url: url,
    if (categoryId != null && categoryId!.isNotEmpty)
      CategoryKeys.categoryId: categoryId,
  };
}

class AtomFromAssetRequest {
  final String? title;
  final String assetId;
  final String? categoryId;
  final String? language;

  const AtomFromAssetRequest({
    this.title,
    required this.assetId,
    this.categoryId,
    this.language,
  });

  Map<String, dynamic> toJson() => {
    if (title != null && title!.isNotEmpty) AtomKeys.title: title,
    AtomKeys.assetId: assetId,
    if (categoryId != null && categoryId!.isNotEmpty)
      CategoryKeys.categoryId: categoryId,
    if (language != null && language!.isNotEmpty) AtomKeys.language: language,
  };
}

class AtomFromShareRequest {
  final String? title;
  final String text;
  final String? url;
  final String? categoryId;

  const AtomFromShareRequest({
    this.title,
    required this.text,
    this.url,
    this.categoryId,
  });

  Map<String, dynamic> toJson() => {
    if (title != null && title!.isNotEmpty) AtomKeys.title: title,
    AtomKeys.text: text,
    if (url != null && url!.isNotEmpty) AtomKeys.url: url,
    if (categoryId != null && categoryId!.isNotEmpty)
      CategoryKeys.categoryId: categoryId,
  };
}
