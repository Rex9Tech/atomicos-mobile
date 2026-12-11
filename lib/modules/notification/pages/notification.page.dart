// lib/modules/notification/pages/notification.page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import '../controllers/notification.controller.dart';
import '../models/notification.model.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  late final NotificationController _controller;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = Get.isRegistered<NotificationController>()
        ? Get.find<NotificationController>()
        : Get.put(NotificationController());

    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.fetchNotifications(refresh: true);
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _controller.loadMore();
    }
  }

  String _formatTimeAgo(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inSeconds < 60) return AppLocales.notification.timeJustNow.tr;
    if (diff.inMinutes < 60) {
      return AppLocales.notification.timeMinutesAgo.trParams({
        'count': '${diff.inMinutes}',
      });
    }
    if (diff.inHours < 24) {
      return AppLocales.notification.timeHoursAgo.trParams({
        'count': '${diff.inHours}',
      });
    }
    if (diff.inDays < 7) {
      return AppLocales.notification.timeDaysAgo.trParams({
        'count': '${diff.inDays}',
      });
    }
    return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year}';
  }

  bool _isOverflowing(NotificationModel item) {
    return item.message.length > 85 ||
        item.message.contains('\n') ||
        item.title.length > 50;
  }

  Widget? _resolveBadge(NotificationModel item) {
    final typeStr =
        (item.metadata.type ?? item.operationType ?? '').toLowerCase();
    final statusStr = (item.operationStatus ?? '').toLowerCase();
    if (typeStr.isEmpty && statusStr.isEmpty) return null;

    if (typeStr.contains('error') ||
        typeStr.contains('fail') ||
        statusStr == 'failed') {
      return AppBadge(
        text: AppLocales.common.error.tr,
        type: EBadgeVariant.error,
      );
    }
    if (typeStr.contains('warn')) {
      return AppBadge(
        text: AppLocales.common.warning.tr,
        type: EBadgeVariant.warning,
      );
    }
    if (typeStr.contains('success') ||
        typeStr.contains('complete') ||
        typeStr.contains('paid') ||
        typeStr == 'atom_updated' ||
        typeStr == 'asset_processed' ||
        typeStr == 'ai_response_ready' ||
        statusStr == 'completed') {
      return AppBadge(
        text: AppLocales.common.success.tr,
        type: EBadgeVariant.success,
      );
    }
    if (typeStr.contains('marketing') || typeStr.contains('promo')) {
      return AppBadge(
        text: AppLocales.common.info.tr,
        type: EBadgeVariant.secondary,
      );
    }
    if (typeStr.contains('system') ||
        typeStr.contains('iam') ||
        typeStr.contains('broadcast') ||
        typeStr.contains('reminder')) {
      return AppBadge(
        text: AppLocales.common.info.tr,
        type: EBadgeVariant.info,
      );
    }
    return null;
  }

  void _showDetailBottomSheet(NotificationModel item) {
    final colors = context.colors;
    final typo = context.typo;
    final ctaText = item.metadata.ctaText?.isNotEmpty == true
        ? item.metadata.ctaText!
        : AppLocales.notification.openLink.tr;
    final badge = _resolveBadge(item);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => AppBottomSheet(
        maxHeightFraction: 0.8,
        crossAxisAlignment: CrossAxisAlignment.start,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (badge != null) ...[
                  badge,
                  SizedBox(width: Design.spacing.sm),
                ],
                const Spacer(),
                Text(
                  _formatTimeAgo(item.createdAt),
                  style: typo.caption.copyWith(
                    color: colors.textSecondary.withValues(alpha: 0.7),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            SizedBox(height: Design.spacing.sm),
            Text(
              item.title,
              style: typo.headline3.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.textPrimary,
              ),
            ),
            SizedBox(height: Design.spacing.md),
            Flexible(
              child: AppScrollView(
                child: Text(
                  item.message,
                  style: typo.bodyLarge.copyWith(
                    color: colors.textPrimary.withValues(alpha: 0.9),
                    height: 1.5,
                  ),
                ),
              ),
            ),
            SizedBox(height: Design.spacing.xl),
            if (item.link != null && item.link!.isNotEmpty)
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      text: AppLocales.common.cancel.tr,
                      type: EButtonType.secondary,
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ),
                  SizedBox(width: Design.spacing.md),
                  Expanded(
                    child: AppButton(
                      text: ctaText,
                      type: EButtonType.primary,
                      icon: Design.icons.openLink,
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _controller.handleNotificationTap(item);
                      },
                    ),
                  ),
                ],
              )
            else
              AppButton(
                text: AppLocales.common.ok.tr,
                type: EButtonType.primary,
                isExpanded: true,
                onPressed: () => Navigator.pop(sheetContext),
              ),
          ],
        ),
      ),
    );
  }

  void _handleNotificationTap(NotificationModel item) {
    // Sign-in alerts keep only the mark-as-read behavior - no detail sheet,
    // no navigation, no web dialogs.
    if (item.isSignInAlert) {
      _controller.markAsRead(item);
      return;
    }
    if (_isOverflowing(item)) {
      _controller.markAsRead(item);
      _showDetailBottomSheet(item);
    } else {
      _controller.handleNotificationTap(item);
    }
  }

  /// Flat list of [_DayHeader] separators + notifications for the ListView.
  List<Object> _buildRows() {
    final rows = <Object>[];
    DateTime? currentDay;

    for (final item in _controller.notifications) {
      final created = item.createdAt.toLocal();
      final day = DateTime(created.year, created.month, created.day);

      if (currentDay == null || day != currentDay) {
        rows.add(_DayHeader(day));
        currentDay = day;
      }
      rows.add(item);
    }
    return rows;
  }

  Widget _buildDayHeader(BuildContext context, DateTime day) {
    return Padding(
      padding: EdgeInsets.only(
        top: Design.spacing.xs,
        bottom: Design.spacing.xs,
      ),
      child: Text(
        _dayLabel(context, day),
        style: context.typo.labelMedium.copyWith(
          color: context.colors.textSecondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  String _dayLabel(BuildContext context, DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;

    if (diff == 0) return AppLocales.notification.today.tr;
    if (diff == 1) return AppLocales.notification.yesterday.tr;
    return MaterialLocalizations.of(context).formatMediumDate(day);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppPage(
      title: AppLocales.notification.title.tr,
      showBackButton: true,
      padding: EdgeInsets.zero,
      actions: [
        Obx(() {
          final hasUnread = _controller.unreadCount.value > 0;
          return AppButton(
            type: EButtonType.icon,
            icon: Design.icons.checkAll,
            tooltip: AppLocales.notification.markAllAsRead.tr,
            color: hasUnread
                ? colors.primary
                : colors.textSecondary.withValues(alpha: 0.5),
            onPressed: hasUnread
                ? () {
                    _controller.markAllAsRead();
                    AppSnackbar.success(
                      AppLocales.notification.markAllAsRead.tr,
                    );
                  }
                : null,
          );
        }),
      ],
      child: Column(
        children: [
          // ── Filter Segment Bar ──────────────────────────────
          Padding(
            padding: EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              Design.spacing.sm,
              Design.spacing.screenPadding,
              Design.spacing.xs,
            ),
            child: Obx(
              () => AppTabBar<String>(
                radius: 999,
                value: _controller.currentFilter.value,
                onChanged: _controller.changeFilter,
                items: [
                  AppTabItem(
                    value: NotificationConstants.filterAll,
                    label: AppLocales.notification.all.tr,
                  ),
                  AppTabItem(
                    value: NotificationConstants.filterUnread,
                    label: AppLocales.notification.unread.tr,
                    badgeCount: _controller.unreadCount.value,
                  ),
                  AppTabItem(
                    value: NotificationConstants.filterRead,
                    label: AppLocales.notification.read.tr,
                  ),
                ],
              ),
            ),
          ),

          // ── Notifications List ─────────────────────────────
          Expanded(
            child: Obx(() {
              if (_controller.isLoading.value &&
                  _controller.notifications.isEmpty) {
                return const AppSkeletonList(itemCount: 4, itemHeight: 88);
              }

              if (_controller.notifications.isEmpty) {
                final filter = _controller.currentFilter.value;
                final emptyTitle =
                    filter == NotificationConstants.filterUnread
                    ? AppLocales.notification.emptyUnreadTitle.tr
                    : filter == NotificationConstants.filterRead
                    ? AppLocales.notification.emptyReadTitle.tr
                    : AppLocales.notification.emptyAllTitle.tr;
                final emptySubtitle =
                    filter == NotificationConstants.filterUnread
                    ? AppLocales.notification.emptyUnreadSub.tr
                    : filter == NotificationConstants.filterRead
                    ? AppLocales.notification.emptyReadSub.tr
                    : AppLocales.notification.emptyAllSub.tr;

                return RefreshIndicator(
                  onRefresh: () =>
                      _controller.fetchNotifications(refresh: true),
                  color: colors.primary,
                  child: LayoutBuilder(
                    builder: (context, constraints) => ShadowSafeScrollClip(
                      child: ListView(
                        clipBehavior: Clip.none,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.all(Design.spacing.screenPadding),
                        children: [
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: (constraints.maxHeight -
                                      Design.spacing.screenPadding * 2)
                                  .clamp(0.0, double.infinity),
                            ),
                            child: Center(
                              child: AppEmptyState(
                                icon: Design.icons.bell,
                                title: emptyTitle,
                                subtitle: emptySubtitle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              final rows = _buildRows();

              return RefreshIndicator(
                onRefresh: () => _controller.fetchNotifications(refresh: true),
                color: colors.primary,
                child: ShadowSafeScrollClip(
                  child: ListView.separated(
                    clipBehavior: Clip.none,
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      Design.spacing.screenPadding,
                      Design.spacing.lg + Design.spacing.xs,
                      Design.spacing.screenPadding,
                      Design.spacing.xl + MediaQuery.paddingOf(context).bottom,
                    ),
                    itemCount:
                        rows.length + (_controller.isLoadingMore.value ? 1 : 0),
                    separatorBuilder: (context, index) {
                      final hasNext = index + 1 < rows.length;
                      if (hasNext && rows[index + 1] is _DayHeader) {
                        return SizedBox(height: Design.spacing.lg);
                      }
                      return SizedBox(height: Design.spacing.sm);
                    },
                    itemBuilder: (context, index) {
                      if (index == rows.length) {
                        return Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: Design.spacing.lg,
                          ),
                          child: const Center(
                            child: AppLoading(size: LoadingSize.small),
                          ),
                        );
                      }

                      final row = rows[index];
                      if (row is _DayHeader) {
                        return _buildDayHeader(context, row.day);
                      }
                      return _buildNotificationCard(
                        context,
                        row as NotificationModel,
                      );
                    },
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(BuildContext context, NotificationModel item) {
    final colors = context.colors;
    final typo = context.typo;

    return Dismissible(
      key: Key('notif_${item.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        return await AppDialog.confirm(
          context: context,
          title: AppLocales.notification.deleteTitle.tr,
          message: AppLocales.notification.deleteConfirm.tr,
          confirmLabel: AppLocales.common.delete.tr,
          destructive: true,
        );
      },
      onDismissed: (_) {
        _controller.deleteNotification(item);
        AppSnackbar.info(AppLocales.notification.deleted.tr);
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: Design.spacing.xl),
        decoration: BoxDecoration(
          color: colors.error,
          borderRadius: BorderRadius.circular(Design.spacing.radiusMedium),
        ),
        child: Icon(Design.icons.delete, color: colors.onError),
      ),
      child: AppCard(
        padding: EdgeInsets.all(Design.spacing.md),
        // Read items sit on the default neumo fill (with its convex wash);
        // unread keeps a soft green tint as the distinction.
        backgroundColor: item.read
            ? null
            : Color.alphaBlend(
                colors.primary.withValues(alpha: 0.06),
                colors.neumo,
              ),
        onTap: () => _handleNotificationTap(item),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Fixed-width indicator rail so unread dots and read bells align on one axis.
            Container(
              width: 20,
              height: 20,
              margin: EdgeInsets.only(
                top: 2,
                right: Design.spacing.md,
              ),
              alignment: Alignment.center,
              child: item.read
                  ? Icon(
                      Design.icons.bell,
                      size: 20,
                      color: colors.textSecondary.withValues(alpha: 0.6),
                    )
                  : Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colors.primary.withValues(alpha: 0.22),
                          width: 2,
                        ),
                      ),
                    ),
            ),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_resolveBadge(item) != null) ...[
                              _resolveBadge(item)!,
                              SizedBox(height: Design.spacing.xs),
                            ],
                            Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: item.read
                                  ? typo.bodyLarge.copyWith(
                                      fontWeight: FontWeight.w500,
                                      color: colors.textSecondary,
                                    )
                                  : typo.bodyLarge.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colors.textPrimary,
                                    ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: Design.spacing.sm),
                      Text(
                        formatTimeAgo(item.createdAt),
                        style: typo.caption.copyWith(
                          color: colors.textSecondary.withValues(alpha: 0.7),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: Design.spacing.xs),
                  Text(
                    item.message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: typo.bodyMedium.copyWith(
                      color: item.read
                          ? colors.textSecondary
                          : colors.textPrimary,
                    ),
                  ),
                  if (_isOverflowing(item)) ...[
                    SizedBox(height: Design.spacing.xs),
                    Text(
                      AppLocales.notification.readMore.tr,
                      style: typo.caption.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (!_isOverflowing(item) &&
                      !item.isSignInAlert &&
                      item.link != null &&
                      item.link!.isNotEmpty) ...[
                    SizedBox(height: Design.spacing.sm),
                    Row(
                      children: [
                        Icon(
                          Design.icons.openLink,
                          size: 14,
                          color: colors.primary,
                        ),
                        SizedBox(width: Design.spacing.xs),
                        // Long deep links must ellipsize, not overflow
                        // (tester report: a 1428px link blew the card).
                        Expanded(
                          child: Text(
                            item.link!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typo.caption.copyWith(
                              color: colors.primary,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Delete Action
            AppButton(
              type: EButtonType.icon,
              icon: Design.icons.close,
              color: colors.textSecondary.withValues(alpha: 0.6),
              tooltip: AppLocales.common.delete.tr,
              onPressed: () async {
                final confirmed = await AppDialog.confirm(
                  context: context,
                  title: AppLocales.notification.deleteTitle.tr,
                  message: AppLocales.notification.deleteConfirm.tr,
                  confirmLabel: AppLocales.common.delete.tr,
                  destructive: true,
                );
                if (confirmed) {
                  _controller.deleteNotification(item);
                  AppSnackbar.info(AppLocales.notification.deleted.tr);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Date separator row in the notifications list ("Today" / "Yesterday" / date).
class _DayHeader {
  const _DayHeader(this.day);

  final DateTime day;
}
