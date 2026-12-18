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
import 'package:atomicos_mobile/helpers/helpers.dart';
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

/// Formatted local clock time label respecting device 12h/24h format.
String meetingTimeLabel(
  DateTime time, {
  BuildContext? context,
  bool? alwaysUse24HourFormat,
}) => AppDateTime.formatLocalTime(
  time,
  context: context,
  alwaysUse24HourFormat: alwaysUse24HourFormat,
);

/// Compact time label or range for an upcoming event respecting device 12h/24h format.
String meetingTimeRangeLabel(
  DateTime start,
  DateTime? end, {
  BuildContext? context,
  bool? alwaysUse24HourFormat,
}) => AppDateTime.formatLocalTimeRange(
  start,
  end,
  context: context,
  alwaysUse24HourFormat: alwaysUse24HourFormat,
);

/// Compact duration label (`< 1m`, `14m`, `1h 05m`) from seconds.
String formatMeetingDuration(int seconds) {
  if (seconds <= 0) return '';
  if (seconds < 60) return '< 1m';
  final totalMinutes = (seconds / 60).round();
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours == 0) return '${minutes}m';
  if (minutes == 0) return '${hours}h';
  return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
}

/// Extracts a clean plain-text preview snippet from a meeting atom's summary
/// blocks or fallback note.
String meetingSummaryPreview(AtomModel atom) {
  for (final block in atom.summaryBlocks) {
    final raw = block is Map
        ? (block['text'] ?? block['content'])?.toString()
        : block?.toString();
    final cleaned = _stripMarkdownPreview(raw ?? '');
    if (cleaned.isNotEmpty) return cleaned;
  }
  return _stripMarkdownPreview(atom.note ?? '');
}

