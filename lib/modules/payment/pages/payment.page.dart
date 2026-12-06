// lib/modules/payment/pages/payment.page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';

import '../../auth/auth.dart';
import '../payment.dart';

class PaymentPage extends GetView<PaymentController> {
  const PaymentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppPage(
      title: AppLocales.payment.plansPricing.tr,
      showBackButton: true,
      showTimeZone: false,
      backgroundColor: colors.background,
      padding: Design.spacing.zero,
      child: Obx(() {
        final searchHeader = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hero header
            Text(
              AppLocales.payment.choosePlan.tr,
              style: context.typo.headline3.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: Design.spacing.xs),
            Text(
              AppLocales.payment.choosePlanSub.tr,
              style: context.typo.bodyMedium.copyWith(
                color: colors.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            Obx(() {
              if (!Get.isRegistered<AuthController>()) {
                return const SizedBox.shrink();
              }
              final creditsLabel =
                  Get.find<AuthController>()
                      .currentUser
                      .value
                      ?.formattedCredits ??
                  '0';
              return Padding(
                padding: EdgeInsets.only(top: Design.spacing.md),
                child: Center(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: Design.spacing.md,
                      vertical: Design.spacing.xs + 3,
                    ),
                    decoration: BoxDecoration(
                      color: colors.neumo,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: colors.primary.withValues(alpha: 0.22),
                      ),
                      boxShadow: colors.neumoShadowSoft,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Design.icons.bolt,
                            size: 14,
                            color: colors.primary,
                          ),
                        ),
                        SizedBox(width: Design.spacing.xs + 2),
                        Text(
                          AppLocales.payment.creditsLeft.trParams({
                            'count': creditsLabel,
                          }),
                          style: context.typo.labelLarge.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            SizedBox(height: Design.spacing.lg),

            // Plan filter pills
            _buildFilterTabs(context),
            SizedBox(height: Design.spacing.md),

            // Sleek neumorphic search field
            _PaymentSearchBar(
              hint: AppLocales.payment.searchHint.tr,
              initialQuery: controller.searchQuery.value,
              isSearching:
                  controller.isLoading.value && controller.items.isNotEmpty,
              onSearchChanged: controller.onSearchChanged,
            ),
          ],
        );

        final mmpayEnabled = controller.myanmyanpayEnabled.value;
        final visibleProducts = mmpayEnabled
            ? controller.products.toList()
            : controller.products.where((p) => !p.isMmkOnly).toList();

        return AppPagyListView<ProductModel>(
          items: visibleProducts,
          isLoading: controller.isLoading.value,
          isLoadingMore: controller.isLoadingMore.value,
          hasMore: controller.hasMore,
          errorMessage: controller.errorMessage.value,
          onRefresh: controller.fetchData,
          onLoadMore: controller.loadMore,
          header: searchHeader,
          emptyMessage:
              'No products available matching your search or filters.',
          itemBuilder: (context, product, index) {
            return _buildProductCard(
              context,
              controller,
              product,
              showMmkPrice: mmpayEnabled,
            );
          },
        );
      }),
    );
  }

  Widget _buildFilterTabs(BuildContext context) {
    final filters = [
      (
        id: PaymentController.filterAll,
        label: AppLocales.payment.allPlans.tr,
        icon: null,
      ),
      (
        id: PaymentController.filterSubscription,
        label: AppLocales.payment.subscriptions.tr,
        icon: Icons.repeat_rounded,
      ),
      (
        id: PaymentController.filterOneTime,
        label: AppLocales.payment.oneTime.tr,
        icon: Icons.flash_on_rounded,
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          for (var i = 0; i < filters.length; i++) ...[
            if (i > 0) SizedBox(width: Design.spacing.sm),
            _PaymentFilterPill(
              label: filters[i].label,
              icon: filters[i].icon,
              selected: controller.selectedFilterId == filters[i].id,
              onTap: () => controller.selectFilterId(filters[i].id),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProductCard(
    BuildContext context,
    PaymentController controller,
    ProductModel product, {
    required bool showMmkPrice,
  }) {
    final colors = context.colors;
    final isFree = product.isFree;
    final hasAccess = controller.hasActiveAccess(product.id);
    final activeSub = controller.getActiveSubscription(product.id);
    final canceledSub = controller.getCanceledSubscription(product.id);
    final fullyCanceledSub = controller.getFullyCanceledSubscription(
      product.id,
    );
    final purchaseCount = controller.getPurchaseCount(product.id);

    return Container(
      margin: EdgeInsets.only(bottom: Design.spacing.sm),
      padding: EdgeInsets.all(Design.spacing.lg),
      decoration: BoxDecoration(
        color: colors.neumo,
        borderRadius: BorderRadius.circular(Design.spacing.radiusXLarge),
        border: hasAccess
            ? Border.all(
                color: colors.primary.withValues(alpha: 0.35),
                width: 1.2,
              )
            : null,
        boxShadow: colors.neumoShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: context.typo.headline4.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    if (product.description.isNotEmpty) ...[
                      SizedBox(height: Design.spacing.xs),
                      Text(
                        product.description,
                        style: context.typo.bodySmall.copyWith(
                          color: colors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: Design.spacing.sm),
              if (isFree && hasAccess)
                AppBadge(
                  text: AppLocales.payment.claimed.tr,
                  type: BadgeType.success,
                  icon: Design.icons.activeSubscription,
                )
              else if (!product.recurring && hasAccess)
                AppBadge(
                  text: AppLocales.payment.active.tr,
                  type: BadgeType.success,
                  icon: Design.icons.activeSubscription,
                )
              else if (activeSub != null)
                AppBadge(
                  text: AppLocales.payment.active.tr,
                  type: BadgeType.success,
                  icon: Design.icons.activeSubscription,
                )
              else if (canceledSub != null)
                AppBadge(
                  text: AppLocales.payment.expiring.tr,
                  type: BadgeType.warning,
                  icon: Design.icons.scheduledCancel,
                )
              else if (fullyCanceledSub != null)
                AppBadge(
                  text: AppLocales.payment.ended.tr,
                  type: BadgeType.error,
                  icon: Design.icons.canceledSubscription,
                )
              else
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.sm + 2,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    product.recurring
                        ? AppLocales.payment.subscriptions.tr
                        : AppLocales.payment.oneTime.tr,
                    style: context.typo.caption.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),

          // Active plan status banner
          if (hasAccess) ...[
            SizedBox(height: Design.spacing.md),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: Design.spacing.md,
                vertical: Design.spacing.sm,
              ),
              decoration: BoxDecoration(
                color: colors.success.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(Design.spacing.radiusMedium),
                border: Border.all(
                  color: colors.success.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.verified_rounded,
                    color: colors.success,
                    size: 18,
                  ),
                  SizedBox(width: Design.spacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppLocales.payment.active.tr,
                          style: context.typo.labelMedium.copyWith(
                            color: colors.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          AppLocales.payment.successDesc.tr,
                          style: context.typo.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          Divider(
            height: Design.spacing.xl,
            color: colors.border.withValues(alpha: 0.5),
          ),

          // Pricing row (USD + optional yearly strikethrough savings + optional MMK)
          Builder(
            builder: (context) {
              final comparison = _yearlyComparisonFor(controller, product);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: Design.spacing.xs + 2,
                    runSpacing: 4,
                    children: [
                      Text(
                        product.price,
                        style: context.typo.headline2.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        product.recurring
                            ? '/ ${product.periodLabel}'
                            : '· ${AppLocales.payment.oneTime.tr}',
                        style: context.typo.labelMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      if (comparison != null)
                        Text(
                          comparison.originalUsd,
                          style: context.typo.bodyLarge.copyWith(
                            color: colors.textMuted,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: colors.textMuted,
                            decorationThickness: 2,
                          ),
                        ),
                    ],
                  ),
                  if (comparison != null) ...[
                    SizedBox(height: Design.spacing.xs),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: Design.spacing.sm + 2,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colors.success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: colors.success.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        'Save ${comparison.savingsUsd} (${comparison.savingsPercent}% off)',
                        style: context.typo.caption.copyWith(
                          color: colors.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                  if (showMmkPrice &&
                      product.hasMmkPrice &&
                      product.formattedMmkPrice != null) ...[
                    SizedBox(height: Design.spacing.xs),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: Design.spacing.xs + 2,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: Design.spacing.sm,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            product.formattedMmkPrice!,
                            style: context.typo.labelMedium.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (product.recurring)
                          Text(
                            '/ ${product.periodLabel}',
                            style: context.typo.caption.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        if (comparison?.originalMmk != null)
                          Text(
                            comparison!.originalMmk!,
                            style: context.typo.caption.copyWith(
                              color: colors.textMuted,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.lineThrough,
                              decorationColor: colors.textMuted,
                              decorationThickness: 1.8,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
          SizedBox(height: Design.spacing.lg),

          // Actions
          _buildActionButtons(
            context,
            controller,
            product,
            isFree,
            hasAccess,
            activeSub,
            canceledSub,
            fullyCanceledSub,
            purchaseCount,
          ),
        ],
      ),
    );
  }

  ({
    String originalUsd,
    String savingsUsd,
    int savingsPercent,
    String? originalMmk,
  })?
  _yearlyComparisonFor(PaymentController controller, ProductModel product) {
    if (!product.recurring || product.interval != 'year' || product.isFree) {
      return null;
    }

    ProductModel? monthly;
    for (final candidate in controller.products) {
      if (candidate.recurring &&
          candidate.interval == 'month' &&
          !candidate.isFree &&
          candidate.currency.toLowerCase() == product.currency.toLowerCase() &&
          candidate.unitAmount > 0) {
        monthly = candidate;
        break;
      }
    }
    if (monthly == null) return null;

    final annualized = monthly.unitAmount * 12;
    if (annualized <= product.unitAmount) return null;

    final savings = annualized - product.unitAmount;
    final savingsPercent = ((savings / annualized) * 100).round();

    String? originalMmk;
    final monthlyMmk = monthly.mmkAmount ?? 0;
    final yearlyMmk = product.mmkAmount ?? 0;
    if (monthlyMmk > 0 && yearlyMmk > 0 && monthlyMmk * 12 > yearlyMmk) {
      originalMmk = formatPaymentAmount(monthlyMmk * 12, 'mmk');
    }

    return (
      originalUsd: formatPaymentAmount(annualized, product.currency),
      savingsUsd: formatPaymentAmount(savings, product.currency),
      savingsPercent: savingsPercent,
      originalMmk: originalMmk,
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    PaymentController controller,
    ProductModel product,
    bool isFree,
    bool hasAccess,
    SubscriptionModel? activeSub,
    SubscriptionModel? canceledSub,
    SubscriptionModel? fullyCanceledSub,
    int purchaseCount,
  ) {
    final colors = context.colors;

    // 1. Free Product Flow
    if (isFree) {
      if (hasAccess) {
        return AppButton(
          type: EButtonType.secondary,
          isExpanded: true,
          text: AppLocales.payment.claimed.tr,
          onPressed: null,
        );
      }

      return AppButton(
        isExpanded: true,
        text: AppLocales.payment.claimNow.tr,
        onPressed: () => controller.startCheckout(product.id),
      );
    }

    // 2. Active subscription -> Unlocked button + Stripe cancel (or store note)
    if (activeSub != null) {
      final periodEnd = activeSub.currentPeriodEnd != null
          ? AppDateTime.formatLocalDate(activeSub.currentPeriodEnd)
          : 'end of period';
      final isStripe =
          activeSub.provider == null || activeSub.provider == 'stripe';
      final isMmpay = activeSub.provider == 'myanmyanpay';
      final statusCaption = isStripe
          ? AppLocales.payment.renewsOn.trParams({'date': periodEnd})
          : AppLocales.payment.accessUntil.trParams({'date': periodEnd});

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            isExpanded: true,
            text: AppLocales.payment.active.tr,
            onPressed: () {
              AppSnackbar.success('${product.name} · $statusCaption');
            },
          ),
          SizedBox(height: Design.spacing.sm),
          Text(
            statusCaption,
            style: context.typo.caption.copyWith(color: colors.textSecondary),
            textAlign: TextAlign.center,
          ),
          if (isStripe) ...[
            SizedBox(height: Design.spacing.sm),
            AppButton(
              type: EButtonType.secondary,
              isExpanded: true,
              text: AppLocales.payment.cancelSubscription.tr,
              onPressed: () async {
                final ok = await AppDialog.confirm(
                  context: context,
                  title: AppLocales.setting.cancelSubTitle.tr,
                  message: AppLocales.setting.cancelSubConfirmMsg.tr,
                  confirmLabel: AppLocales.setting.cancelSubTitle.tr,
                  destructive: true,
                );
                if (ok) controller.cancelSubscription(activeSub.id);
              },
            ),
          ] else if (!isMmpay) ...[
            SizedBox(height: Design.spacing.xs),
            Text(
              activeSub.provider == 'app_store'
                  ? 'Manage renewal in App Store settings.'
                  : 'Manage renewal in Google Play settings.',
              style: context.typo.caption.copyWith(color: colors.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      );
    }

    // 3. Canceled (pending end of cycle) -> Unlocked + Resume button (Stripe)
    if (canceledSub != null) {
      final periodEnd = canceledSub.currentPeriodEnd != null
          ? AppDateTime.formatLocalDate(canceledSub.currentPeriodEnd)
          : 'end of period';
      final isStripe =
          canceledSub.provider == null || canceledSub.provider == 'stripe';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            isExpanded: true,
            text: '${AppLocales.payment.active.tr} · ${AppLocales.payment.expiring.tr}',
            onPressed: () {
              AppSnackbar.success(
                AppLocales.payment.accessUntil.trParams({'date': periodEnd}),
              );
            },
          ),
          SizedBox(height: Design.spacing.sm),
          Text(
            AppLocales.payment.accessUntil.trParams({'date': periodEnd}),
            style: context.typo.caption.copyWith(
              color: colors.warning,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          if (isStripe) ...[
            SizedBox(height: Design.spacing.sm),
            AppButton(
              type: EButtonType.secondary,
              isExpanded: true,
              text: AppLocales.payment.resumeSubscription.tr,
              onPressed: () => controller.resumeSubscription(canceledSub.id),
            ),
          ],
        ],
      );
    }

    // 4. Already subscribed on another recurring plan (prevent accidental double-buy)
    if (product.recurring && controller.hasAnyActiveSubscription) {
      return AppButton(
        type: EButtonType.secondary,
        isExpanded: true,
        text: AppLocales.payment.activePlanEnabled.tr,
        onPressed: null,
      );
    }

    // 5. Fully canceled / ended -> Subscribe again
    if (fullyCanceledSub != null) {
      return AppButton(
        isExpanded: true,
        text: AppLocales.payment.subscribeAgain.tr,
        onPressed: () => CheckoutBottomSheet.show(context, product),
      );
    }

    // 5. One-time purchase product with active access
    if (!product.recurring && hasAccess) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            isExpanded: true,
            text: AppLocales.payment.buyAgain.tr,
            onPressed: () => CheckoutBottomSheet.show(context, product),
          ),
          if (purchaseCount > 0) ...[
            SizedBox(height: Design.spacing.xs + 2),
            Text(
              purchaseCount > 1
                  ? AppLocales.payment.purchasedTimes.trParams({
                      'count': '$purchaseCount',
                    })
                  : AppLocales.payment.purchasedOnce.tr,
              style: context.typo.caption.copyWith(color: colors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      );
    }

    // 6. One-time purchase product previously purchased
    if (!product.recurring && purchaseCount > 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            isExpanded: true,
            text: AppLocales.payment.buyAgain.tr,
            onPressed: () => CheckoutBottomSheet.show(context, product),
          ),
          SizedBox(height: Design.spacing.xs + 2),
          Text(
            purchaseCount > 1
                ? AppLocales.payment.purchasedTimes.trParams({
                    'count': '$purchaseCount',
                  })
                : AppLocales.payment.purchasedOnce.tr,
            style: context.typo.caption.copyWith(color: colors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    // 7. Default Subscribe / Buy button -> open currency/checkout picker
    return AppButton(
      isExpanded: true,
      text: product.recurring
          ? AppLocales.payment.subscribeNow.tr
          : AppLocales.payment.buyNow.tr,
      onPressed: () => CheckoutBottomSheet.show(context, product),
    );
  }
}

class _PaymentFilterPill extends StatelessWidget {
  const _PaymentFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (selected) {
      return GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.md,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(colors.primary, Colors.white, 0.14)!,
                colors.primary,
                Color.lerp(colors.primary, Colors.black, 0.08)!,
              ],
            ),
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: colors.primary.withValues(alpha: 0.32),
                offset: const Offset(0, 4),
                blurRadius: 10,
                spreadRadius: -1,
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.55),
                offset: const Offset(-2, -2),
                blurRadius: 6,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: colors.onPrimary),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: context.typo.labelMedium.copyWith(
                  color: colors.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return AppNeumoPressable(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      soft: true,
      radius: 999,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.md,
        vertical: 9,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: colors.textSecondary),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: context.typo.labelMedium.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentSearchBar extends StatefulWidget {
  const _PaymentSearchBar({
    required this.hint,
    required this.initialQuery,
    required this.isSearching,
    required this.onSearchChanged,
  });

  final String hint;
  final String initialQuery;
  final bool isSearching;
  final ValueChanged<String> onSearchChanged;

  @override
  State<_PaymentSearchBar> createState() => _PaymentSearchBarState();
}

class _PaymentSearchBarState extends State<_PaymentSearchBar> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialQuery);
  }

  @override
  void didUpdateWidget(covariant _PaymentSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery != oldWidget.initialQuery &&
        _textController.text != widget.initialQuery) {
      _textController.text = widget.initialQuery;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasQuery = _textController.text.isNotEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      height: 46,
      padding: EdgeInsets.symmetric(horizontal: Design.spacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: hasQuery
              ? colors.primary.withValues(alpha: 0.45)
              : colors.border.withValues(alpha: 0.6),
          width: hasQuery ? 1.2 : 1,
        ),
        boxShadow: colors.neumoShadowSoft,
      ),
      child: Row(
        children: [
          Icon(
            Design.icons.search,
            size: 19,
            color: hasQuery ? colors.primary : colors.textMuted,
          ),
          SizedBox(width: Design.spacing.sm),
          Expanded(
            child: TextField(
              controller: _textController,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              onChanged: (value) {
                setState(() {});
                widget.onSearchChanged(value.trim());
              },
              cursorColor: colors.primary,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.zero,
                filled: true,
                fillColor: Colors.transparent,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: widget.hint,
                hintStyle: context.typo.bodyMedium.copyWith(
                  color: colors.textMuted,
                  height: 1.4,
                ),
              ),
              style: context.typo.bodyMedium.copyWith(
                color: colors.textPrimary,
                height: 1.4,
              ),
            ),
          ),
          if (widget.isSearching)
            SizedBox(
              width: 18,
              height: 18,
              child: AppLoading(
                size: LoadingSize.small,
                color: colors.primary,
              ),
            )
          else if (hasQuery)
            Material(
              color: colors.card,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  HapticFeedback.selectionClick();
                  _textController.clear();
                  setState(() {});
                  widget.onSearchChanged('');
                },
                child: SizedBox(
                  height: 24,
                  width: 24,
                  child: Icon(
                    Design.icons.close,
                    size: 14,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
