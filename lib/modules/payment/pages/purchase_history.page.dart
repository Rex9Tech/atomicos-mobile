// lib/modules/payment/pages/purchase_history.page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';

import '../payment.dart';

class PurchaseHistoryPage extends GetView<PurchaseHistoryController> {
  const PurchaseHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppPage(
      title: AppLocales.payment.purchases.tr,
      showBackButton: true,
      showTimeZone: false,
      backgroundColor: colors.background,
      padding: Design.spacing.zero,
      child: Obx(() {
        return AppPagyListView<PurchaseModel>(
          items: controller.items,
          isLoading: controller.isLoading.value,
          isLoadingMore: controller.isLoadingMore.value,
          hasMore: controller.hasMore,
          errorMessage: controller.errorMessage.value,
          onRefresh: () => controller.refreshList(isPullToRefresh: true),
          onLoadMore: controller.loadMore,
          emptyMessage: AppLocales.payment.noPurchases.tr,
          emptyIcon: Design.icons.receipt,
          itemBuilder: (context, purchase, index) =>
              _buildPurchaseCard(context, purchase),
        );
      }),
    );
  }

  Widget _buildPurchaseCard(BuildContext context, PurchaseModel purchase) {
    final colors = context.colors;
    final hasAmount = purchase.unitAmount > 0;
    final amountText = hasAmount
        ? formatPaymentAmount(purchase.unitAmount, purchase.currency)
        : null;
    final providerLabel = _formatProvider(purchase.provider);

    return AppNeumoSurface(
      soft: true,
      radius: Design.spacing.radiusLarge,
      margin: EdgeInsets.only(bottom: Design.spacing.md),
      padding: EdgeInsets.all(Design.spacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: (purchase.paid ? colors.primary : colors.warning)
                  .withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              purchase.paid
                  ? Design.icons.activeSubscription
                  : Design.icons.clock,
              size: 21,
              color: purchase.paid ? colors.primary : colors.warning,
            ),
          ),
          SizedBox(width: Design.spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  purchase.productName ?? AppLocales.payment.paymentLabel.tr,
                  style: context.typo.labelLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (amountText != null || providerLabel != null) ...[
                  SizedBox(height: Design.spacing.xs - 1),
                  Wrap(
                    spacing: Design.spacing.xs + 2,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (amountText != null)
                        Text(
                          amountText,
                          style: context.typo.labelMedium.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (providerLabel != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            providerLabel,
                            style: context.typo.caption.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (purchase.createdAt != null) ...[
                  SizedBox(height: Design.spacing.xs - 1),
                  Text(
                    AppDateTime.formatLocalDate(purchase.createdAt),
                    style: context.typo.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: Design.spacing.sm),
          AppBadge(
            text: purchase.paid ? AppLocales.payment.paid.tr : purchase.status,
            type: purchase.paid ? BadgeType.success : BadgeType.warning,
          ),
        ],
      ),
    );
  }

  String? _formatProvider(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    switch (raw.trim().toLowerCase()) {
      case 'stripe':
        return 'Stripe';
      case 'myanmyanpay':
      case 'mmpay':
        return 'MyanMyanPay';
      case 'iap':
      case 'apple':
      case 'google':
        return raw.trim().toUpperCase();
      default:
        return raw.trim();
    }
  }
}
