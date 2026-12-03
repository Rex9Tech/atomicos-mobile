// lib/modules/payment/pages/payment.page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:rexone_mobile/constants/constants.dart';
import 'package:rexone_mobile/design/design.dart';
import 'package:rexone_mobile/helpers/helpers.dart';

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

        return AppPagyListView<ProductModel>(
          items: controller.products,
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
            final isLast = index == controller.products.length - 1;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildProductCard(context, controller, product),
                if (isLast && controller.purchases.isNotEmpty) ...[
                  SizedBox(height: Design.spacing.xl),
                  Row(
                    children: [
                      Icon(
                        Icons.receipt_long_rounded,
                        size: 20,
                        color: colors.primary,
                      ),
                      SizedBox(width: Design.spacing.xs + 2),
                      Text(
                        AppLocales.payment.purchases.tr,
                        style: context.typo.headline4.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: Design.spacing.md),
                  ...controller.purchases.map(
                    (p) => _buildPurchaseTile(context, p),
                  ),
                  SizedBox(height: Design.spacing.xxl),
                ],
              ],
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
    ProductModel product,
  ) {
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

          // Pricing row (USD + optional MMK when MyanMyanPay is enabled)
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                product.price,
                style: context.typo.headline2.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: Design.spacing.xs),
              Text(
                product.recurring
                    ? '/ ${product.periodLabel}'
                    : '· ${AppLocales.payment.oneTime.tr}',
                style: context.typo.labelMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          if (controller.myanmyanpayEnabled.value &&
              product.hasMmkPrice &&
              (product.mmkPrice?.trim().isNotEmpty ?? false)) ...[
            SizedBox(height: Design.spacing.xs),
            Row(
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
                    'MMK ${product.mmkPrice}',
                    style: context.typo.labelMedium.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(width: Design.spacing.xs),
                Text(
                  product.recurring ? '/ ${product.periodLabel}' : '',
                  style: context.typo.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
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

    // 2. Active subscription -> Unlocked button + Cancel button
    if (activeSub != null) {
      final periodEnd = activeSub.currentPeriodEnd != null
          ? AppDateTime.formatLocalDate(activeSub.currentPeriodEnd)
          : 'end of period';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            isExpanded: true,
            text: 'Access Unlocked 🎉',
            onPressed: () {
              AppSnackbar.success(
                'useAccess verified: Subscription active for ${product.name}',
              );
            },
          ),
          SizedBox(height: Design.spacing.sm),
          Text(
            AppLocales.payment.renewsOn.trParams({'date': periodEnd}),
            style: context.typo.caption.copyWith(color: colors.textSecondary),
            textAlign: TextAlign.center,
          ),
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
        ],
      );
    }

    // 3. Canceled (pending end of cycle) -> Unlocked + Resume button
    if (canceledSub != null) {
      final periodEnd = canceledSub.currentPeriodEnd != null
          ? AppDateTime.formatLocalDate(canceledSub.currentPeriodEnd)
          : 'end of period';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            isExpanded: true,
            text: 'Access Unlocked (Expiring)',
            onPressed: () {
              AppSnackbar.success(
                'useAccess verified: Access active until $periodEnd',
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
          SizedBox(height: Design.spacing.sm),
          AppButton(
            type: EButtonType.secondary,
            isExpanded: true,
            text: AppLocales.payment.resumeSubscription.tr,
            onPressed: () => controller.resumeSubscription(canceledSub.id),
          ),
        ],
      );
    }

    // 4. Fully canceled / ended -> Subscribe again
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

  Widget _buildPurchaseTile(BuildContext context, PurchaseModel p) {
    final colors = context.colors;

    return AppNeumoSurface(
      soft: true,
      radius: Design.spacing.radiusLarge,
      margin: EdgeInsets.only(bottom: Design.spacing.sm),
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.md,
        vertical: Design.spacing.md,
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              p.paid ? Icons.check_circle_outline_rounded : Icons.schedule_rounded,
              size: 20,
              color: p.paid ? colors.primary : colors.warning,
            ),
          ),
          SizedBox(width: Design.spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.productName ?? AppLocales.payment.paymentLabel.tr,
                  style: context.typo.labelLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (p.createdAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    AppDateTime.formatLocalDate(p.createdAt),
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
            text: p.paid ? AppLocales.payment.paid.tr : p.status,
            type: p.paid ? BadgeType.success : BadgeType.warning,
          ),
        ],
      ),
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
