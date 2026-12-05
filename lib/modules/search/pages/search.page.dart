// lib/modules/search/pages/search.page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../../home/pages/widgets/atom_card.dart';
import '../controllers/search.controller.dart';

/// Shared between Home's search bar and this screen's field so the bar morphs
/// into the field while the route animates.
const String kSearchBarHeroTag = 'home-search-bar';

/// Dedicated search screen: focused field, category chips, results and the
/// "No result found" state.
class SearchPage extends GetView<AtomSearchController> {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppPage(
      backgroundColor: colors.background,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              Design.spacing.md,
              Design.spacing.screenPadding,
              0,
            ),
            child: _buildTopBar(context),
          ),
          SizedBox(height: Design.spacing.md),
          _buildFilterRow(context),
          SizedBox(height: Design.spacing.xs),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        AppNeumoPressable(
          onTap: Get.back,
          circle: true,
          soft: true,
          width: 46,
          height: 46,
          padding: EdgeInsets.zero,
          child: Icon(
            Design.icons.backArrow,
            size: Design.spacing.iconSmall,
            color: colors.textSecondary,
          ),
        ),
        SizedBox(width: Design.spacing.sm),
        Expanded(child: _buildSearchField(context)),
      ],
    );
  }

  Widget _buildSearchField(BuildContext context) {
    final colors = context.colors;

    return Hero(
      tag: kSearchBarHeroTag,
      child: Material(
        type: MaterialType.transparency,
        child: Obx(() {
          final hasQuery = controller.query.value.isNotEmpty;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 48,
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
                  size: 20,
                  color: hasQuery ? colors.primary : colors.textMuted,
                ),
                SizedBox(width: Design.spacing.sm),
                Expanded(
                  child: TextField(
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    controller: controller.searchController,
                    onChanged: controller.onQueryChanged,
                    autofocus: true,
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
                      hintText: AppLocales.search.placeholder.tr,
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
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  transitionBuilder: (child, anim) => ScaleTransition(
                    scale: anim,
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: hasQuery
                      ? Material(
                          key: const ValueKey('clear'),
                          color: colors.card,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              controller.clear();
                            },
                            child: SizedBox(
                              height: 26,
                              width: 26,
                              child: Icon(
                                Design.icons.close,
                                size: 15,
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(key: ValueKey('empty')),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildFilterRow(BuildContext context) {
    final categoryService = Get.find<CategoryService>();

    return Obx(
      () => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: EdgeInsets.symmetric(
          horizontal: Design.spacing.screenPadding,
          vertical: 6,
        ),
        child: Row(
          children: [
            // 'All' is fixed; the rest are the current user's own neurons.
            _SearchChip(
              label: AppLocales.home.filterAll.tr,
              selected: controller.selectedFilter.value == 'all',
              onTap: () => controller.selectFilter('all'),
            ),
            for (final category in categoryService.categories) ...[
              SizedBox(width: Design.spacing.sm),
              _SearchChip(
                label: category.name,
                selected: controller.selectedFilter.value == category.id,
                onTap: () => controller.selectFilter(category.id),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value && controller.results.isEmpty) {
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.screenPadding,
            vertical: Design.spacing.sm,
          ),
          child: const AppSkeletonList(),
        );
      }
      if (controller.isEmptyResult) {
        return _buildEmptyState(context);
      }
      return ListView.separated(
        // Clip to the viewport vertically while keeping horizontal screen
        // padding inside the list so AtomCard side shadows are never clipped.
        clipBehavior: Clip.hardEdge,
        padding: EdgeInsets.fromLTRB(
          Design.spacing.screenPadding,
          Design.spacing.sm,
          Design.spacing.screenPadding,
          Design.spacing.xxl,
        ),
        itemCount: controller.results.length,
        separatorBuilder: (_, _) => SizedBox(height: Design.spacing.lg),
        itemBuilder: (_, index) => AtomCard(atom: controller.results[index]),
      );
    });
  }

  Widget _buildEmptyState(BuildContext context) {
    final colors = context.colors;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: Design.spacing.screenPadding),
        child: AppNeumoSurface(
          soft: true,
          radius: Design.spacing.radiusXLarge,
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.xl,
            vertical: Design.spacing.xxxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                alignment: Alignment.bottomRight,
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Design.icons.emptyBox,
                      size: 36,
                      color: colors.primary.withValues(alpha: 0.7),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colors.border.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Icon(
                      Design.icons.search,
                      size: 14,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: Design.spacing.lg),
              Text(
                AppLocales.search.emptyTitle.tr,
                style: context.typo.headline4.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: Design.spacing.xs),
              Text(
                AppLocales.search.emptyMessage.tr,
                textAlign: TextAlign.center,
                style: context.typo.bodyMedium.copyWith(
                  color: colors.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchChip extends StatelessWidget {
  const _SearchChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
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
            vertical: 8,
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
          child: Text(
            label,
            style: context.typo.labelMedium.copyWith(
              color: colors.onPrimary,
              fontWeight: FontWeight.w700,
            ),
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
        vertical: 8,
      ),
      child: Text(
        label,
        style: context.typo.labelMedium.copyWith(
          color: colors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
