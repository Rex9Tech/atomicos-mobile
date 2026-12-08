// lib/modules/home/data/models/follow_up_draft.model.dart
import 'package:atomicos_mobile/constants/constants.dart';

class FollowUpDraftModel {
  final String subject;
  final String body;

  const FollowUpDraftModel({required this.subject, required this.body});

  factory FollowUpDraftModel.fromJson(Map<String, dynamic> json) {
    return FollowUpDraftModel(
      subject: json[AtomKeys.subject]?.toString() ?? '',
      body: json[AtomKeys.body]?.toString() ?? '',
    );
  }
}
