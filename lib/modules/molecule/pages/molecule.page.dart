// lib/modules/molecule/pages/molecule.page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rexone_mobile/constants/constants.dart';
import 'package:rexone_mobile/design/design.dart';
import 'package:rexone_mobile/routes/app.routes.dart';

import '../controllers/molecule.controller.dart';
import '../../home/pages/widgets/atom_card.dart';

/// One molecule: every atom organised into it, plus an entry that hands the
/// whole molecule (all of its atoms) to the AI.
class MoleculePage extends StatefulWidget {
  const MoleculePage({super.key});

  @override
  State<MoleculePage> createState() => _MoleculePageState();
}

class _MoleculePageState extends State<MoleculePage> {
  late final MoleculeController controller;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    final map = args is Map ? args : const <String, dynamic>{};
    controller = MoleculeController(
      moleculeId: map['molecule_id']?.toString() ?? '',
      moleculeName: map['molecule_name']?.toString() ?? '',
    )..onInit();
  }

  @override
  void dispose() {
    controller.onClose();
    super.dispose();
  }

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
            child: _buildHeader(context),
          ),
          SizedBox(height: Design.spacing.sm),
          Expanded(child: Obx(() => _buildBody(context))),
          _buildBottomDock(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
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
        SizedBox(width: Design.spacing.md),
        AppNeumoSurface(
          circle: true,
          soft: true,
          width: 40,
          height: 40,
          padding: EdgeInsets.zero,
          color: colors.primary.withValues(alpha: 0.12),
          child: Icon(
            Design.icons.molecule,
            size: Design.spacing.iconSmall,
            color: colors.primary,
          ),
        ),
        SizedBox(width: Design.spacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                controller.moleculeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.typo.headline4.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Obx(
                () => Text(
                  (controller.atoms.length == 1
                          ? AppLocales.molecule.atomsCountOne
                          : AppLocales.molecule.atomsCount)
                      .trParams({
                    'count': '${controller.atoms.length}',
                  }),
                  style: context.typo.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    if (controller.isLoading.value) {
      return _buildLoading(context);
    }
    if (controller.hasError.value && controller.atoms.isEmpty) {
      return _buildError(context);
    }
    if (controller.atoms.isEmpty) {
      return _buildEmpty(context);
    }

    final atoms = controller.atoms;
    return RefreshIndicator(
      onRefresh: controller.reload,
      color: context.colors.primary,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.extentAfter < 320) {
            controller.loadMore();
          }
          return false;
        },
        child: ListView.separated(
          // Full-width viewport with inner horizontal padding so neumorphic
          // side shadows on every AtomCard render cleanly without clipping.
          clipBehavior: Clip.hardEdge,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            Design.spacing.screenPadding,
            Design.spacing.md,
            Design.spacing.screenPadding,
            Design.spacing.xxl,
          ),
          itemCount: atoms.length + (controller.hasMore.value ? 1 : 0),
          separatorBuilder: (_, index) => SizedBox(height: Design.spacing.md),
          itemBuilder: (context, index) {
            if (index == atoms.length) {
              return _buildLoadMoreFooter(context);
            }
            return AtomCard(atom: atoms[index]);
          },
        ),
      ),
    );
  }

  Widget _buildLoadMoreFooter(BuildContext context) {
    if (!controller.isLoadingMore.value) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.symmetric(vertical: Design.spacing.md),
      child: Center(
        child: SizedBox(
          height: 22,
          width: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: context.colors.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildLoading(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.screenPadding,
        vertical: Design.spacing.md,
      ),
      child: const AppSkeletonList(itemCount: 3, itemHeight: 132),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final colors = context.colors;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: Design.spacing.screenPadding),
        child: AppNeumoSurface(
          radius: Design.spacing.radiusXLarge,
          padding: EdgeInsets.all(Design.spacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppNeumoSurface(
                circle: true,
                soft: true,
                width: 56,
                height: 56,
                padding: EdgeInsets.zero,
                color: colors.primary.withValues(alpha: 0.12),
                child: Icon(
                  Design.icons.emptyBox,
                  size: 28,
                  color: colors.primary,
                ),
              ),
              SizedBox(height: Design.spacing.md),
              Text(
                AppLocales.molecule.empty.tr,
                textAlign: TextAlign.center,
                style: context.typo.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: Design.spacing.xs),
              Text(
                AppLocales.molecule.emptySub.tr,
                textAlign: TextAlign.center,
                style: context.typo.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    final colors = context.colors;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: Design.spacing.screenPadding),
        child: AppNeumoSurface(
          radius: Design.spacing.radiusXLarge,
          padding: EdgeInsets.all(Design.spacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Design.icons.warning, size: 40, color: colors.textMuted),
              SizedBox(height: Design.spacing.md),
              Text(
                AppLocales.molecule.loadFailed.tr,
                textAlign: TextAlign.center,
                style: context.typo.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: Design.spacing.xs),
              Text(
                AppLocales.molecule.loadFailedSub.tr,
                textAlign: TextAlign.center,
                style: context.typo.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              SizedBox(height: Design.spacing.lg),
              SizedBox(
                width: 180,
                child: AppButton(
                  text: AppLocales.atom.retry.tr,
                  onPressed: controller.reload,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Hands the whole neuron — every atom inside it — to the AI.
  Widget _buildBottomDock(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Design.spacing.screenPadding,
        Design.spacing.sm,
        Design.spacing.screenPadding,
        Design.spacing.lg,
      ),
      child: AppButton(
        text: AppLocales.molecule.ask.tr,
        icon: Design.icons.sparkles,
        isExpanded: true,
        onPressed: () => AppRoutes.toAi(
          mode: 'ask',
          moleculeId: controller.moleculeId,
          moleculeName: controller.moleculeName,
        ),
      ),
    );
  }
}
