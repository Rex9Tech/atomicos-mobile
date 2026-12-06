// lib/modules/agenda/pages/agenda.page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../home/widgets/meetings_block.dart';
import '../controllers/agenda.controller.dart';

/// Day-grouped meetings agenda: Upcoming (Device Calendar) | Past (recorded).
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(
            () => MeetingsModeToggle(
              mode: controller.mode.value,
              onChanged: controller.setMode,
            ),
          ),
          SizedBox(height: Design.spacing.md),
          Expanded(
            child: Obx(() {
              final mode = controller.mode.value;
              final rows = <Widget>[];
              if (mode == 'past') {
                _groupPast(context, rows);
              } else {
                _groupUpcoming(context, rows);
              }
              if (controller.isLoading.value && rows.isEmpty) {
                return const AppSkeletonList(itemCount: 4, itemHeight: 72);
              }
              if (rows.isEmpty) {
                if (mode != 'past' && !controller.calendarConnected.value) {
                  rows.add(
                    Padding(
                      padding: EdgeInsets.only(top: Design.spacing.md),
                      child: AppNeumoPressable(
                        onTap: controller.connectDeviceCalendar,
                        padding: EdgeInsets.all(Design.spacing.md),
                        radius: Design.spacing.radiusMedium,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                AppLocales.home.connectForMeetings.tr,
                                style: context.typo.bodySmall.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ),
                            Icon(
                              Design.icons.rightArrow,
                              size: Design.spacing.iconSmall,
                              color: colors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                } else {
                  rows.add(
                    Padding(
                      padding: EdgeInsets.only(top: Design.spacing.xl),
                      child: Text(
                        mode == 'past'
                            ? AppLocales.home.noPastMeetings.tr
                            : AppLocales.home.noUpcomingMeetings.tr,
                        textAlign: TextAlign.center,
                        style: context.typo.bodyMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  );
                }
              }
              return RefreshIndicator(
                onRefresh: controller.load,
                color: colors.primary,
                child: ListView(
                  clipBehavior: Clip.hardEdge,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(bottom: Design.spacing.xxl),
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
    String? last;
    for (final event in controller.upcoming) {
      final start = parseMeetingTime(event['start']);
      final label = start == null
          ? '--'
          : _dayLabel(start, DateTime.now());
      if (label != last) {
        _addHeader(context, rows, label);
        last = label;
      }
      final link = event['link']?.toString();
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: Design.spacing.sm),
          child: MeetingRow(
            title: event['title']?.toString() ?? '',
            timeLabel: start == null ? '--:--' : meetingTimeLabel(start),
            onTap: () => _openEventLink(link),
          ),
        ),
      );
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

  void _groupPast(BuildContext context, List<Widget> rows) {
    String? last;
    for (final atom in controller.past) {
      final time =
          parseMeetingTime(atom.meetingStartedAt) ??
          DateTime.tryParse(atom.createdAt)?.toLocal();
      final label = time == null
          ? '--'
          : _dayLabel(time, DateTime.now());
      if (label != last) {
        _addHeader(context, rows, label);
        last = label;
      }
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: Design.spacing.sm),
          child: MeetingRow(
            title: atom.title,
            timeLabel: time == null ? '--:--' : meetingTimeLabel(time),
            trailing: MeetingStateChip(
              label: atom.summaryBlocks.isNotEmpty
                  ? AppLocales.home.summaryReady.tr
                  : AppLocales.home.processingShort.tr,
              ready: atom.summaryBlocks.isNotEmpty,
            ),
            onTap: () => AppRoutes.toAtomDetail(atomId: atom.id),
          ),
        ),
      );
    }
  }

  String _dayLabel(DateTime day, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(day.year, day.month, day.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return AppLocales.home.today.tr;
    if (diff == 1) return AppLocales.home.tomorrow.tr;
    if (diff == -1) return AppLocales.home.yesterday.tr;
    return '${day.day}/${day.month}';
  }

  void _addHeader(BuildContext context, List<Widget> rows, String label) {
    rows.add(
      Padding(
        padding: EdgeInsets.only(
          top: rows.isEmpty ? 0 : Design.spacing.lg,
          bottom: Design.spacing.xs,
        ),
        child: Text(
          label,
          style: context.typo.labelMedium.copyWith(
            color: context.colors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
