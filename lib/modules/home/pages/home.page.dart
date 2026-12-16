import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/config/config.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/modules/ai/helpers/ask_with_neuron.helper.dart';
import 'package:atomicos_mobile/routes/app.routes.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../../auth/auth.dart';
import '../controllers/home.controller.dart';
import '../data/models/models.dart';
import '../widgets/home_speed_dial.dart';
import '../widgets/meetings_block.dart';
import '../widgets/voice_command_sheet.dart';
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
            onVoiceCommand: () {
              if (!requireOnline()) return;
              showVoiceCommandSheet(context);
            },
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
          height: 36,
          radius: 999,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: Design.spacing.md),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Design.icons.home,
                size: Design.spacing.iconSmall,
                color: colors.textSecondary,
              ),
              SizedBox(width: Design.spacing.xs + 2),
              Text(
                AppConfig.appName,
                style: context.typo.labelLarge.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        Obx(() {
          final creditsLabel =
              controller.currentUser.value?.formattedCredits ?? '0';
          return AppTooltip(
            content: AppLocales.payment.creditsLeft.trParams({
              'count': creditsLabel,
            }),
            child: AppNeumoPressable(
              onTap: AppRoutes.toPayment,
              soft: true,
              height: 36,
              radius: 999,
              alignment: Alignment.center,
              margin: EdgeInsets.only(right: Design.spacing.xs),
              padding: EdgeInsets.symmetric(horizontal: Design.spacing.md),
              color: colors.neumoTinted,
              semanticLabel: AppLocales.payment.creditsLeft.trParams({
                'count': creditsLabel,
              }),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Design.icons.bolt, size: 15, color: colors.primary),
                  SizedBox(width: Design.spacing.xs),
                  Text(
                    creditsLabel,
                    style: context.typo.labelLarge.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const NotificationBell(),
        SizedBox(width: Design.spacing.xs),
        Obx(() {
          final user = controller.currentUser.value;
          final displayName =
              (user?.name?.trim().isNotEmpty ?? false)
                  ? user!.name
                  : (user?.username?.trim().isNotEmpty ?? false)
                  ? user!.username
                  : user?.email;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: AppRoutes.toSettings,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: AppAvatar(
                  url: user?.photo,
                  name: displayName,
                  radius: 18,
                ),
              ),
            ),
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
            style: context.typo.headline3.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          SizedBox(height: Design.spacing.xs),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 36),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: Design.spacing.sm,
                runSpacing: Design.spacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  GestureDetector(
                    onTap: AppRoutes.toRecap,
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppLocales.home.weekInAtoms.tr,
                          style: context.typo.bodyMedium.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        SizedBox(width: Design.spacing.sm),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: Design.spacing.sm,
                            vertical: Design.spacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: colors.neumoTinted,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                AppLocales.home.viewRecap.tr,
                                style: context.typo.caption.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(width: Design.spacing.xs),
                              Icon(
                                Design.icons.rightArrow,
                                size: 14,
                                color: colors.primary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => AppRoutes.toAgenda(initialTab: 'reminders'),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: Design.spacing.sm,
                        vertical: Design.spacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: colors.neumo,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: colors.border.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Design.icons.bellActive,
                            size: 13,
                            color: colors.primary,
                          ),
                          SizedBox(width: Design.spacing.xs),
                          Text(
                            AppLocales.home.remindersTab.tr,
                            style: context.typo.caption.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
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
                SizedBox(height: Design.spacing.xs),
                Text(
                  categoryService.categories.length == 1
                      ? AppLocales.home.moleculesCountOne.trParams({
                          'count': '${categoryService.categories.length}',
                        })
                      : AppLocales.home.moleculesCount.trParams({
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
    if (!requireOnline()) return;
    final categoryService = Get.find<CategoryService>();
    final name = await AppDialog.prompt(
      context: context,
      title: AppLocales.category.quickAdd.tr,
      hint: AppLocales.category.nameHint.tr,
      confirmLabel: AppLocales.category.add.tr,
    );

    final clean = name?.trim() ?? '';
    if (clean.isEmpty) return;

    final result = await categoryService.create(clean);
    if (result.success) {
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
        final showStarterWelcome =
            !isInitialLoading &&
            recent.isEmpty &&
            home.previousMeetings.isEmpty;
        final user = controller.currentUser.value;
        final userCredits = user?.credits ?? 0;
        final formattedCredits = user?.formattedCredits ?? '0';

        return ShadowSafeScrollClip(
          child: ListView(
            clipBehavior: Clip.none,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              0,
              Design.spacing.lg + Design.spacing.xs,
              0,
              96 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              if (showStarterWelcome) ...[
                _paddedSection(
                  AppEmptyState(
                    icon: Design.icons.sparkles,
                    badgeIcon: userCredits > 0 ? Design.icons.bolt : null,
                    badgeText: userCredits > 0
                        ? AppLocales.home.welcomeCreditsBadge.trParams({
                            'count': formattedCredits,
                          })
                        : null,
                    title: AppLocales.home.welcomeCardTitle.tr,
                    subtitle: userCredits > 0
                        ? AppLocales.home.welcomeCardCreditsBody.trParams({
                            'count': formattedCredits,
                          })
                        : AppLocales.home.welcomeCardBody.tr,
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
                SizedBox(height: Design.spacing.lg),
              ],
              _paddedSection(_buildMeetingsSection(context)),
              SizedBox(height: Design.spacing.lg),
              if (recent.isNotEmpty) ...[
                _paddedSection(_buildRecentHeader(context)),
                _buildRecentRail(context, recent),
                SizedBox(height: Design.spacing.sm),
              ],
              _paddedSection(_buildMoleculesHeader(context)),
              SizedBox(height: Design.spacing.md),
              if (isInitialLoading)
                _paddedSection(
                  Column(
                    children: List.generate(
                      3,
                      (_) => Padding(
                        padding: EdgeInsets.only(bottom: Design.spacing.lg),
                        child: const AppSkeletonCard(height: 112),
                      ),
                    ),
                  ),
                )
              else if (molecules.isEmpty)
                _paddedSection(_buildNoMoleculesState(context))
              else
                for (var i = 0; i < molecules.length; i++) ...[
                  _paddedSection(_MoleculeCard(molecule: molecules[i])),
                  if (i < molecules.length - 1)
                    SizedBox(height: Design.spacing.sm),
                ],
            ],
          ),
        );
      }),
    );
  }

  Widget _paddedSection(Widget child) => Padding(
    padding: EdgeInsets.symmetric(horizontal: Design.spacing.screenPadding),
    child: child,
  );

  /// The meetings block at the top of Home: Next-up upcoming hero or latest
  /// recorded meetings.
  Widget _buildMeetingsSection(BuildContext context) {
    final home = Get.find<HomeController>();

    return Obx(
      () => MeetingsBlock(
        calendarConnected: home.calendarConnected.value,
        upcoming: home.upcomingMeetings,
        previous: home.previousMeetings,
        hasMeetingHistory:
            home.previousMeetings.isNotEmpty || home.recentAtoms.isNotEmpty,
        onSeeAll: AppRoutes.toAgenda,
        onConnect: home.connectDeviceCalendar,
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
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                AppLocales.home.filterAll.tr,
                style: context.typo.labelMedium.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentRail(BuildContext context, List<AtomModel> atoms) {
    return SizedBox(
      height: 154,
      child: ShadowSafeScrollClip(
        scrollDirection: Axis.horizontal,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.screenPadding,
            vertical: Design.spacing.lg + Design.spacing.xs,
          ),
          itemCount: atoms.length,
          separatorBuilder: (_, _) => SizedBox(width: Design.spacing.md),
          itemBuilder: (context, index) => _RecentAtomCard(atom: atoms[index]),
        ),
      ),
    );
  }

  Widget _buildNoMoleculesState(BuildContext context) {
    return _StatusCard(
      icon: Design.icons.space,
      title: AppLocales.home.noMolecules.tr,
      subtitle: AppLocales.home.noMoleculesSub.tr,
      primaryLabel: AppLocales.category.createNew.tr,
      onPrimaryTap: () => _showAddMoleculeDialog(context),
    );
  }

  /// Single-step quick capture sheet - every capture option (Record, Note,
  /// Upload, Share) is immediately visible without switching tabs.
  void _showCreateSheet(BuildContext context) {
    if (!requireOnline()) return;
    final colors = context.colors;

    Get.bottomSheet(
      AppBottomSheet(
        padding: EdgeInsets.fromLTRB(
          Design.spacing.lg,
          Design.spacing.sm,
          Design.spacing.lg,
          Design.spacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
          ],
        ),
      ),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
    );
  }
}

/// One molecule in the home list - tap to expand its atoms inline; the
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
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: colors.primary.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: colors.primary.withValues(alpha: 0.18),
                              ),
                            ),
                            child: Icon(
                              Design.icons.space,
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
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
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
                    color: expanded ? colors.neumoTinted : null,
                    padding: EdgeInsets.symmetric(
                      horizontal: Design.spacing.md,
                      vertical: Design.spacing.sm,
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
                        SizedBox(width: Design.spacing.xs),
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
  /// "Open molecule" - the molecule screen stays reachable even when every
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
        padding: EdgeInsets.symmetric(vertical: Design.spacing.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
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
              SizedBox(width: Design.spacing.xs),
              Icon(
                Design.icons.rightArrow,
                size: 15,
                color: colors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Long-press menu on a molecule card: open it, ask AI about it, or delete
  /// it without leaving Home.
  void _showMoleculeActions(BuildContext context) {
    final colors = context.colors;

    Get.bottomSheet<void>(
      AppBottomSheet(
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
              icon: Design.icons.space,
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
                if (!requireOnline()) return;
                if (molecule.atomsCount <= 0) {
                  showAskUnlockSheet(neuronName: molecule.name);
                  return;
                }
                AppRoutes.toAi(
                  mode: 'ask',
                  moleculeId: molecule.id,
                  moleculeName: molecule.name,
                );
              },
            ),
            SizedBox(height: Design.spacing.sm),
            _NewAtomAction(
              icon: Design.icons.edit,
              title: AppLocales.category.rename.tr,
              iconColor: colors.textPrimary,
              onTap: () async {
                Get.back();
                if (!requireOnline()) return;
                final updated = await AppDialog.prompt(
                  context: context,
                  title: AppLocales.category.rename.tr,
                  hint: AppLocales.category.renameHint.tr,
                  confirmLabel: AppLocales.common.save.tr,
                  initialValue: molecule.name,
                );
                final clean = updated?.trim() ?? '';
                if (clean.isEmpty || clean == molecule.name) return;
                final categoryService = Get.find<CategoryService>();
                final res = await categoryService.rename(molecule.id, clean);
                if (res.success) {
                  AppSnackbar.success(AppLocales.category.updated.tr);
                } else {
                  AppSnackbar.error(res.error ?? res.message);
                }
              },
            ),
            SizedBox(height: Design.spacing.sm),
            _NewAtomAction(
              icon: Design.icons.delete,
              title: AppLocales.category.deleteTitle.tr,
              iconColor: colors.error,
              onTap: () async {
                Get.back();
                if (!requireOnline()) return;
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
                  AppSnackbar.success(AppLocales.category.deleted.tr);
                } else {
                  AppSnackbar.error(res.error ?? res.message);
                }
              },
            ),
          ],
        ),
      ),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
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
    final metaStyle = context.typo.caption.copyWith(
      color: colors.textMuted,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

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
      padding: EdgeInsets.all(Design.spacing.lg),
      footer: AppButton(
        type: EButtonType.secondary,
        text: primaryLabel,
        isExpanded: true,
        onPressed: onPrimaryTap,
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
                  atomSourceLabel(atom.source),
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
            style: context.typo.caption.copyWith(
              color: colors.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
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
      color: featured ? colors.neumoTinted : null,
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
            color: featured ? colors.primary : colors.neumoTinted,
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
                  SizedBox(height: Design.spacing.xs),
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