String _stripMarkdownPreview(String raw) {
  return raw
      .replaceAll(RegExp(r'```[\s\S]*?```'), ' ')
      .replaceAll(RegExp(r'[#*_>`~]+'), ' ')
      .replaceAll(RegExp(r'^\s*[-+•]\s+', multiLine: true), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Parses a server event payload value (ISO string) into local time.
DateTime? parseMeetingTime(dynamic value) {
  final raw = value?.toString();
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toLocal();
}

/// Small state chip for recorded meetings: Summary / Processing / Failed.
class MeetingStateChip extends StatelessWidget {
  const MeetingStateChip({
    super.key,
    required this.label,
    required this.ready,
    this.failed = false,
  });

  final String label;
  final bool ready;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = failed
        ? colors.error
        : ready
        ? colors.primary
        : colors.textSecondary;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.sm + 2,
        vertical: Design.spacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Text(
        label,
        style: context.typo.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Informative recorded meeting card used in Agenda ("Previous") and Home.
class PreviousMeetingCard extends StatelessWidget {
  const PreviousMeetingCard({
    super.key,
    required this.atom,
    required this.timeLabel,
    this.onTap,
  });

  final AtomModel atom;
  final String timeLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasSummary = atom.summaryBlocks.isNotEmpty;
    final isFailed = atom.status.toLowerCase() == 'failed' && !hasSummary;
    final statusLabel = isFailed
        ? AppLocales.home.summaryFailed.tr
        : hasSummary
        ? AppLocales.home.summaryReady.tr
        : AppLocales.home.processingShort.tr;

    final durationText = formatMeetingDuration(atom.durationSecs ?? 0);
    final speakersCount = atom.participantsCount ?? 0;
    final attachmentCount = atom.assets
        .where((asset) => !asset.isSourceRecording)
        .length;
    final preview = meetingSummaryPreview(atom);

    return AppNeumoPressable(
      onTap: onTap,
      padding: EdgeInsets.all(Design.spacing.md),
      radius: Design.spacing.radiusLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  atom.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.typo.labelLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ),
              SizedBox(width: Design.spacing.sm),
              MeetingStateChip(
                label: statusLabel,
                ready: hasSummary,
                failed: isFailed,
              ),
            ],
          ),
          SizedBox(height: Design.spacing.sm),
          Wrap(
            spacing: Design.spacing.md,
            runSpacing: Design.spacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _MeetingMetaItem(
                icon: Design.icons.clock,
                text: timeLabel,
              ),
              if (durationText.isNotEmpty)
                _MeetingMetaItem(
                  icon: Design.icons.audioWave,
                  text: durationText,
                ),
              if (speakersCount > 0)
                _MeetingMetaItem(
                  icon: Design.icons.voiceOver,
                  text: AppLocales.home.speakersCount.trParams({
                    'count': '$speakersCount',
                  }),
                ),
              if (attachmentCount > 0)
                _MeetingMetaItem(
                  icon: Design.icons.attachment,
                  text: attachmentCount == 1
                      ? AppLocales.home.fileCountOne.tr
                      : AppLocales.home.filesCount.trParams({
                          'count': '$attachmentCount',
                        }),
                ),
            ],
          ),
          if (isFailed) ...[
            SizedBox(height: Design.spacing.sm),
            Text(
              AppLocales.home.failedRetryHint.tr,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.typo.bodySmall.copyWith(
                color: colors.error,
                height: 1.35,
              ),
            ),
          ] else if (preview.isNotEmpty) ...[
            SizedBox(height: Design.spacing.sm),
            Text(
              preview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.typo.bodySmall.copyWith(
                color: colors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Informative upcoming calendar meeting card with time range, countdown,
/// and optional Prep action.
class UpcomingMeetingCard extends StatelessWidget {
  const UpcomingMeetingCard({
    super.key,
    required this.title,
    required this.timeLabel,
    this.countdown,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String timeLabel;
  final String? countdown;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoPressable(
      onTap: onTap,
      padding: EdgeInsets.all(Design.spacing.md),
      radius: Design.spacing.radiusLarge,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: Design.spacing.sm,
                  runSpacing: Design.spacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _MeetingMetaItem(
                      icon: Design.icons.clock,
                      text: timeLabel,
                    ),
                    if (countdown != null && countdown!.isNotEmpty)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: Design.spacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          countdown!,
                          style: context.typo.caption.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: Design.spacing.xs),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.typo.labelLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ],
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

class _MeetingMetaItem extends StatelessWidget {
  const _MeetingMetaItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: colors.textSecondary),
        SizedBox(width: Design.spacing.xs),
        Text(
          text,
          style: context.typo.caption.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// The meetings block shown at the top of Home.
///
/// Focuses strictly on what needs immediate attention on Home ("Next up"
/// upcoming meetings or most recent meeting recaps when no calendar events
/// are queued), leaving the full `Upcoming | Previous` archive on [AgendaPage].
class MeetingsBlock extends StatelessWidget {
  const MeetingsBlock({
    super.key,
    required this.calendarConnected,
    required this.upcoming,
    required this.previous,
    required this.onSeeAll,
    required this.onConnect,
    this.hasMeetingHistory = true,
  });

  final bool calendarConnected;
  final List<Map<String, dynamic>> upcoming;
  final List<AtomModel> previous;
  final VoidCallback onSeeAll;
  final VoidCallback onConnect;
  final bool hasMeetingHistory;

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
        _buildBody(context),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    if (calendarConnected && upcoming.isNotEmpty) {
      return _buildUpcoming(context);
    }

    if (previous.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < previous.length && i < 2; i++) ...[
            if (i > 0) SizedBox(height: Design.spacing.sm),
          PreviousMeetingCard(
            atom: previous[i],
            timeLabel: _previousTimeLabel(context, previous[i]),
            onTap: () => AppRoutes.toAtomDetail(atomId: previous[i].id),
          ),
          ],
          if (!calendarConnected) ...[
            SizedBox(height: Design.spacing.sm),
            _ConnectCta(onConnect: onConnect),
          ],
        ],
      );
    }

    if (!calendarConnected) {
      return _ConnectCta(onConnect: onConnect);
    }

    return AppEmptyState(
      compact: true,
      icon: Design.icons.calendar,
      title: AppLocales.home.noUpcomingTitle.tr,
      subtitle: AppLocales.home.noUpcomingSub.tr,
    );
  }

  Widget _buildUpcoming(BuildContext context) {
    final now = DateTime.now();
    final hero =
        upcoming.firstWhereOrNull((e) {
          if (e['all_day'] == true) return false;
          final start = parseMeetingTime(e['start']);
          return start != null &&
              start.year == now.year &&
              start.month == now.month &&
              start.day == now.day;
        }) ??
        upcoming.first;
    final rest = upcoming.where((e) => !identical(e, hero)).take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _NextUpHero(event: hero, showPrep: _canShowPrep),
        for (final event in rest) ...[
          SizedBox(height: Design.spacing.sm),
          UpcomingMeetingCard(
            title: event['title']?.toString() ?? '',
            timeLabel: _eventTimeRange(context, event),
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

  String _eventTimeRange(BuildContext context, Map<String, dynamic> event) {
    if (event['all_day'] == true) return AppLocales.home.allDay.tr;
    final start = parseMeetingTime(event['start']);
    if (start == null) return '--:--';
    final end = parseMeetingTime(event['end']);
    return meetingTimeRangeLabel(start, end, context: context);
  }

  String _previousTimeLabel(BuildContext context, AtomModel atom) {
    final time =
        parseMeetingTime(atom.meetingStartedAt) ??
        DateTime.tryParse(atom.createdAt)?.toLocal();
    if (time == null) return '--:--';
    final now = DateTime.now();
    final sameDay =
        time.year == now.year && time.month == now.month && time.day == now.day;
    final clock = meetingTimeLabel(time, context: context);
    if (sameDay) return clock;
    return '${meetingDateLabel(time, now)} · $clock';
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
    final isAllDay = widget.event['all_day'] == true;
    final title = widget.event['title']?.toString() ?? '';
    final link = widget.event['link']?.toString() ?? '';
    final now = DateTime.now();
    final isStarted = !isAllDay && start != null && now.isAfter(start);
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
                    isAllDay
                        ? meetingDateLabel(start, now)
                        : meetingCountdown(start, now),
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
                  isAllDay
                      ? AppLocales.home.allDay.tr
                      : start == null
                      ? ''
                      : meetingTimeRangeLabel(start, end, context: context),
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
                        onPressed: () {
                          if (!requireOnline()) return;
                          final rawContacts = widget.event['contacts'];
                          final contacts = rawContacts is List
                              ? rawContacts
                                    .whereType<Map>()
                                    .map((e) => Map<String, dynamic>.from(e))
                                    .toList(growable: false)
                              : null;
                          AppRoutes.toLiveActivity(
                            title: title.trim().isNotEmpty ? title : null,
                            contacts: contacts,
                          );
                        },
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
                    onPressed: () {
                      if (!requireOnline()) return;
                      AppRoutes.toLiveActivity();
                    },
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
