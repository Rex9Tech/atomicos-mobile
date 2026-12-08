// lib/modules/home/widgets/meetings_block.dart
//
// The Home meetings block: a "Next up" hero for the next Device Calendar
// event, an Upcoming | Previous toggle, and compact rows. Previous rows are the
// recorded meeting atoms; Upcoming comes from the device's native calendar
// provider. See AgendaPage for the full day-grouped list.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/models/models.dart';
import 'prep_brief_sheet.dart';
export 'prep_brief_sheet.dart';

const _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Compact user-friendly date label: "Dec 5" (or "Jan 4, 2027" for another year).
String meetingDateLabel(DateTime date, DateTime now) {
  final month = _shortMonths[date.month - 1];
  if (date.year != now.year) {
    return '$month ${date.day}, ${date.year}';
  }
  return '$month ${date.day}';
}

/// User-friendly label for the next meeting chip:
/// - < 15 min away       -> "starting soon"
/// - Tomorrow (next day) -> "Tomorrow"
/// - Within 24h (today)  -> "in 2h 15m" / "in 2h" / "in 40m"
/// - Further out         -> meeting date ("Dec 5" / "Jan 4, 2027")
String meetingCountdown(DateTime start, DateTime now) {
  final diff = start.difference(now);
  if (diff.inMinutes < 15) return AppLocales.home.startingSoon.tr;

  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(start.year, start.month, start.day);
  final dayDiff = target.difference(today).inDays;

  if (dayDiff == 1) return AppLocales.home.tomorrow.tr;

  if (diff.inHours < 24 && dayDiff == 0) {
    final hours = diff.inHours;
    final minutes = diff.inMinutes % 60;
    final time = hours > 0
        ? (minutes > 0 ? '${hours}h ${minutes}m' : '${hours}h')
        : '${minutes}m';
    return AppLocales.home.inTime.trParams({'time': time});
  }

  return meetingDateLabel(start, now);
}

/// "14:00" style label for a local DateTime.
String meetingTimeLabel(DateTime time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

/// Parses a server event payload value (ISO string) into local time.
DateTime? parseMeetingTime(dynamic value) {
  final raw = value?.toString();
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toLocal();
}

/// A single compact meeting row - reused by the Home block and the agenda.
class MeetingRow extends StatelessWidget {
  const MeetingRow({
    super.key,
    required this.title,
    required this.timeLabel,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String timeLabel;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoPressable(
      onTap: onTap,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.md,
        vertical: Design.spacing.sm,
      ),
      radius: Design.spacing.radiusMedium,
      child: Row(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48),
            child: Text(
              timeLabel,
              style: context.typo.labelMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          SizedBox(width: Design.spacing.sm),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.typo.bodyMedium,
            ),
          ),
          if (trailing != null) ...[
            SizedBox(width: Design.spacing.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Small state chip for previous meetings: Summary ready / Processing.
class MeetingStateChip extends StatelessWidget {
  const MeetingStateChip({super.key, required this.label, required this.ready});

  final String label;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = ready ? colors.primary : colors.textSecondary;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.sm,
        vertical: Design.spacing.xs / 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: context.typo.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// The meetings block shown at the top of Home.
class MeetingsBlock extends StatelessWidget {
  const MeetingsBlock({
    super.key,
    required this.mode,
    required this.onModeChanged,
    required this.calendarConnected,
    required this.upcoming,
    required this.previous,
    required this.onSeeAll,
    required this.onConnect,
    this.hasMeetingHistory = true,
  });

  /// 'upcoming' | 'previous'
  final String mode;
  final ValueChanged<String> onModeChanged;
  final bool calendarConnected;
  final List<Map<String, dynamic>> upcoming;
  final List<AtomModel> previous;
  final VoidCallback onSeeAll;
  final VoidCallback onConnect;
  final bool hasMeetingHistory;

  bool get _isUpcoming => mode != 'previous';
  bool get _canShowPrep => hasMeetingHistory || previous.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppLocales.home.meetings.tr,
                style: context.typo.labelLarge,
              ),
            ),
            GestureDetector(
              onTap: onSeeAll,
              behavior: HitTestBehavior.opaque,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    AppLocales.home.seeAllMeetings.tr,
                    style: context.typo.labelMedium.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: Design.spacing.sm),
        MeetingsModeToggle(mode: mode, onChanged: onModeChanged),
        SizedBox(height: Design.spacing.md),
        if (_isUpcoming) _buildUpcoming(context) else _buildPrevious(context),
      ],
    );
  }

  Widget _buildUpcoming(BuildContext context) {
    if (!calendarConnected) {
      return _ConnectCta(onConnect: onConnect);
    }
    if (upcoming.isEmpty) {
      return AppEmptyState(
        compact: true,
        icon: Design.icons.calendar,
        title: AppLocales.home.noUpcomingTitle.tr,
        subtitle: AppLocales.home.noUpcomingSub.tr,
      );
    }

    final hero = upcoming.first;
    final rest = upcoming.skip(1).take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _NextUpHero(event: hero, showPrep: _canShowPrep),
        for (final event in rest) ...[
          SizedBox(height: Design.spacing.sm),
          MeetingRow(
            title: event['title']?.toString() ?? '',
            timeLabel: _eventTimeLabel(event),
            trailing: _canShowPrep
                ? _PrepChipButton(
                    onTap: () => showPrepBriefSheet(context, event),
                  )
                : null,
            onTap: () => _openEventLink(event),
          ),
        ],
      ],
    );
  }

  Widget _buildPrevious(BuildContext context) {
    if (previous.isEmpty) {
      return AppEmptyState(
        compact: true,
        icon: Design.icons.micOutline,
        title: AppLocales.home.noPreviousTitle.tr,
        subtitle: AppLocales.home.noPreviousSub.tr,
        primaryLabel: AppLocales.home.recordMeeting.tr,
        primaryIcon: Design.icons.mic,
        onPrimaryTap: AppRoutes.toLiveActivity,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < previous.length && i < 3; i++) ...[
          if (i > 0) SizedBox(height: Design.spacing.sm),
          MeetingRow(
            title: previous[i].title,
            timeLabel: _previousTimeLabel(previous[i]),
            trailing: MeetingStateChip(
              label: previous[i].summaryBlocks.isNotEmpty
                  ? AppLocales.home.summaryReady.tr
                  : AppLocales.home.processingShort.tr,
              ready: previous[i].summaryBlocks.isNotEmpty,
            ),
            onTap: () => AppRoutes.toAtomDetail(atomId: previous[i].id),
          ),
        ],
      ],
    );
  }

  String _eventTimeLabel(Map<String, dynamic> event) {
    final start = parseMeetingTime(event['start']);
    return start == null ? '--:--' : meetingTimeLabel(start);
  }

  String _previousTimeLabel(AtomModel atom) {
    final time =
        parseMeetingTime(atom.meetingStartedAt) ??
        DateTime.tryParse(atom.createdAt)?.toLocal();
    if (time == null) return '--:--';
    final now = DateTime.now();
    final sameDay =
        time.year == now.year && time.month == now.month && time.day == now.day;
    final label = sameDay
        ? AppLocales.home.today.tr
        : meetingTimeLabel(time);
    return label;
  }

  Future<void> _openEventLink(Map<String, dynamic> event) async {
    final link = event['link']?.toString();
    if (link != null && link.isNotEmpty) {
      await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
      return;
    }
    if (Get.isRegistered<DeviceCalendarService>()) {
      await Get.find<DeviceCalendarService>().openCalendarApp();
    }
  }
}

