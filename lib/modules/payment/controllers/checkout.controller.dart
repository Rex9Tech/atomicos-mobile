// lib/modules/payment/controllers/checkout.controller.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:webview_flutter/webview_flutter.dart';

class CheckoutController extends GetxController {
  late final WebViewController webController;
  final RxBool isLoading = true.obs;

  bool _hasLoadedOnce = false;
  bool _isClosing = false;
  Timer? _loadingTimeout;

  @override
  void onInit() {
    super.onInit();
    final url = Get.arguments?['url'] as String? ?? '';

    _loadingTimeout = Timer(const Duration(seconds: 8), () {
      if (!isClosed) {
        _hasLoadedOnce = true;
        isLoading.value = false;
      }
    });

    webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (!_hasLoadedOnce && !isClosed) {
              isLoading.value = true;
            }
          },
          onPageFinished: (_) => _markLoaded(),
          onWebResourceError: (_) => _markLoaded(),
          onHttpError: (_) => _markLoaded(),

          // Stripe redirects to success_url / cancel_url after payment.
          // Pop back to the app so PaymentController + WebSocket handle the result
          // instead of rendering external payment pages inside the mobile WebView.
          onNavigationRequest: (NavigationRequest request) {
            if (request.url.contains('localhost:4000') ||
                request.url.contains('localhost:3000/payment') ||
                request.url.contains('/payment/success') ||
                request.url.contains('/payment/cancel')) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!_isClosing && !isClosed) {
                  _isClosing = true;
                  Get.back();
                }
              });
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      );

    if (url.isNotEmpty) {
      webController.loadRequest(Uri.parse(url));
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isClosing && !isClosed) {
          _isClosing = true;
          Get.back();
        }
      });
    }
  }

  void _markLoaded() {
    _loadingTimeout?.cancel();
    _hasLoadedOnce = true;
    if (!isClosed) {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    _loadingTimeout?.cancel();
    super.onClose();
  }
}
