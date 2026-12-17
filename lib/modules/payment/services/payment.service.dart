// lib/modules/payment/services/payment.service.dart
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/api.service.dart';
import 'package:atomicos_mobile/modules/setting/setting.dart';

import '../requests/requests.dart';
import '../models/models.dart';

class PaymentService extends GetxService {
  late final ApiService _api;

  @override
  void onInit() {
    super.onInit();
    _api = Get.find<ApiService>();
  }

  // ============================================================
  // PUBLIC SETTINGS (MyanMyanPay on/off)
  // ============================================================
  Future<bool> fetchMyanmyanpayEnabled() async {
    try {
      final response = await _api.get(
        ServerRoutes.publicSettings,
        showLoading: false,
      );
      final parsed = _api.parseResponse<bool>(response, (data) {
        if (data is Map) {
          if (Get.isRegistered<SettingController>()) {
            Get.find<SettingController>().applyPublicSettings(
              Map<String, dynamic>.from(data),
            );
          }
          if (data.containsKey(PaymentKeys.myanmyanpayEnabled)) {
            return data[PaymentKeys.myanmyanpayEnabled] == true;
          }
        }
        return false;
      });
      return parsed.success ? (parsed.data ?? false) : false;
    } catch (_) {
      return false;
    }
  }

  // ============================================================
  // PRODUCTS
  // ============================================================
  Future<PaginatedResponse<ProductModel>> getProducts({
    int? page,
    int? limit,
    String? search,
    bool? recurring,
    bool showLoading = false,
  }) async {
    final query = <String, dynamic>{};
    if (page != null) query[ApiKeys.page] = page.toString();
    if (limit != null) query[ApiKeys.limit] = limit.toString();
    if (search != null && search.trim().isNotEmpty) {
      query[ApiKeys.search] = search.trim();
    }
    if (recurring != null) {
      query[PaymentKeys.recurring] = recurring.toString();
    }
    final response = await _api.get(
      ServerRoutes.paymentProducts,
      query: query,
      showLoading: showLoading,
    );
    return _api.parsePagyList<ProductModel>(response, ProductModel.fromJson);
  }

  // ============================================================
  // SUBSCRIPTIONS
  // ============================================================
  Future<PaginatedResponse<SubscriptionModel>> getSubscriptions({
    int? page,
    int? limit,
    bool showLoading = false,
  }) async {
    final query = <String, dynamic>{};
    if (page != null) query[ApiKeys.page] = page.toString();
    if (limit != null) query[ApiKeys.limit] = limit.toString();
    final response = await _api.get(
      ServerRoutes.paymentSubscriptions,
      query: query,
      showLoading: showLoading,
    );
    return _api.parsePagyList<SubscriptionModel>(
      response,
      SubscriptionModel.fromJson,
    );
  }

  Future<ApiResponse<SubscriptionModel>> cancelSubscription(
    String subscriptionId,
  ) async {
    final response = await _api.post(
      ServerRoutes.paymentSubscriptionCancel(subscriptionId),
      {},
    );
    return _api.parseRecord<SubscriptionModel>(
      response,
      SubscriptionModel.fromJson,
    );
  }

  Future<ApiResponse<SubscriptionModel>> resumeSubscription(
    String subscriptionId,
  ) async {
    final response = await _api.post(
      ServerRoutes.paymentSubscriptionResume(subscriptionId),
      {},
    );
    return _api.parseRecord<SubscriptionModel>(
      response,
      SubscriptionModel.fromJson,
    );
  }

  // ============================================================
  // PURCHASES
  // ============================================================
  Future<PaginatedResponse<PurchaseModel>> getPurchases({
    int? page,
    int? limit,
    bool showLoading = false,
  }) async {
    final query = <String, dynamic>{};
    if (page != null) query[ApiKeys.page] = page.toString();
    if (limit != null) query[ApiKeys.limit] = limit.toString();
    final response = await _api.get(
      ServerRoutes.paymentPurchases,
      query: query,
      showLoading: showLoading,
    );
    return _api.parsePagyList<PurchaseModel>(
      response,
      PurchaseModel.fromJson,
    );
  }

  // ============================================================
  // ACCESSES
  // ============================================================
  Future<PaginatedResponse<AccessModel>> getActiveAccesses({
    int? page,
    int? limit,
    bool showLoading = false,
  }) async {
    final query = <String, dynamic>{};
    if (page != null) query[ApiKeys.page] = page.toString();
    if (limit != null) query[ApiKeys.limit] = limit.toString();
    final response = await _api.get(
      ServerRoutes.activeAccesses,
      query: query,
      showLoading: showLoading,
    );
    return _api.parsePagyList<AccessModel>(response, AccessModel.fromJson);
  }

  Future<PaginatedResponse<AccessModel>> getAccesses({
    int? page,
    int? limit,
    bool showLoading = false,
  }) async {
    final query = <String, dynamic>{};
    if (page != null) query[ApiKeys.page] = page.toString();
    if (limit != null) query[ApiKeys.limit] = limit.toString();
    final response = await _api.get(
      ServerRoutes.accesses,
      query: query,
      showLoading: showLoading,
    );
    return _api.parsePagyList<AccessModel>(response, AccessModel.fromJson);
  }

  // ============================================================
  // CHECKOUT SESSION
  // ============================================================
  Future<ApiResponse<Map<String, dynamic>>> createCheckout(
    CreateCheckoutRequest request,
  ) async {
    final response = await _api.post(
      ServerRoutes.paymentSession,
      request.toJson(),
    );
    return _api.parseRecord<Map<String, dynamic>>(response);
  }

  Future<ApiResponse<Map<String, dynamic>>> getSessionStatus(
    String sessionId,
  ) async {
    final response = await _api.get(
      ServerRoutes.paymentSessionStatus(sessionId),
    );
    return _api.parseRecord<Map<String, dynamic>>(response);
  }

  // ============================================================
  // MYANMYANPAY (MMQR) STATUS POLL
  // ============================================================
  Future<ApiResponse<Map<String, dynamic>>> getMmpayStatus(
    String orderId,
  ) async {
    final response = await _api.get(
      ServerRoutes.paymentMmpaySessionStatus(orderId),
    );
    return _api.parseRecord<Map<String, dynamic>>(response);
  }

  // ============================================================
  // COUPONS
  // ============================================================
  Future<ApiResponse<CouponValidationModel>> validateCoupon(
    String code,
    String productId,
  ) async {
    final response = await _api.post(ServerRoutes.paymentCouponsValidate, {
      PaymentKeys.code: code,
      PaymentKeys.productId: productId,
    });
    return _api.parseRecord<CouponValidationModel>(
      response,
      CouponValidationModel.fromJson,
    );
  }

  // ============================================================
  // IN-APP PURCHASES
  // ============================================================
  Future<ApiResponse<Map<String, dynamic>>> verifyInAppPurchase(
    Map<String, dynamic> body,
  ) async {
    final response = await _api.post(
      ServerRoutes.paymentVerify,
      body,
    );
    return _api.parseRecord<Map<String, dynamic>>(response);
  }
}
