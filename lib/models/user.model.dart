// lib/models/user.model.dart
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/modules/payment/payment.dart';
import 'iam.model.dart';

class UserModel {
  final String id;
  final String email;
  final String? username;
  final String? name;
  final String? provider;
  final String? photo;
  final double credits;
  final Map<String, dynamic>? preferences;
  final IamModel? iam;
  final List<AccessModel> accesses;

  UserModel({
    required this.id,
    required this.email,
    this.username,
    this.name,
    this.provider,
    this.photo,
    this.credits = 0.0,
    this.preferences,
    this.iam,
    this.accesses = const [],
  });

  /// Unified credit balance exposed directly from the server.
  double get displayCredits => credits;

  /// Clean string representation for UI badges (`100`, `98.5`, `99.9612`).
  String get formattedCredits {
    final value = displayCredits;
    if (value == value.roundToDouble()) return '${value.round()}';
    return value.toStringAsFixed(4).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawCredits = json[AuthKeys.credits];
    final parsedCredits = rawCredits is num
        ? rawCredits.toDouble()
        : double.tryParse(rawCredits?.toString() ?? '') ?? 0.0;

    return UserModel(
      id: json[ApiKeys.id]?.toString() ?? '',
      email: json[AuthKeys.email]?.toString() ?? '',
      username: json[AuthKeys.username]?.toString(),
      name: json[AuthKeys.name]?.toString(),
      provider: json[AuthKeys.provider]?.toString(),
      photo: json[AuthKeys.avatarUrl]?.toString() ?? json[AuthKeys.photo]?.toString(),
      credits: parsedCredits,
      preferences: json[AuthKeys.preferences] is Map
          ? Map<String, dynamic>.from(json[AuthKeys.preferences] as Map)
          : null,
      iam: json[AuthKeys.iam] is Map
          ? IamModel.fromJson(Map<String, dynamic>.from(json[AuthKeys.iam] as Map))
          : null,
      accesses:
          (json[PaymentKeys.accesses] as List?)
              ?.whereType<Map>()
              .map((item) => AccessModel.fromJson(Map<String, dynamic>.from(item)))
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
    ApiKeys.id: id,
    AuthKeys.email: email,
    AuthKeys.username: username,
    AuthKeys.name: name,
    AuthKeys.provider: provider,
    AuthKeys.avatarUrl: photo,
    AuthKeys.credits: credits,
    if (preferences != null) AuthKeys.preferences: preferences,
    AuthKeys.iam: iam?.toJson(),
    PaymentKeys.accesses: accesses.map((e) => e.toJson()).toList(),
  };
}
