import 'package:atomicos_mobile/constants/constants.dart';

class CreateRoomRequest {
  final String title;
  final String? categoryId;
  final bool createNew;
  final String? topicKey;
  final String? atomId;
  final String? contactName;

  const CreateRoomRequest({
    required this.title,
    this.categoryId,
    this.createNew = false,
    this.topicKey,
    this.atomId,
    this.contactName,
  });

  Map<String, dynamic> toJson() => {
    AiKeys.title: title,
    if (categoryId != null && categoryId!.isNotEmpty)
      CategoryKeys.categoryId: categoryId,
    if (createNew) AiKeys.createNew: true,
    if (topicKey != null && topicKey!.isNotEmpty) AiKeys.topicKey: topicKey,
    if (atomId != null && atomId!.isNotEmpty) AtomKeys.atomId: atomId,
    if (contactName != null && contactName!.isNotEmpty)
      AiKeys.contactName: contactName,
  };
}
