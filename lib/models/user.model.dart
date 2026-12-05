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
  final int credits;
  final double? customerCredits;
  final IamModel? iam;
  final List<AccessModel> accesses;

  UserModel({
    required this.id,
    required this.email,
    this.username,
    this.name,
    this.provider,
    this.photo,
    this.credits = 0,
    this.customerCredits,
    this.iam,
    this.accesses = const [],
  });

  /// Customer-facing credit balance (1 Customer Credit = 100 Actual Credits).
  double get displayCredits => customerCredits ?? (credits / 100.0);

  /// Clean string representation for UI badges (`100`, `98.5`, `99.96`).
  String get formattedCredits {
    final value = displayCredits;
    if (value == value.roundToDouble()) return '${value.round()}';
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawCustomerCredits = json[AuthKeys.customerCredits];
    final parsedCustomerCredits = rawCustomerCredits is num
        ? rawCustomerCredits.toDouble()
        : double.tryParse(rawCustomerCredits?.toString() ?? '');

    return UserModel(
      id: json[ApiKeys.id]?.toString() ?? '',
      email: json[AuthKeys.email]?.toString() ?? '',
      username: json[AuthKeys.username]?.toString(),
      name: json[AuthKeys.name]?.toString(),
      provider: json[AuthKeys.provider]?.toString(),
      photo: json[AuthKeys.avatarUrl]?.toString() ?? json[AuthKeys.photo]?.toString(),
      credits: json[AuthKeys.credits] is int
          ? json[AuthKeys.credits] as int
          : int.tryParse(json[AuthKeys.credits]?.toString() ?? '') ?? 0,
      customerCredits: parsedCustomerCredits,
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
    if (customerCredits != null) AuthKeys.customerCredits: customerCredits,
    AuthKeys.iam: iam?.toJson(),
    PaymentKeys.accesses: accesses.map((e) => e.toJson()).toList(),
  };
}
