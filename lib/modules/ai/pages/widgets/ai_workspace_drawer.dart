import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../../ai.dart';
import '../../../home/data/models/models.dart';

/// Scalable slide-over Spaces & Chatrooms drawer for Ask AtomicOS.
///
/// Designed for workspaces with 50+ Spaces and 500+ chatrooms:
/// - Pinned General card (workspace-wide search) with bounded General chat list
/// - Search across all Spaces and server-side chatroom search
/// - Tap a Space to drill into its paginated chats + create/move/rename/delete
class AiWorkspaceDrawer extends StatelessWidget {
  const AiWorkspaceDrawer({super.key, required this.controller});

  final AiController controller;

  static Future<void> show(BuildContext context, AiController controller) {
    unawaited(controller.openWorkspaceDrawer());
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: AppLocales.common.close.tr,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, _) => Align(
        alignment: Alignment.centerRight,
        child: AiWorkspaceDrawer(controller: controller),
      ),
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1.0, 0.0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final media = MediaQuery.of(context);
    final width = math.min(350.0, media.size.width * 0.88);

    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: Container(
          width: width,
          height: double.infinity,
          decoration: BoxDecoration(
            color: colors.background,
            border: Border(
              left: BorderSide(
                color: colors.isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.08),
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: colors.isDark ? 0.5 : 0.16),
                blurRadius: 28,
                offset: const Offset(-6, 0),
              ),
            ],
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: Design.spacing.md),
                  child: AppInputField(
                    controller: controller.drawerSearchController,
                    hint: AppLocales.ai.searchChatsSpaces.tr,
                    prefixIcon: Icon(
                      Design.icons.search,
                      size: Design.spacing.iconSmall,
                      color: colors.textMuted,
                    ),
                    onChanged: controller.updateDrawerSearch,
                  ),
                ),
                SizedBox(height: Design.spacing.xs),
                Expanded(
                  child: Obx(() {
                    final query = controller.drawerSearchQuery.value;
                    if (query.isNotEmpty) {
                      return _buildSearchBody(context, query);
                    }
                    final drilledSpace = controller.activeDrawerSpace.value;
                    if (drilledSpace != null) {
                      return _buildSpaceDetailBody(context, drilledSpace);
                    }
                    return _buildOverviewBody(context);
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Design.spacing.md,
        Design.spacing.sm,
        Design.spacing.md,
        Design.spacing.sm,
      ),
      child: Obx(() {
        final drilled = controller.activeDrawerSpace.value;
        return Row(
          children: [
            if (drilled != null) ...[
              AppNeumoPressable(
                onTap: controller.closeDrawerSpace,
                circle: true,
                soft: true,
                width: 40,
                height: 40,
                padding: EdgeInsets.zero,
                child: Icon(
                  Design.icons.backArrow,
                  size: Design.spacing.iconSmall,
                  color: colors.textPrimary,
                ),
              ),
              SizedBox(width: Design.spacing.sm),
            ],
            Expanded(
              child: Text(
                drilled?.name ?? AppLocales.ai.spacesAndChats.tr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.typo.headline4.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (drilled != null) ...[
              AppNeumoPressable(
                onTap: () {
                  Navigator.of(context).pop();
                  unawaited(controller.startNewSpaceChat(drilled));
                },
                circle: true,
                soft: true,
                width: 40,
                height: 40,
                padding: EdgeInsets.zero,
                child: Icon(
                  Design.icons.add,
                  size: Design.spacing.iconSmall,
                  color: colors.primary,
                ),
              ),
              SizedBox(width: Design.spacing.xs),
            ],
            AppNeumoPressable(
              onTap: () => Navigator.of(context).pop(),
              circle: true,
              soft: true,
              width: 40,
              height: 40,
              padding: EdgeInsets.zero,
              child: Icon(
                Design.icons.close,
                size: Design.spacing.iconSmall,
                color: colors.textSecondary,
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildOverviewBody(BuildContext context) {
    final colors = context.colors;
    final categoryService = Get.isRegistered<CategoryService>()
        ? Get.find<CategoryService>()
        : null;
    final spaces = categoryService?.nonGeneralCategories ?? const <CategoryModel>[];
    final generalRooms = controller.generalRooms;
    final hasMoreGeneral = controller.hasMoreGeneralRooms.value;
    final isLoadingGeneral = controller.isLoadingGeneralRooms.value;

    return ShadowSafeScrollClip(
      child: ListView(
        clipBehavior: Clip.none,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          Design.spacing.md,
          Design.spacing.md,
          Design.spacing.md,
          Design.spacing.xl,
        ),
        children: [
          AppNeumoSurface(
            radius: Design.spacing.radiusLarge,
            padding: EdgeInsets.all(Design.spacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Design.icons.sparkles,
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
                            AppLocales.ai.generalSpaceName.tr,
                            style: context.typo.labelLarge.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            AppLocales.ai.generalAllSpaces.tr,
                            style: context.typo.caption.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppNeumoPressable(
                      onTap: () {
                        Navigator.of(context).pop();
                        unawaited(controller.startNewGeneralChat());
                      },
                      soft: true,
                      radius: 999,
                      height: 36,
                      padding: EdgeInsets.symmetric(
                        horizontal: Design.spacing.sm,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Design.icons.add,
                            size: 16,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            AppLocales.ai.newChat.tr,
                            style: context.typo.caption.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (isLoadingGeneral && generalRooms.isEmpty) ...[
                  SizedBox(height: Design.spacing.md),
                  const Center(child: AppLoading()),
                ] else if (generalRooms.isNotEmpty) ...[
                  SizedBox(height: Design.spacing.sm),
                  for (final room in generalRooms) ...[
                    _buildRoomTile(context, room, showSpaceSubtitle: false),
                    SizedBox(height: Design.spacing.xs),
                  ],
                  if (hasMoreGeneral)
                    _buildLoadMoreButton(
                      context,
                      loading: isLoadingGeneral,
                      onTap: () => controller.loadGeneralRooms(),
                    ),
                ],
              ],
            ),
          ),
          SizedBox(height: Design.spacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppLocales.ai.spacesCount.trParams({
                    'count': '${spaces.length}',
                  }),
                  style: context.typo.labelMedium.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AppNeumoPressable(
                onTap: () => _promptNewSpace(context),
                soft: true,
                radius: 999,
                height: 36,
                padding: EdgeInsets.symmetric(horizontal: Design.spacing.sm),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Design.icons.add, size: 16, color: colors.primary),
                    const SizedBox(width: 4),
                    Text(
                      AppLocales.ai.newSpace.tr,
                      style: context.typo.caption.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: Design.spacing.sm),
          for (final space in spaces) ...[
            _buildSpaceTile(context, space),
            SizedBox(height: Design.spacing.xs),
          ],
        ],
      ),
    );
  }

  Widget _buildSpaceDetailBody(BuildContext context, CategoryModel space) {
    final rooms = controller.spaceRooms;
    final hasMore = controller.hasMoreSpaceRooms.value;
    final loading = controller.isLoadingSpaceRooms.value;

    if (loading && rooms.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(Design.spacing.md),
        child: const AppSkeletonList(itemCount: 4, itemHeight: 60),
      );
    }

    if (rooms.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(Design.spacing.lg),
          child: AppEmptyState(
            icon: Design.icons.space,
            title: space.name,
            subtitle: AppLocales.ai.noChatsInSpace.tr,
            primaryLabel: AppLocales.ai.newChatInSpace.trParams({
              'name': space.name,
            }),
            primaryIcon: Design.icons.add,
            onPrimaryTap: () {
              Navigator.of(context).pop();
              unawaited(controller.startNewSpaceChat(space));
            },
          ),
        ),
      );
    }

    return ShadowSafeScrollClip(
      child: ListView(
        clipBehavior: Clip.none,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          Design.spacing.md,
          Design.spacing.md,
          Design.spacing.md,
          Design.spacing.xl,
        ),
        children: [
          for (final room in rooms) ...[
            _buildRoomTile(context, room, showSpaceSubtitle: false),
            SizedBox(height: Design.spacing.xs),
          ],
          if (hasMore)
            _buildLoadMoreButton(
              context,
              loading: loading,
              onTap: () => controller.loadSpaceRooms(space.id),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchBody(BuildContext context, String query) {
    final colors = context.colors;
    final lower = query.toLowerCase();
    final spaces = Get.isRegistered<CategoryService>()
        ? Get.find<CategoryService>()
              .nonGeneralCategories
              .where((s) => s.name.toLowerCase().contains(lower))
              .toList(growable: false)
        : const <CategoryModel>[];
    final results = controller.drawerSearchResults;
    final isSearching = controller.isSearchingDrawer.value;

    return ShadowSafeScrollClip(
      child: ListView(
        clipBehavior: Clip.none,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          Design.spacing.md,
          Design.spacing.md,
          Design.spacing.md,
          Design.spacing.xl,
        ),
        children: [
          if (spaces.isNotEmpty) ...[
            Text(
              AppLocales.ai.spacesCount.trParams({'count': '${spaces.length}'}),
              style: context.typo.caption.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: Design.spacing.xs),
            for (final space in spaces) ...[
              _buildSpaceTile(context, space),
              SizedBox(height: Design.spacing.xs),
            ],
            SizedBox(height: Design.spacing.md),
          ],
          if (isSearching && results.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: AppLoading()),
            )
          else if (results.isNotEmpty) ...[
            Text(
              AppLocales.ai.chatsCount.trParams({'count': '${results.length}'}),
              style: context.typo.caption.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: Design.spacing.xs),
            for (final room in results) ...[
              _buildRoomTile(context, room, showSpaceSubtitle: true),
              SizedBox(height: Design.spacing.xs),
            ],
          ] else if (spaces.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: Design.spacing.xl),
              child: Center(
                child: Text(
                  AppLocales.common.noRecordsFound.tr,
                  style: context.typo.bodySmall.copyWith(
                    color: colors.textMuted,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSpaceTile(BuildContext context, CategoryModel space) {
    final colors = context.colors;
    final notesLabel = space.atomsCount == 1
        ? AppLocales.molecule.atomsCountOne.tr
        : AppLocales.molecule.atomsCount.trParams({
            'count': '${space.atomsCount}',
          });
    final chatsLabel = AppLocales.ai.chatsCount.trParams({
      'count': '${space.roomsCount}',
    });

    return AppNeumoPressable(
      onTap: () => controller.openDrawerSpace(space),
      soft: true,
      radius: Design.spacing.radiusLarge,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.md,
        vertical: Design.spacing.sm,
      ),
      child: Row(
        children: [
          Icon(
            Design.icons.space,
            size: Design.spacing.iconSmall,
            color: colors.primary,
          ),
          SizedBox(width: Design.spacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  space.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.typo.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '$notesLabel · $chatsLabel',
                  style: context.typo.caption.copyWith(
                    color: colors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Design.icons.rightArrow,
            size: 16,
            color: colors.textMuted,
          ),
        ],
      ),
    );
  }

  Widget _buildRoomTile(
    BuildContext context,
    AiRoomModel room, {
    required bool showSpaceSubtitle,
  }) {
    final colors = context.colors;
    final isSelected = controller.currentRoomId.value == room.id;
    final msgLabel = AppLocales.ai.messagesCount.trParams({
      'count': '${room.messageCount}',
    });
    final spaceName = room.isGeneral
        ? AppLocales.ai.generalSpaceName.tr
        : (room.categoryName?.trim() ?? '');
    final subtitle = showSpaceSubtitle && spaceName.isNotEmpty
        ? '$spaceName · $msgLabel'
        : msgLabel;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.of(context).pop();
        controller.selectRoom(room);
      },
      child: Container(
        padding: EdgeInsets.fromLTRB(
          Design.spacing.sm,
          Design.spacing.sm,
          Design.spacing.xs,
          Design.spacing.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? colors.primary.withValues(alpha: 0.12)
              : colors.surface.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(Design.spacing.radiusMedium),
          border: Border.all(
            color: isSelected
                ? colors.primary.withValues(alpha: 0.4)
                : colors.border.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            Icon(
              room.isGeneral ? Design.icons.chat : Design.icons.space,
              size: Design.spacing.iconSmall,
              color: isSelected ? colors.primary : colors.textSecondary,
            ),
            SizedBox(width: Design.spacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.typo.bodyMedium.copyWith(
                      color: isSelected ? colors.primary : colors.textPrimary,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.typo.caption.copyWith(
                      color: colors.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            AppNeumoMenuButton<String>(
              minWidth: 180,
              maxWidth: 220,
              items: [
                AppNeumoMenuItem(
                  value: 'rename',
                  label: AppLocales.common.rename.tr,
                  leading: Icon(
                    Design.icons.edit,
                    size: 16,
                    color: colors.textSecondary,
                  ),
                ),
                AppNeumoMenuItem(
                  value: 'move',
                  label: AppLocales.ai.moveToSpace.tr,
                  leading: Icon(
                    Design.icons.space,
                    size: 16,
                    color: colors.textSecondary,
                  ),
                ),
                AppNeumoMenuItem(
                  value: 'delete',
                  label: AppLocales.common.delete.tr,
                  leading: Icon(
                    Design.icons.delete,
                    size: 16,
                    color: colors.error,
                  ),
                ),
              ],
              onSelected: (action) => _handleRoomAction(context, room, action),
              child: AppNeumoSurface(
                circle: true,
                soft: true,
                width: 36,
                height: 36,
                padding: EdgeInsets.zero,
                child: Icon(
                  Design.icons.more,
                  size: 16,
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadMoreButton(
    BuildContext context, {
    required bool loading,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: EdgeInsets.only(top: Design.spacing.xs),
      child: AppButton(
        type: EButtonType.text,
        text: loading
            ? AppLocales.common.loading.tr
            : AppLocales.ai.loadMoreChats.tr,
        onPressed: loading ? null : onTap,
      ),
    );
  }

  Future<void> _handleRoomAction(
    BuildContext context,
    AiRoomModel room,
    String action,
  ) async {
    switch (action) {
      case 'rename':
        final next = await AppDialog.prompt(
          context: context,
          title: AppLocales.common.rename.tr,
          hint: AppLocales.ai.renameChatHint.tr,
          confirmLabel: AppLocales.common.save.tr,
          initialValue: room.title,
        );
        if (next != null && next.trim().isNotEmpty) {
          await controller.renameRoom(room.id, next);
        }
        return;
      case 'move':
        await _showMoveToSpaceSheet(context, room);
        return;
      case 'delete':
        final ok = await AppDialog.confirm(
          context: context,
          title: AppLocales.setting.deleteRoomTitle.tr,
          message: AppLocales.setting.deleteRoomConfirmMsg.tr,
          confirmLabel: AppLocales.setting.confirmDelete.tr,
          destructive: true,
        );
        if (ok) {
          await controller.deleteRoom(room.id);
        }
        return;
    }
  }

  Future<void> _showMoveToSpaceSheet(
    BuildContext context,
    AiRoomModel room,
  ) async {
    final spaces = Get.isRegistered<CategoryService>()
        ? Get.find<CategoryService>().nonGeneralCategories
        : const <CategoryModel>[];

    await Get.bottomSheet<void>(
      AppBottomSheet(
        maxHeightFraction: 0.7,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppLocales.ai.moveToSpace.tr,
              style: context.typo.headline3,
            ),
            SizedBox(height: Design.spacing.md),
            Flexible(
              child: ShadowSafeScrollClip(
                child: ListView(
                  clipBehavior: Clip.none,
                  shrinkWrap: true,
                  children: [
                    AppListTile(
                      leading: Icon(
                        Design.icons.sparkles,
                        color: context.colors.primary,
                      ),
                      title: Text(AppLocales.ai.generalSpaceName.tr),
                      subtitle: Text(AppLocales.ai.generalAllSpaces.tr),
                      onTap: () {
                        Get.back();
                        unawaited(controller.moveRoomToSpace(room, null));
                      },
                    ),
                    for (final space in spaces)
                      AppListTile(
                        leading: Icon(
                          Design.icons.space,
                          color: context.colors.textSecondary,
                        ),
                        title: Text(space.name),
                        onTap: () {
                          Get.back();
                          unawaited(controller.moveRoomToSpace(room, space));
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
    );
  }

  Future<void> _promptNewSpace(BuildContext context) async {
    final name = await AppDialog.prompt(
      context: context,
      title: AppLocales.ai.newSpace.tr,
      hint: AppLocales.ai.spaceNameHint.tr,
      confirmLabel: AppLocales.common.save.tr,
    );
    if (name == null || name.trim().isEmpty) return;
    final created = await controller.quickCreateSpace(name);
    if (created != null) {
      await controller.openDrawerSpace(created);
    }
  }
}