class MeetingsModeToggle extends StatelessWidget {
  const MeetingsModeToggle({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  final String mode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final activeMode = mode == 'previous' ? 'previous' : 'upcoming';

    return AppTabBar<String>(
      value: activeMode,
      onChanged: onChanged,
      items: [
        AppTabItem(
          value: 'upcoming',
          label: AppLocales.home.meetingsUpcoming.tr,
        ),
        AppTabItem(
          value: 'previous',
          label: AppLocales.home.meetingsPrevious.tr,
        ),
      ],
    );
  }
}

class _NextUpHero extends StatefulWidget {
  const _NextUpHero({required this.event, this.showPrep = true});

  final Map<String, dynamic> event;
  final bool showPrep;

  @override
  State<_NextUpHero> createState() => _NextUpHeroState();
}

class _NextUpHeroState extends State<_NextUpHero> {
  final StorageService? _storage =
      Get.isRegistered<StorageService>() ? Get.find<StorageService>() : null;

  String get _eventKey {
    final id = widget.event['id']?.toString() ?? '';
    if (id.isNotEmpty) return id;
    return '${widget.event['title']}_${widget.event['start']}';
  }

  void _dismissMissedPrompt() {
    _storage?.dismissMissedMeeting(_eventKey);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final start = parseMeetingTime(widget.event['start']);
    final end = parseMeetingTime(widget.event['end']);
    final title = widget.event['title']?.toString() ?? '';
    final link = widget.event['link']?.toString() ?? '';
    final now = DateTime.now();
    final isStarted = start != null && now.isAfter(start);
    final isMissedPromptVisible =
        isStarted &&
        !(_storage?.getDismissedMissedMeetings().contains(_eventKey) ?? false);

    return AppNeumoSurface(
      padding: EdgeInsets.all(Design.spacing.lg),
      radius: Design.spacing.radiusXLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocales.home.nextUp.tr.toUpperCase(),
            style: context.typo.caption.copyWith(
              color: colors.textSecondary,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: Design.spacing.sm),
          Row(
            children: [
              if (start != null) ...[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.sm,
                    vertical: Design.spacing.xs / 2,
                  ),
                  decoration: BoxDecoration(
                    color: (isStarted ? colors.warning : colors.primary)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    meetingCountdown(start, now),
                    style: context.typo.caption.copyWith(
                      color: isStarted ? colors.warning : colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(width: Design.spacing.sm),
              ],
              Expanded(
                child: Text(
                  start == null
                      ? ''
                      : end == null
                      ? meetingTimeLabel(start)
                      : '${meetingTimeLabel(start)} - ${meetingTimeLabel(end)}',
                  style: context.typo.labelMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: Design.spacing.sm),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.typo.headline4.copyWith(fontWeight: FontWeight.w700),
          ),
          if (isMissedPromptVisible) ...[
            SizedBox(height: Design.spacing.md),
            Container(
              padding: EdgeInsets.all(Design.spacing.md),
              decoration: BoxDecoration(
                color: colors.warning.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(Design.spacing.radiusMedium),
                border: Border.all(
                  color: colors.warning.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Design.icons.warning,
                        size: Design.spacing.iconSmall,
                        color: colors.warning,
                      ),
                      SizedBox(width: Design.spacing.xs),
                      Expanded(
                        child: Text(
                          AppLocales.home.missedStartTitle.tr,
                          style: context.typo.labelMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: Design.spacing.xs),
                  Text(
                    AppLocales.home.missedStartSub.tr,
                    style: context.typo.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  SizedBox(height: Design.spacing.sm),
                  Row(
                    children: [
                      AppButton(
                        text: AppLocales.home.startRecordingNow.tr,
                        onPressed: AppRoutes.toLiveActivity,
                      ),
                      SizedBox(width: Design.spacing.sm),
                      AppNeumoPressable(
                        onTap: _dismissMissedPrompt,
                        padding: EdgeInsets.symmetric(
                          horizontal: Design.spacing.md,
                          vertical: Design.spacing.sm,
                        ),
                        radius: Design.spacing.radiusMedium,
                        child: Text(
                          AppLocales.home.dismiss.tr,
                          style: context.typo.labelMedium.copyWith(
                            color: colors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else ...[
            SizedBox(height: Design.spacing.md),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    text: AppLocales.home.recordMeeting.tr,
                    icon: Design.icons.mic,
                    onPressed: AppRoutes.toLiveActivity,
                  ),
                ),
                if (widget.showPrep) ...[
                  SizedBox(width: Design.spacing.sm),
                  _PrepChipButton(
                    onTap: () => showPrepBriefSheet(context, widget.event),
                  ),
                ],
                if (link.isNotEmpty) ...[
                  SizedBox(width: Design.spacing.sm),
                  AppNeumoPressable(
                    onTap: () => launchUrl(
                      Uri.parse(link),
                      mode: LaunchMode.externalApplication,
                    ),
                    height: Design.spacing.buttonHeight,
                    padding: EdgeInsets.symmetric(
                      horizontal: Design.spacing.md,
                    ),
                    radius: 999,
                    child: Center(
                      widthFactor: 1,
                      child: Icon(
                        Design.icons.openLink,
                        size: Design.spacing.iconSmall,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            SizedBox(height: Design.spacing.sm),
            Text(
              AppLocales.home.manualStartHint.tr,
              style: context.typo.caption.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ConnectCta extends StatelessWidget {
  const _ConnectCta({required this.onConnect});

  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoPressable(
      onTap: onConnect,
      padding: EdgeInsets.all(Design.spacing.md),
      radius: Design.spacing.radiusLarge,
      child: Row(
        children: [
          AppNeumoSurface(
            circle: true,
            soft: true,
            width: 40,
            height: 40,
            padding: EdgeInsets.zero,
            color: colors.neumoTinted,
            child: Center(
              child: Icon(
                Design.icons.calendar,
                size: Design.spacing.iconSmall,
                color: colors.primary,
              ),
            ),
          ),
          SizedBox(width: Design.spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppLocales.home.connectForMeetings.tr,
                  style: context.typo.labelMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppLocales.home.connectForMeetingsSub.tr,
                  style: context.typo.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: Design.spacing.sm),
          Icon(
            Design.icons.rightArrow,
            size: Design.spacing.iconSmall,
            color: colors.primary,
          ),
        ],
      ),
    );
  }
}

class _PrepChipButton extends StatelessWidget {
  const _PrepChipButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppNeumoPressable(
      onTap: onTap,
      soft: true,
      height: Design.spacing.buttonHeight,
      padding: EdgeInsets.symmetric(horizontal: Design.spacing.lg),
      radius: 999,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Design.icons.sparkles,
            size: Design.spacing.iconSmall,
            color: colors.primary,
          ),
          SizedBox(width: Design.spacing.xs),
          Text(
            AppLocales.home.prep.tr,
            style: context.typo.labelLarge.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
