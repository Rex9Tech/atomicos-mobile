// lib/modules/molecule/pages/molecule.page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/routes/app.routes.dart';

import '../controllers/molecule.controller.dart';
import '../../home/pages/widgets/atom_card.dart';

/// One molecule: every atom organised into it, plus an entry that hands the
/// whole molecule (all of its atoms) to the AI.
class MoleculePage extends GetView<MoleculeController> {
  const MoleculePage({super.key});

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
          color: colors.neumoTinted,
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
              Obx(() {
                final count = controller.totalCount.value;
                return Text(
                  (count == 1
                          ? AppLocales.molecule.atomsCountOne
                          : AppLocales.molecule.atomsCount)
                      .trParams({'count': '$count'}),
                  style: context.typo.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                );
              }),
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
            Design.spacing.lg + Design.spacing.xs,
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
      child: const Center(child: AppLoading(size: LoadingSize.small)),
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
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(Design.spacing.screenPadding),
        child: AppEmptyState(
          icon: Design.icons.emptyBox,
          title: AppLocales.molecule.empty.tr,
          subtitle: AppLocales.molecule.emptySub.tr,
          primaryLabel: AppLocales.home.recordMeeting.tr,
          primaryIcon: Design.icons.mic,
          onPrimaryTap: () {
            if (!requireOnline()) return;
            AppRoutes.toLiveActivity();
          },
          secondaryLabel: AppLocales.home.writeNoteCta.tr,
          onSecondaryTap: () {
            if (!requireOnline()) return;
            AppRoutes.toAtomCreate(mode: 'note');
          },
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(Design.spacing.screenPadding),
        child: AppToneCard(
          tone: EAppToneCardTone.error,
          leadingIcon: Design.icons.warning,
          title: AppLocales.molecule.loadFailed.tr,
          subtitle: AppLocales.molecule.loadFailedSub.tr,
          footer: AppButton(
            text: AppLocales.atom.retry.tr,
            isExpanded: true,
            onPressed: controller.reload,
          ),
        ),
      ),
    );
  }

  /// Hands the whole neuron - every atom inside it - to the AI.
  Widget _buildBottomDock(BuildContext context) {
    return Obx(() {
      if (controller.totalCount.value == 0 && controller.atoms.isEmpty) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: EdgeInsets.fromLTRB(
          Design.spacing.screenPadding,
          Design.spacing.sm,
          Design.spacing.screenPadding,
          Design.spacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        child: AppAskButton(
          label: AppLocales.molecule.ask.tr,
          onTap: () {
            if (!requireOnline()) return;
            AppRoutes.toAi(
              mode: 'ask',
              moleculeId: controller.moleculeId,
              moleculeName: controller.moleculeName,
            );
          },
        ),
      );
    });
  }
}
