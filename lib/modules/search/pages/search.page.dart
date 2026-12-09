// lib/modules/search/pages/search.page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/routes/app.routes.dart';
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
          width: 44,
          height: 44,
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
          return AppNeumoSurface(
            depth: ENeumoDepth.inset,
            soft: true,
            radius: 999,
            height: 48,
            padding: EdgeInsets.symmetric(horizontal: Design.spacing.md),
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
                    scale: Tween<double>(begin: 0.95, end: 1.0).animate(
                      CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
                    ),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: hasQuery
                      ? GestureDetector(
                          key: const ValueKey('clear'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            controller.clear();
                          },
                          child: SizedBox(
                            height: 44,
                            width: 44,
                            child: Center(
                              child: Container(
                                height: 28,
                                width: 28,
                                decoration: BoxDecoration(
                                  color: colors.card,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Design.icons.close,
                                  size: 15,
                                  color: colors.textSecondary,
                                ),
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
          vertical: Design.spacing.md,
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
        return const AppSkeletonList();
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
          Design.spacing.lg + Design.spacing.xs,
          Design.spacing.screenPadding,
          Design.spacing.xxl + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: controller.results.length,
        separatorBuilder: (_, _) => SizedBox(height: Design.spacing.lg),
        itemBuilder: (_, index) => AtomCard(atom: controller.results[index]),
      );
    });
  }

  Widget _buildEmptyState(BuildContext context) {
    final isWorkspaceEmpty =
        !controller.workspaceHasAnyAtoms.value &&
        controller.query.value.isEmpty &&
        controller.selectedFilter.value == 'all';

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(Design.spacing.screenPadding),
        child: isWorkspaceEmpty
            ? AppEmptyState(
                icon: Design.icons.sparkles,
                title: AppLocales.search.workspaceEmptyTitle.tr,
                subtitle: AppLocales.search.workspaceEmptyMessage.tr,
                primaryLabel: AppLocales.home.recordMeeting.tr,
                primaryIcon: Design.icons.mic,
                onPrimaryTap: AppRoutes.toLiveActivity,
                secondaryLabel: AppLocales.home.writeNoteCta.tr,
                onSecondaryTap: () => AppRoutes.toAtomCreate(mode: 'note'),
              )
            : AppEmptyState(
                icon: Design.icons.search,
                title: AppLocales.search.emptyTitle.tr,
                subtitle: AppLocales.search.emptyMessage.tr,
                primaryLabel: controller.query.value.isNotEmpty
                    ? AppLocales.search.clearSearch.tr
                    : AppLocales.search.showAll.tr,
                onPrimaryTap: controller.query.value.isNotEmpty
                    ? controller.clear
                    : () => controller.selectFilter('all'),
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
            gradient: colors.neumoPrimaryGradient(),
            borderRadius: BorderRadius.circular(999),
            boxShadow: colors.neumoPrimaryShadowSoft,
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
