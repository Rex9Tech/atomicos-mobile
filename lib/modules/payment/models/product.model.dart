// lib/modules/payment/models/product.model.dart
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';

class ProductModel {
  final String id;
  final String name;
  final String description;
  final String price;
  final int unitAmount;
  final int? mmkAmount;
  final String? mmkPrice;
  final bool availableOnMyanmyanpay;
  final double? credits;
  final String currency;
  final String? interval;
  final String periodLabel;
  final bool recurring;
  final bool active;
  final bool free;
  final String? stripeProductId;
  final String? stripePriceId;
  final String? googlePlayProductId;
  final String? appStoreProductId;
  final List<String> supportedProviders;

  ProductModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.unitAmount,
    this.mmkAmount,
    this.mmkPrice,
    this.availableOnMyanmyanpay = false,
    this.credits,
    required this.currency,
    this.interval,
    required this.periodLabel,
    required this.recurring,
    required this.active,
    this.free = false,
    this.stripeProductId,
    this.stripePriceId,
    this.googlePlayProductId,
    this.appStoreProductId,
    this.supportedProviders = const [],
  });

  bool get isFree => free || unitAmount == 0;

  bool get hasMmkPrice =>
      availableOnMyanmyanpay &&
      ((mmkAmount ?? 0) > 0 || (mmkPrice?.trim().isNotEmpty ?? false));

  bool get isMmkOnly =>
      currency.toLowerCase() == 'mmk' && !supportsStripe && !isFree;

  /// Returns the MMK price label with a single `MMK ` prefix (e.g. `MMK 35,000`),
  /// avoiding duplication when Core's `display_mmk_price` already includes `MMK`.
  String? get formattedMmkPrice {
    final raw = mmkPrice?.trim();
    if (raw != null && raw.isNotEmpty) {
      if (raw.toUpperCase().startsWith('MMK')) {
        return raw;
      }
      return 'MMK $raw';
    }
    if ((mmkAmount ?? 0) > 0) {
      return 'MMK $mmkAmount';
    }
    return null;
  }

  /// Returns the native platform in-app store SKU:
  /// Google Play Product ID on Android, App Store Product ID on iOS/macOS.
  String? get storeId {
    if (kIsWeb) return null;
    if (Platform.isAndroid) return googlePlayProductId;
    if (Platform.isIOS || Platform.isMacOS) return appStoreProductId;
    return null;
  }

  /// Whether this product is available for native in-app purchase on the current running device.
  bool get isInApp => storeId != null && storeId!.isNotEmpty;

  /// Whether this product grants credit allowance on purchase/renewal.
  bool get hasCredits => (credits ?? 0) > 0;

  /// Canonical decimal formatting for credit allowance on pricing cards.
  String get formattedCredits => hasCredits ? formatCredits(credits!) : '0';

  /// Estimated meeting transcription capacity (`10 min` per credit, matching
  /// Core's `CreditsService` pricing scale: 480 credits = ~4,800 mins / 80 hrs).
  int get estimatedMeetingMinutes => hasCredits ? (credits! * 10).round() : 0;

  /// Human-readable meeting duration estimate (`~4,800 min (80 hrs)`).
  String get formattedMeetingDuration {
    final mins = estimatedMeetingMinutes;
    if (mins <= 0) return '0 min';
    final minsText = '${withThousandsSeparator(mins)} min';
    if (mins < 120) return minsText;
    final hours = mins / 60;
    final hoursText = hours == hours.roundToDouble()
        ? '${withThousandsSeparator(hours.round())} hrs'
        : '${hours.toStringAsFixed(1)} hrs';
    return '$minsText ($hoursText)';
  }

  /// Whether this product supports web / card checkout via Stripe.
  bool get supportsStripe => stripePriceId != null && stripePriceId!.isNotEmpty;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final amount = json[PaymentKeys.unitAmount] is int
        ? json[PaymentKeys.unitAmount] as int
        : int.tryParse(
                json[PaymentKeys.unitAmount]?.toString() ?? '0',
              ) ??
              0;

    final providersRaw = json[PaymentKeys.supportedProviders];
    final providersList = providersRaw is List
        ? providersRaw.map((e) => e.toString()).toList()
        : <String>[];

    final mmkRaw = json[PaymentKeys.mmkAmount];
    final parsedMmkAmount = mmkRaw is int
        ? mmkRaw
        : int.tryParse(mmkRaw?.toString() ?? '');

    final rawCredits = json[PaymentKeys.credits];
    final parsedCredits = rawCredits is num
        ? rawCredits.toDouble()
        : double.tryParse(rawCredits?.toString() ?? '');

    return ProductModel(
      id: json[ApiKeys.id]?.toString() ?? '',
      name: json[PaymentKeys.name]?.toString() ?? '',
      description: json[PaymentKeys.description]?.toString() ?? '',
      price: json[PaymentKeys.price]?.toString() ?? (amount == 0 ? 'Free' : '\$0.00'),
      unitAmount: amount,
      mmkAmount: parsedMmkAmount,
      mmkPrice: json[PaymentKeys.mmkPrice]?.toString(),
      availableOnMyanmyanpay: json[PaymentKeys.availableOnMyanmyanpay] == true,
      credits: parsedCredits,
      currency: json[PaymentKeys.currency]?.toString() ?? 'usd',
      interval: json[PaymentKeys.interval]?.toString(),
      periodLabel: json[PaymentKeys.periodLabel]?.toString() ?? '',
      recurring: json[PaymentKeys.recurring] == true,
      active: json[PaymentKeys.active] != false,
      free: json[PaymentKeys.free] == true || amount == 0,
      stripeProductId: json[PaymentKeys.stripeProductId]?.toString(),
      stripePriceId: json[PaymentKeys.stripePriceId]?.toString(),
      googlePlayProductId: json[PaymentKeys.googlePlayProductId]?.toString(),
      appStoreProductId: json[PaymentKeys.appStoreProductId]?.toString(),
      supportedProviders: providersList,
    );
  }

  Map<String, dynamic> toJson() => {
    ApiKeys.id: id,
    PaymentKeys.name: name,
    PaymentKeys.description: description,
    PaymentKeys.price: price,
    PaymentKeys.unitAmount: unitAmount,
    PaymentKeys.currency: currency,
    PaymentKeys.interval: interval,
    PaymentKeys.periodLabel: periodLabel,
    PaymentKeys.recurring: recurring,
    PaymentKeys.active: active,
    PaymentKeys.free: isFree,
    if (stripeProductId != null)
      PaymentKeys.stripeProductId: stripeProductId,
    if (stripePriceId != null)
      PaymentKeys.stripePriceId: stripePriceId,
    if (googlePlayProductId != null)
      PaymentKeys.googlePlayProductId: googlePlayProductId,
    if (appStoreProductId != null)
      PaymentKeys.appStoreProductId: appStoreProductId,
    if (supportedProviders.isNotEmpty)
      PaymentKeys.supportedProviders: supportedProviders,
  };
}
