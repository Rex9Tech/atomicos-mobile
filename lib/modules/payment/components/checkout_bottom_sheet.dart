import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';

import '../controllers/payment.controller.dart';
import '../models/models.dart';

class CheckoutBottomSheet extends StatefulWidget {
  final ProductModel product;

  const CheckoutBottomSheet({super.key, required this.product});

  static Future<void> show(BuildContext context, ProductModel product) {
    final controller = Get.find<PaymentController>();
    controller.removeCoupon();

    return Get.bottomSheet<void>(
      CheckoutBottomSheet(product: product),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  State<CheckoutBottomSheet> createState() => _CheckoutBottomSheetState();
}

class _CheckoutBottomSheetState extends State<CheckoutBottomSheet> {
  late final TextEditingController _codeController;
  late final PaymentController _controller;

  /// Checkout currency - USD goes through Stripe; MMK goes through MyanMyanPay (MMQR).
  late String _selectedCurrency;

  bool get _canUseMmpay =>
      _controller.myanmyanpayEnabled.value && widget.product.hasMmkPrice;

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController();
    _controller = Get.find<PaymentController>();
    _selectedCurrency = _canUseMmpay ? 'MMK' : 'USD';
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  String _formatMoney(int cents, String currency) {
    if (cents == 0) return AppLocales.payment.free.tr;
    return formatPaymentAmount(cents, currency);
  }

  Widget _currencyOption(BuildContext context, String code) {
    final selected = _selectedCurrency == code;
    final colors = context.colors;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedCurrency = code),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: Design.spacing.md),
          decoration: BoxDecoration(
            color: selected ? colors.neumoTinted : colors.surface,
            borderRadius: BorderRadius.circular(Design.spacing.radiusMedium),
            border: Border.all(
              color: selected ? colors.primary : colors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Text(
            code,
            textAlign: TextAlign.center,
            style: context.typo.bodyMedium.copyWith(
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              color: selected ? colors.primary : colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    return AppBottomSheet(
      avoidKeyboard: true,
      maxHeightFraction: 0.90,
      child: AppScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  product.name,
                  style: context.typo.headline2.copyWith(
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
              AppButton(
                type: EButtonType.icon,
                icon: Design.icons.close,
                color: context.colors.textSecondary,
                onPressed: () => Get.back(),
              ),
            ],
          ),
            if (product.description.isNotEmpty) ...[
              SizedBox(height: Design.spacing.xs),
              Text(
                product.description,
                style: context.typo.bodySmall.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ],
            SizedBox(height: Design.spacing.lg),

            // Coupon Code Box
            Obx(() {
              final applied = _controller.appliedCoupon.value;
              final isLoading = _controller.isValidatingCoupon.value;
              final errorMsg = _controller.couponError.value;
              final cooldownLeft = _controller.couponCooldownSecondsLeft.value;
              final isCooldown = cooldownLeft > 0;
              final isButtonDisabled = isLoading || isCooldown;

              if (applied != null && applied.valid) {
                return Container(
                  padding: EdgeInsets.all(Design.spacing.md),
                  decoration: BoxDecoration(
                    color: Design.colors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(
                      Design.spacing.radiusMedium,
                    ),
                    border: Border.all(
                      color: Design.colors.success.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Design.icons.coupon,
                        color: Design.colors.success,
                        size: 20,
                      ),
                      SizedBox(width: Design.spacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              applied.code.isNotEmpty
                                  ? applied.code
                                  : AppLocales.payment.promoCode.tr,
                              style: context.typo.bodyMedium.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Design.colors.success,
                              ),
                            ),
                            Text(
                              AppLocales.payment.discountApplied.trParams({
                                'discount': applied.isPercentage
                                    ? '${applied.amount}%'
                                    : _formatMoney(
                                        applied.discountAmount,
                                        applied.currency,
                                      ),
                              }),
                              style: context.typo.caption.copyWith(
                                color: context.colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppButton(
                        type: EButtonType.icon,
                        icon: Design.icons.close,
                        color: context.colors.textSecondary,
                        onPressed: () {
                          _controller.removeCoupon();
                          _codeController.clear();
                        },
                      ),
                    ],
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: AppInputField(
                          controller: _codeController,
                          hint: AppLocales.payment.promoCodeHint.tr,
                          prefixIcon: Icon(
                            Design.icons.coupon,
                            color: context.colors.textSecondary,
                            size: 20,
                          ),
                          textCapitalization: TextCapitalization.characters,
                          onSubmitted: () {
                            if (!isButtonDisabled &&
                                _codeController.text.trim().isNotEmpty) {
                              _controller.applyCoupon(
                                _codeController.text,
                                product.id,
                              );
                            }
                          },
                        ),
                      ),
                      SizedBox(width: Design.spacing.sm),
                      AppButton(
                        text: isLoading
                            ? AppLocales.common.loading.tr
                            : isCooldown
                            ? '${cooldownLeft}s'
                            : AppLocales.payment.apply.tr,
                        type: EButtonType.secondary,
                        onPressed: isButtonDisabled
                            ? null
                            : () {
                                if (_codeController.text.trim().isNotEmpty) {
                                  _controller.applyCoupon(
                                    _codeController.text,
                                    product.id,
                                  );
                                }
                              },
                      ),
                    ],
                  ),
                  if (errorMsg.isNotEmpty) ...[
                    SizedBox(height: Design.spacing.xs),
                    Text(
                      errorMsg,
                      style: context.typo.caption.copyWith(
                        color: Design.colors.error,
                      ),
                    ),
                  ],
                ],
              );
            }),

            SizedBox(height: Design.spacing.lg),

            // Order Summary
            Container(
              padding: EdgeInsets.all(Design.spacing.md),
              decoration: BoxDecoration(
                color: context.colors.surface.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(
                  Design.spacing.radiusMedium,
                ),
              ),
              child: Obx(() {
                final applied = _controller.appliedCoupon.value;
                final originalCents =
                    applied?.originalAmount ?? product.unitAmount;
                final finalCents = applied?.finalAmount ?? product.unitAmount;
                final discountCents = applied?.discountAmount ?? 0;
                final currency = applied?.currency ?? product.currency;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      AppLocales.payment.orderSummary.tr,
                      style: context.typo.bodySmall.copyWith(
                        fontWeight: FontWeight.bold,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    SizedBox(height: Design.spacing.sm),

                    // Subtotal
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.typo.bodySmall.copyWith(
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ),
                        SizedBox(width: Design.spacing.md),
                        Text(
                          (_canUseMmpay &&
                                  _selectedCurrency == 'MMK' &&
                                  discountCents == 0 &&
                                  product.formattedMmkPrice != null)
                              ? product.formattedMmkPrice!
                              : _formatMoney(originalCents, currency),
                          style: context.typo.bodySmall.copyWith(
                            color: context.colors.textPrimary,
                            decoration: discountCents > 0
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ],
                    ),

                    // Discount (if any)
                    if (discountCents > 0) ...[
                      SizedBox(height: Design.spacing.xs),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppLocales.payment.discount.tr,
                            style: context.typo.bodySmall.copyWith(
                              color: Design.colors.success,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '-${_formatMoney(discountCents, currency)}',
                            style: context.typo.bodySmall.copyWith(
                              color: Design.colors.success,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],

                    Divider(
                      height: Design.spacing.lg,
                      color: context.colors.divider,
                    ),

                    // Total Due
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppLocales.payment.totalDue.tr,
                          style: context.typo.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        Text(
                          finalCents == 0
                              ? AppLocales.payment.free.tr
                              : (_canUseMmpay &&
                                    _selectedCurrency == 'MMK' &&
                                    discountCents == 0 &&
                                    product.formattedMmkPrice != null)
                              ? product.formattedMmkPrice!
                              : _formatMoney(finalCents, currency),
                          style: context.typo.headline3.copyWith(
                            fontWeight: FontWeight.bold,
                            color: finalCents == 0
                                ? Design.colors.success
                                : context.colors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              }),
            ),

            SizedBox(height: Design.spacing.xl),

            // Payment currency - USD (Stripe) or MMK (MyanMyanPay MMQR)
            Obx(() {
              final applied = _controller.appliedCoupon.value;
              final isZeroDueToday =
                  product.isFree || (applied != null && applied.isFree);
              final mmpayOn =
                  _controller.myanmyanpayEnabled.value && product.hasMmkPrice;
              if (isZeroDueToday || !mmpayOn) return const SizedBox.shrink();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppLocales.payment.payIn.tr,
                    style: context.typo.bodySmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  SizedBox(height: Design.spacing.sm),
                  Row(
                    children: [
                      _currencyOption(context, 'USD'),
                      SizedBox(width: Design.spacing.sm),
                      _currencyOption(context, 'MMK'),
                    ],
                  ),
                  SizedBox(height: Design.spacing.lg),
                ],
              );
            }),

            // Checkout Button
            Obx(() {
              final applied = _controller.appliedCoupon.value;
              final isZeroDueToday =
                  product.isFree || (applied != null && applied.isFree);
              final isDirectFreeGrant =
                  product.isFree ||
                  (!product.recurring && applied != null && applied.isFree);
              final mmpayOn =
                  _controller.myanmyanpayEnabled.value && product.hasMmkPrice;
              final effectiveProvider = isZeroDueToday
                  ? PaymentKeys.providerStripe
                  : (mmpayOn && _selectedCurrency == 'MMK')
                  ? PaymentKeys.providerMyanmyanpay
                  : PaymentKeys.providerStripe;

              if (isDirectFreeGrant) {
                return AppButton(
                  text: AppLocales.payment.claimFreeAccess.tr,
                  type: EButtonType.primary,
                  isExpanded: true,
                  onPressed: () {
                    Get.back();
                    _controller.startCheckout(
                      product.id,
                      couponCode: applied?.code,
                      provider: effectiveProvider,
                    );
                  },
                );
              }

              // In-App Purchase path when feature is explicitly enabled
              if (PaymentConfig.enableInAppPurchases && product.isInApp) {
                final storeName = Platform.isIOS ? 'App Store' : 'Google Play';
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppButton(
                      text: 'Pay with $storeName',
                      type: EButtonType.primary,
                      isExpanded: true,
                      onPressed: () {
                        Get.back();
                        _controller.buyWithInApp(
                          product,
                          couponCode: applied?.code,
                        );
                      },
                    ),
                    SizedBox(height: Design.spacing.sm),
                    AppButton(
                      text: AppLocales.payment.proceedToCheckout.tr,
                      type: EButtonType.text,
                      isExpanded: true,
                      onPressed: () {
                        Get.back();
                        _controller.startCheckout(
                          product.id,
                          couponCode: applied?.code,
                          provider: effectiveProvider,
                        );
                      },
                    ),
                  ],
                );
              }

              return AppButton(
                text: AppLocales.payment.proceedToCheckout.tr,
                type: EButtonType.primary,
                isExpanded: true,
                onPressed: () {
                  Get.back();
                  _controller.startCheckout(
                    product.id,
                    couponCode: applied?.code,
                    provider: effectiveProvider,
                  );
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}
