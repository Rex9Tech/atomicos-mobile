import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:rexone_mobile/constants/constants.dart';
import 'package:rexone_mobile/design/design.dart';
import 'package:rexone_mobile/helpers/helpers.dart';
import 'package:rexone_mobile/modules/ai/helpers/ask_with_neuron.helper.dart';
import 'package:rexone_mobile/routes/app.routes.dart';
import 'package:rexone_mobile/services/services.dart';

import '../../auth/auth.dart';
import '../../setting/helpers/google_calendar_connect.helper.dart';
import '../controllers/home.controller.dart';
import '../data/models/models.dart';
import '../widgets/home_speed_dial.dart';
import '../widgets/meetings_block.dart';
import 'widgets/notification_bell.dart';

/// The workspace home: the user's neurons. Each neuron card opens that
/// neuron's atoms; the list of atoms itself lives on the neuron screen.
class HomePage extends GetView<AuthController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppPage(
      backgroundColor: colors.background,
      padding: EdgeInsets.zero,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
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
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: Design.spacing.screenPadding,
                ),
                child: _buildGreeting(context),
              ),
              SizedBox(height: Design.spacing.sm),
              Expanded(child: _buildWorkspaceBody(context)),
            ],
          ),
          HomeSpeedDial(
            onNewAtom: () => _showCreateSheet(context),
            onAskAtom: () => askWithNeuronPicker(),
            onSearch: AppRoutes.toSearch,
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        AppNeumoSurface(
          soft: true,
          radius: Design.spacing.radiusLarge,
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.md,
            vertical: Design.spacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Design.icons.home,
                size: Design.spacing.iconSmall,
                color: colors.textSecondary,
              ),
              SizedBox(width: Design.spacing.sm),
              Text(
                'AtomicOS',
                style: context.typo.labelMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        Obx(() {
          final credits = controller.currentUser.value?.credits ?? 0;
          return Tooltip(
            message: AppLocales.payment.creditsLeft.trParams({
              'count': '$credits',
            }),
            child: AppNeumoPressable(
              onTap: AppRoutes.toPayment,
              soft: true,
              radius: 999,
              margin: EdgeInsets.only(right: Design.spacing.sm),
              padding: EdgeInsets.symmetric(
                horizontal: Design.spacing.sm,
                vertical: Design.spacing.xs,
              ),
              color: colors.primary.withValues(alpha: 0.12),
              semanticLabel: AppLocales.payment.creditsLeft.trParams({
                'count': '$credits',
              }),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Design.icons.bolt, size: 14, color: colors.primary),
                  SizedBox(width: 3),
                  Text(
                    '$credits',
                    style: context.typo.labelMedium.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const NotificationBell(),
        SizedBox(width: Design.spacing.sm),
        Obx(() {
          final user = controller.currentUser.value;
          final displayName =
              (user?.name?.trim().isNotEmpty ?? false)
                  ? user!.name
                  : (user?.username?.trim().isNotEmpty ?? false)
                  ? user!.username
                  : user?.email;

          return AppAvatar(
            url: user?.photo,
            name: displayName,
            radius: 16,
            onTap: AppRoutes.toSettings,
          );
        }),
      ],
    );
  }

  Widget _buildGreeting(BuildContext context) {
    final colors = context.colors;

    return Obx(() {
      final user = controller.currentUser.value;
      final displayName =
          user?.name?.split(' ').first ??
          user?.username ??
          user?.email.split('@').first ??
          'there';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocales.home.greeting.trParams({'name': displayName}),
            style: context.typo.headline2.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: Design.spacing.xs),
          Text(
            AppLocales.home.weekInAtoms.tr,
            style: context.typo.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      );
    });
  }

  Widget _buildMoleculesHeader(BuildContext context) {
    final colors = context.colors;
    final categoryService = Get.find<CategoryService>();

    return Row(
      children: [
        Expanded(
          child: Obx(
            () => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocales.home.molecules.tr,
                  style: context.typo.labelLarge,
                ),
                SizedBox(height: 2),
                Text(
                  AppLocales.home.moleculesCount.trParams({
                    'count': '${categoryService.categories.length}',
                  }),
                  style: context.typo.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: Design.spacing.sm),
        // Opposite the title: add a new molecule.
        AppNeumoPressable(
          onTap: () => _showAddMoleculeDialog(context),
          circle: true,
          soft: true,
          width: 44,
          height: 44,
          padding: EdgeInsets.zero,
          semanticLabel: AppLocales.category.createNew.tr,
          child: Icon(
            Design.icons.add,
            size: Design.spacing.iconSmall,
            color: colors.primary,
          ),
        ),
      ],
    );
  }

  /// "+" next to the Molecules title: name a new molecule in a small dialog;
  /// it is created via the user endpoint and the home list refreshes in place.
  Future<void> _showAddMoleculeDialog(BuildContext context) async {
    final categoryService = Get.find<CategoryService>();
    final textController = TextEditingController();
    final name = await Get.dialog<String>(
      AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Design.spacing.radiusXLarge),
        ),
        title: Text(
          AppLocales.category.quickAdd.tr,
          style: context.typo.headline4.copyWith(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          controller: textController,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: AppLocales.category.nameHint.tr,
          ),
          onSubmitted: (value) {
            Get.closeAllSnackbars();
            Get.back(result: value.trim());
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.closeAllSnackbars();
              Get.back();
            },
            child: Text(AppLocales.common.cancel.tr),
          ),
          TextButton(
            onPressed: () {
              Get.closeAllSnackbars();
              Get.back(result: textController.text.trim());
            },
            child: Text(AppLocales.category.add.tr),
          ),
        ],
      ),
    );

    final clean = name?.trim() ?? '';
    if (clean.isEmpty) return;

    final result = await categoryService.create(clean);
    if (result.success) {
      await categoryService.refresh();
      AppSnackbar.success(AppLocales.category.created.tr);
    } else {
      AppSnackbar.error(result.error ?? result.message);
    }
  }

  Widget _buildWorkspaceBody(BuildContext context) {
    final categoryService = Get.find<CategoryService>();
    final home = Get.find<HomeController>();
    final colors = context.colors;

    return RefreshIndicator(
      onRefresh: home.refreshAll,
      color: colors.primary,
      child: Obx(() {
        final molecules = categoryService.categories;
        final recent = home.recentAtoms;
        final isInitialLoading =
            categoryService.isLoading.value &&
            !categoryService.hasLoaded.value &&
            molecules.isEmpty;

        return ListView(
          // Full-width viewport with inner horizontal padding so neumorphic
          // side shadows render cleanly without being clipped at card edges.
          clipBehavior: Clip.hardEdge,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            Design.spacing.screenPadding,
            Design.spacing.sm,
            Design.spacing.screenPadding,
            96,
          ),
          children: [
            _buildMeetingsSection(context),
            SizedBox(height: Design.spacing.lg),
            if (recent.isNotEmpty) ...[
              _buildRecentHeader(context),
              SizedBox(height: Design.spacing.sm),
              _buildRecentRail(context, recent),
              SizedBox(height: Design.spacing.lg),
            ],
            _buildMoleculesHeader(context),
            SizedBox(height: Design.spacing.md),
            if (isInitialLoading)
              Column(
                children: List.generate(
                  3,
                  (_) => Padding(
                    padding: EdgeInsets.only(bottom: Design.spacing.lg),
                    child: const AppSkeletonCard(height: 112),
                  ),
                ),
              )
            else if (molecules.isEmpty)
              _buildNoMoleculesState(context)
            else
              for (var i = 0; i < molecules.length; i++) ...[
                _MoleculeCard(molecule: molecules[i]),
                if (i < molecules.length - 1)
                  SizedBox(height: Design.spacing.sm),
              ],
          ],
        );
      }),
    );
  }

  /// The meetings block at the top of Home: Next-up hero + Upcoming | Past.
  Widget _buildMeetingsSection(BuildContext context) {
    final home = Get.find<HomeController>();

    return Obx(
      () => MeetingsBlock(
        mode: home.meetingsMode.value,
        onModeChanged: home.setMeetingsMode,
        calendarConnected: home.calendarConnected.value,
        upcoming: home.upcomingMeetings,
        past: home.pastMeetings,
        onSeeAll: AppRoutes.toAgenda,
        onConnect: () => promptGoogleCalendarConnect(context),
      ),
    );
  }

  Widget _buildRecentHeader(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        Expanded(
          child: Text(
            AppLocales.home.recentAtoms.tr,
            style: context.typo.labelLarge,
          ),
        ),
        GestureDetector(
          onTap: AppRoutes.toSearch,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: Design.spacing.xs,
              vertical: Design.spacing.xs,
            ),
            child: Text(
              AppLocales.home.filterAll.tr,
              style: context.typo.labelMedium.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentRail(BuildContext context, List<AtomModel> atoms) {
    return SizedBox(
      height: 118,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: EdgeInsets.symmetric(vertical: Design.spacing.xs),
        itemCount: atoms.length,
        separatorBuilder: (_, _) => SizedBox(width: Design.spacing.md),
        itemBuilder: (context, index) => _RecentAtomCard(atom: atoms[index]),
      ),
    );
  }

  Widget _buildNoMoleculesState(BuildContext context) {
    return _StatusCard(
      icon: Design.icons.molecule,
      title: AppLocales.home.noMolecules.tr,
      subtitle: AppLocales.home.noMoleculesSub.tr,
      primaryLabel: AppLocales.category.createNew.tr,
      onPrimaryTap: () => _showAddMoleculeDialog(context),
    );
  }

  /// Single-step quick capture sheet — every capture option (Record, Note,
  /// Upload, Share) is immediately visible without switching tabs.
  void _showCreateSheet(BuildContext context) {
    final colors = context.colors;

    Get.bottomSheet(
      AppNeumoSurface(
        margin: EdgeInsets.all(Design.spacing.sm),
        radius: Design.spacing.radiusXLarge,
        padding: EdgeInsets.all(Design.spacing.md),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  height: 4,
                  width: 44,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              SizedBox(height: Design.spacing.md),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: Design.spacing.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      AppLocales.home.newAtom.tr,
                      style: context.typo.headline4.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: Design.spacing.xs),
                    Text(
                      AppLocales.home.newAtomSheetSub.tr,
                      style: context.typo.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    SizedBox(height: Design.spacing.lg),
                    _NewAtomAction(
                      icon: Design.icons.mic,
                      title: AppLocales.create.recordNow.tr,
                      subtitle: AppLocales.create.recordNowSub.tr,
                      iconColor: colors.onPrimary,
                      featured: true,
                      onTap: () {
                        Get.back();
                        AppRoutes.toLiveActivity();
                      },
                    ),
                    SizedBox(height: Design.spacing.sm),
                    _NewAtomAction(
                      icon: Design.icons.clipboard,
                      title: AppLocales.create.noteTitle.tr,
                      subtitle: AppLocales.create.noteSub.tr,
                      iconColor: colors.primary,
                      onTap: () {
                        Get.back();
                        AppRoutes.toAtomCreate(mode: 'note');
                      },
                    ),
                    SizedBox(height: Design.spacing.sm),
                    _NewAtomAction(
                      icon: Design.icons.folder,
                      title: AppLocales.create.uploadFile.tr,
                      subtitle: AppLocales.create.uploadFileSub.tr,
                      iconColor: colors.primary,
                      onTap: () {
                        Get.back();
                        AppRoutes.toAtomCreate(mode: 'upload');
                      },
                    ),
                    SizedBox(height: Design.spacing.sm),
                    _NewAtomAction(
                      icon: Design.icons.shareIos,
                      title: AppLocales.create.shareTitle.tr,
                      subtitle: AppLocales.create.shareSub.tr,
                      iconColor: colors.primary,
                      onTap: () {
                        Get.back();
                        AppRoutes.toAtomCreate(mode: 'share');
                      },
                    ),
                    SizedBox(height: Design.spacing.sm),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }
}

/// One molecule in the home list — tap to expand its atoms inline; the
/// expanded panel keeps the full molecule screen one tap away.
class _MoleculeCard extends StatelessWidget {
  const _MoleculeCard({required this.molecule});

  final CategoryModel molecule;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final home = Get.find<HomeController>();

    return Obx(() {
      final expanded = home.expandedMolecules.contains(molecule.id);
      final loading = home.loadingMolecules.contains(molecule.id);
      final atoms = home.moleculeAtoms[molecule.id] ?? const <AtomModel>[];
      final hasAtoms = molecule.atomsCount > 0;

      void openNeuron() => AppRoutes.toMolecule(
        moleculeId: molecule.id,
        moleculeName: molecule.name,
      );

      return AppNeumoSurface(
        radius: Design.spacing.radiusXLarge,
        padding: EdgeInsets.symmetric(
          horizontal: Design.spacing.lg,
          vertical: Design.spacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                // Main card header: tap opens the Neuron, long-press opens quick actions.
                Expanded(
                  child: InkWell(
                    onTap: openNeuron,
                    onLongPress: () => _showMoleculeActions(context),
                    borderRadius: BorderRadius.circular(
                      Design.spacing.radiusLarge,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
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
                          SizedBox(width: Design.spacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  molecule.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.typo.labelLarge.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  (molecule.atomsCount == 1
                                          ? AppLocales.molecule.atomsCountOne
                                          : AppLocales.molecule.atomsCount)
                                      .trParams({
                                    'count': '${molecule.atomsCount}',
                                  }),
                                  style: context.typo.caption.copyWith(
                                    color: colors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(width: Design.spacing.sm),
                // Single unambiguous trailing control:
                // - When the neuron has atoms: a compact pill that toggles
                //   the inline atom preview (expand / collapse).
                // - When empty: a subtle chevron indicating tap-to-open.
                if (hasAtoms)
                  AppNeumoPressable(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      home.toggleMolecule(molecule.id);
                    },
                    soft: true,
                    radius: 999,
                    color: expanded
                        ? colors.primary.withValues(alpha: 0.14)
                        : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    semanticLabel: expanded
                        ? AppLocales.molecule.collapse.tr
                        : AppLocales.molecule.expand.tr,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${molecule.atomsCount}',
                          style: context.typo.caption.copyWith(
                            color: expanded
                                ? colors.primary
                                : colors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        AnimatedRotation(
                          turns: expanded ? 0.5 : 0,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          child: Icon(
                            Design.icons.chevronDown,
                            size: 16,
                            color: expanded
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Icon(
                    Design.icons.rightArrow,
                    size: Design.spacing.iconSmall,
                    color: colors.textMuted,
                  ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: expanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: Design.spacing.md),
                          child: Divider(
                            height: 1,
                            color: colors.divider.withValues(alpha: 0.6),
                          ),
                        ),
                        ..._expandedAtoms(
                          context,
                          home,
                          loading,
                          atoms,
                        ),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      );
    });
  }

  /// The inline atom panel under an expanded molecule.
  List<Widget> _expandedAtoms(
    BuildContext context,
    HomeController home,
    bool loading,
    List<AtomModel> atoms,
  ) {
    final colors = context.colors;

    if (loading && atoms.isEmpty) {
      return [
        Padding(
          padding: EdgeInsets.symmetric(vertical: Design.spacing.lg),
          child: Center(
            child: AppLoading(
              size: LoadingSize.small,
              color: colors.primary,
              strokeWidth: 2,
            ),
          ),
        ),
      ];
    }

    if (atoms.isEmpty) {
      return [
        SizedBox(height: Design.spacing.sm),
        Text(
          AppLocales.molecule.inlineEmpty.tr,
          style: context.typo.caption.copyWith(color: colors.textMuted),
        ),
        _detailsRow(context),
      ];
    }

    final shown = atoms.take(5).toList();
    return [
      SizedBox(height: Design.spacing.sm),
      for (final atom in shown) _InlineAtomRow(atom: atom),
      _detailsRow(
        context,
        label: molecule.atomsCount > shown.length
            ? AppLocales.molecule.seeAll.trParams({
                'count': '${molecule.atomsCount}',
              })
            : null,
      ),
    ];
  }

  /// The panel's footer link: "See all N atoms" when more exist, otherwise
  /// "Open molecule" — the molecule screen stays reachable even when every
  /// atom already fits inline (or none exist yet).
  Widget _detailsRow(BuildContext context, {String? label}) {
    final colors = context.colors;

    return InkWell(
      onTap: () => AppRoutes.toMolecule(
        moleculeId: molecule.id,
        moleculeName: molecule.name,
      ),
      borderRadius: BorderRadius.circular(Design.spacing.radiusMedium),
      child: Padding(
        padding: EdgeInsets.only(top: Design.spacing.sm, bottom: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label ?? AppLocales.molecule.open.tr,
              style: context.typo.labelMedium.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Design.icons.rightArrow,
              size: 15,
              color: colors.primary,
            ),
          ],
        ),
      ),
    );
  }

  /// Long-press menu on a molecule card: open it, ask AI about it, or delete
  /// it without leaving Home.
  void _showMoleculeActions(BuildContext context) {
    final colors = context.colors;

    Get.bottomSheet<void>(
      AppNeumoSurface(
        margin: EdgeInsets.all(Design.spacing.sm),
        radius: Design.spacing.radiusXLarge,
        padding: EdgeInsets.all(Design.spacing.lg),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                molecule.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.typo.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: Design.spacing.md),
              _NewAtomAction(
                icon: Design.icons.molecule,
                title: AppLocales.molecule.open.tr,
                iconColor: colors.primary,
                onTap: () {
                  Get.back();
                  AppRoutes.toMolecule(
                    moleculeId: molecule.id,
                    moleculeName: molecule.name,
                  );
                },
              ),
              SizedBox(height: Design.spacing.sm),
              _NewAtomAction(
                icon: Design.icons.sparkles,
                title: AppLocales.molecule.ask.tr,
                iconColor: colors.primary,
                onTap: () {
                  Get.back();
                  AppRoutes.toAi(
                    mode: 'ask',
                    moleculeId: molecule.id,
                    moleculeName: molecule.name,
                  );
                },
              ),
              SizedBox(height: Design.spacing.sm),
              _NewAtomAction(
                icon: Design.icons.delete,
                title: AppLocales.category.deleteTitle.tr,
                iconColor: colors.error,
                onTap: () async {
                  Get.back();
                  final ok = await AppDialog.confirm(
                    context: context,
                    title: AppLocales.category.deleteTitle.tr,
                    message: AppLocales.category.deleteMessage.tr,
                    confirmLabel: AppLocales.common.delete.tr,
                    confirmColor: colors.error,
                    destructive: true,
                  );
                  if (!ok) return;
                  final categoryService = Get.find<CategoryService>();
                  final res = await categoryService.delete(molecule.id);
                  if (res.success) {
                    await categoryService.refresh();
                    AppSnackbar.success(AppLocales.category.deleted.tr);
                  } else {
                    AppSnackbar.error(res.error ?? res.message);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A compact atom row inside an expanded molecule on home: source icon,
/// title, then date · time · duration · status under it.
class _InlineAtomRow extends StatelessWidget {
  const _InlineAtomRow({required this.atom});

  final AtomModel atom;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final date = atomShortDate(atom.createdAt);
    final time = atomShortTime(atom.createdAt);
    final duration = atomCompactDuration(atom.durationSecs);
    final status = atomStatusLabel(atom.status);
    final statusColor = switch (atom.status.toLowerCase()) {
      'completed' => colors.success,
      'processing' => colors.warning,
      'failed' => colors.error,
      _ => colors.textMuted,
    };
    final metaStyle = context.typo.caption.copyWith(color: colors.textMuted);

    return InkWell(
      onTap: () => AppRoutes.toAtomDetail(atomId: atom.id),
      borderRadius: BorderRadius.circular(Design.spacing.radiusMedium),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: Design.spacing.sm),
        child: Row(
          children: [
            Icon(
              atomSourceIcon(atom.source),
              size: Design.spacing.iconSmall,
              color: colors.textSecondary,
            ),
            SizedBox(width: Design.spacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    atom.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.typo.bodySmall,
                  ),
                  SizedBox(height: 2),
                  // A Wrap keeps every segment visible on narrow screens
                  // instead of overflowing the row.
                  Wrap(
                    spacing: Design.spacing.sm,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (date.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Design.icons.calendar,
                              size: 12,
                              color: colors.textMuted,
                            ),
                            const SizedBox(width: 3),
                            Text(date, style: metaStyle),
                          ],
                        ),
                      if (time.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Design.icons.clock,
                              size: 12,
                              color: colors.textMuted,
                            ),
                            const SizedBox(width: 3),
                            Text(time, style: metaStyle),
                          ],
                        ),
                      if (duration.isNotEmpty)
                        Text(duration, style: metaStyle),
                      Text(
                        status,
                        style: metaStyle.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              Design.icons.rightArrow,
              size: Design.spacing.iconSmall,
              color: colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.primaryLabel,
    required this.onPrimaryTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String primaryLabel;
  final VoidCallback onPrimaryTap;

  @override
  Widget build(BuildContext context) {
    return AppToneCard(
      title: title,
      subtitle: subtitle,
      leadingIcon: icon,
      tone: EAppToneCardTone.primary,
      padding: EdgeInsets.all(Design.spacing.xl),
      footer: SizedBox(
        width: double.infinity,
        height: Design.spacing.buttonHeight,
        child: ElevatedButton(
          onPressed: onPrimaryTap,
          child: Text(primaryLabel),
        ),
      ),
    );
  }
}

class _RecentAtomCard extends StatelessWidget {
  const _RecentAtomCard({required this.atom});

  final AtomModel atom;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final date = atomShortDate(atom.createdAt);
    final duration = atomCompactDuration(atom.durationSecs);
    final statusColor = switch (atom.status.toLowerCase()) {
      'completed' => colors.success,
      'processing' => colors.warning,
      'failed' => colors.error,
      _ => colors.textMuted,
    };

    return AppNeumoPressable(
      onTap: () => AppRoutes.toAtomDetail(atomId: atom.id),
      width: 210,
      radius: Design.spacing.radiusLarge,
      padding: EdgeInsets.all(Design.spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                atomSourceIcon(atom.source),
                size: Design.spacing.iconSmall,
                color: colors.primary,
              ),
              SizedBox(width: Design.spacing.xs),
              Expanded(
                child: Text(
                  atom.source.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.typo.caption.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          SizedBox(height: Design.spacing.sm),
          Text(
            atom.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.typo.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
          const Spacer(),
          Text(
            [if (date.isNotEmpty) date, if (duration.isNotEmpty) duration]
                .join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.typo.caption.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _NewAtomAction extends StatelessWidget {
  const _NewAtomAction({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.iconColor,
    this.featured = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Color? iconColor;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoPressable(
      onTap: onTap,
      radius: Design.spacing.radiusXLarge,
      color: featured ? colors.primary.withValues(alpha: 0.12) : null,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.md,
        vertical: Design.spacing.md,
      ),
      child: Row(
        children: [
          AppNeumoSurface(
            circle: true,
            soft: true,
            width: 40,
            height: 40,
            padding: EdgeInsets.zero,
            color: featured ? colors.primary : colors.primary.withValues(alpha: 0.12),
            child: Icon(
              icon,
              size: Design.spacing.iconSmall,
              color: iconColor ?? colors.primary,
            ),
          ),
          SizedBox(width: Design.spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.typo.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle != null) ...[
                  SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: context.typo.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Icon(
            Design.icons.rightArrow,
            size: Design.spacing.iconSmall,
            color: featured ? colors.primary : colors.textMuted,
          ),
        ],
      ),
    );
  }
}
