// lib/modules/agenda/pages/agenda.page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../ai/helpers/ask_with_neuron.helper.dart';
import '../../home/data/models/models.dart';
import '../../home/widgets/meetings_block.dart';
import '../controllers/agenda.controller.dart';

/// Day-grouped meetings agenda: Upcoming (Device Calendar) | Previous (recorded).
class AgendaPage extends GetView<AgendaController> {
  const AgendaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppPage(
      title: AppLocales.home.meetings.tr,
      showBackButton: true,
      showTimeZone: false,
      backgroundColor: colors.background,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              Design.spacing.sm,
              Design.spacing.screenPadding,
              Design.spacing.md,
            ),
            child: Obx(
              () => MeetingsModeToggle(
                mode: controller.mode.value,
                onChanged: controller.setMode,
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              final mode = controller.mode.value;
              final rows = <Widget>[];
              if (mode == 'previous') {
                _groupPrevious(context, rows);
              } else {
                _groupUpcoming(context, rows);
              }
              if (controller.isLoading.value && rows.isEmpty) {
                return const AppSkeletonList(itemCount: 4, itemHeight: 72);
              }
              if (rows.isEmpty) {
                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(Design.spacing.screenPadding),
                    child: mode != 'previous' && !controller.calendarConnected.value
                        ? AppEmptyState(
                            icon: Design.icons.calendar,
                            title: AppLocales.home.connectForMeetings.tr,
                            subtitle: AppLocales.home.connectForMeetingsSub.tr,
                            primaryLabel: AppLocales.home.connectForMeetings.tr,
                            primaryIcon: Design.icons.calendar,
                            onPrimaryTap: controller.connectDeviceCalendar,
                          )
                        : mode == 'previous'
                        ? AppEmptyState(
                            icon: Design.icons.mic,
                            title: AppLocales.home.noPreviousTitle.tr,
                            subtitle: AppLocales.home.noPreviousSub.tr,
                            primaryLabel: AppLocales.home.recordMeeting.tr,
                            primaryIcon: Design.icons.mic,
                            onPrimaryTap: () {
                              if (!requireOnline()) return;
                              AppRoutes.toLiveActivity();
                            },
                          )
                        : AppEmptyState(
                            icon: Design.icons.calendar,
                            title: AppLocales.home.noUpcomingTitle.tr,
                            subtitle: AppLocales.home.noUpcomingSub.tr,
                            primaryLabel: AppLocales.home.recordMeeting.tr,
                            primaryIcon: Design.icons.mic,
                            onPrimaryTap: () {
                              if (!requireOnline()) return;
                              AppRoutes.toLiveActivity();
                            },
                          ),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: controller.load,
                color: colors.primary,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    Design.spacing.screenPadding,
                    Design.spacing.lg + Design.spacing.xs,
                    Design.spacing.screenPadding,
                    Design.spacing.xxl + MediaQuery.paddingOf(context).bottom,
                  ),
                  children: rows,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  void _groupUpcoming(BuildContext context, List<Widget> rows) {
    final canPrep = controller.previous.isNotEmpty || hasWorkspaceAtoms();
    final now = DateTime.now();
    final groups = _groupByDay<Map<String, dynamic>>(
      controller.upcoming,
      (event) => parseMeetingTime(event['start']),
      now,
    );

    for (final group in groups) {
      _addHeader(
        context,
        rows,
        group.label,
        count: group.items.length,
        isFirst: rows.isEmpty,
      );
      for (final event in group.items) {
        final start = parseMeetingTime(event['start']);
        final end = parseMeetingTime(event['end']);
        final timeLabel = start == null
            ? '--:--'
            : meetingTimeRangeLabel(start, end);
        final countdown = start != null && start.isAfter(now)
            ? meetingCountdown(start, now)
            : null;
        final isSameDay =
            start != null &&
            start.year == now.year &&
            start.month == now.month &&
            start.day == now.day;
        final link = event['link']?.toString();

        rows.add(
          Padding(
            padding: EdgeInsets.only(bottom: Design.spacing.sm),
            child: UpcomingMeetingCard(
              title: event['title']?.toString() ?? '',
              timeLabel: timeLabel,
              countdown: isSameDay ? countdown : null,
              trailing: canPrep
                  ? AppNeumoPressable(
                      onTap: () => showPrepBriefSheet(context, event),
                      height: 44,
                      padding: EdgeInsets.symmetric(
                        horizontal: Design.spacing.md,
                      ),
                      radius: Design.spacing.radiusMedium,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Design.icons.sparkles,
                            size: Design.spacing.iconSmall,
                            color: context.colors.primary,
                          ),
                          SizedBox(width: Design.spacing.xs),
                          Text(
                            AppLocales.home.prep.tr,
                            style: context.typo.labelMedium.copyWith(
                              color: context.colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    )
                  : null,
              onTap: () => _openEventLink(link),
            ),
          ),
        );
      }
    }
  }

  Future<void> _openEventLink(String? link) async {
    if (link != null && link.isNotEmpty) {
      final uri = Uri.tryParse(link);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }
    if (Get.isRegistered<DeviceCalendarService>()) {
      await Get.find<DeviceCalendarService>().openCalendarApp();
    }
  }

  void _groupPrevious(BuildContext context, List<Widget> rows) {
    final now = DateTime.now();
    final groups = _groupByDay<AtomModel>(
      controller.previous,
      (atom) =>
          parseMeetingTime(atom.meetingStartedAt) ??
          DateTime.tryParse(atom.createdAt)?.toLocal(),
      now,
    );

    for (final group in groups) {
      _addHeader(
        context,
        rows,
        group.label,
        count: group.items.length,
        isFirst: rows.isEmpty,
      );
      for (final atom in group.items) {
        final time =
            parseMeetingTime(atom.meetingStartedAt) ??
            DateTime.tryParse(atom.createdAt)?.toLocal();
        rows.add(
          Padding(
            padding: EdgeInsets.only(bottom: Design.spacing.sm),
            child: PreviousMeetingCard(
              atom: atom,
              timeLabel: time == null ? '--:--' : meetingTimeLabel(time),
              onTap: () => AppRoutes.toAtomDetail(atomId: atom.id),
            ),
          ),
        );
      }
    }
  }

  List<({String label, List<T> items})> _groupByDay<T>(
    List<T> items,
    DateTime? Function(T) dateOf,
    DateTime now,
  ) {
    final groups = <({String label, List<T> items})>[];
    for (final item in items) {
      final dt = dateOf(item);
      final label = dt == null ? '--' : meetingDateLabel(dt, now);
      if (groups.isEmpty || groups.last.label != label) {
        groups.add((label: label, items: [item]));
      } else {
        groups.last.items.add(item);
      }
    }
    return groups;
  }

  void _addHeader(
    BuildContext context,
    List<Widget> rows,
    String label, {
    required int count,
    required bool isFirst,
  }) {
    final colors = context.colors;
    rows.add(
      Padding(
        padding: EdgeInsets.only(
          top: isFirst ? Design.spacing.xs : Design.spacing.lg,
          bottom: Design.spacing.sm,
        ),
        child: Row(
          children: [
            Text(
              label,
              style: context.typo.labelLarge.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(width: Design.spacing.xs + 2),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: Design.spacing.sm,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: colors.neumo,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: colors.border.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                '$count',
                style: context.typo.caption.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
