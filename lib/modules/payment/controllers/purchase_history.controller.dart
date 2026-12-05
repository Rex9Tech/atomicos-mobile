// lib/modules/payment/controllers/purchase_history.controller.dart
import 'package:get/get.dart';
import 'package:atomicos_mobile/controllers/pagy.mixin.dart';
import 'package:atomicos_mobile/models/models.dart';

import '../payment.dart';

class PurchaseHistoryController extends GetxController
    with PagyControllerMixin<PurchaseModel> {
  late final PaymentService _payment;

  @override
  void onInit() {
    super.onInit();
    _payment = Get.find<PaymentService>();
  }

  @override
  void onReady() {
    super.onReady();
    refreshList();
  }

  @override
  Future<PaginatedResponse<PurchaseModel>> fetchPage({
    required int page,
    required int limit,
    String? search,
    Map<String, dynamic>? filters,
  }) async {
    return _payment.getPurchases(
      page: page,
      limit: limit,
      showLoading: false,
    );
  }
}
