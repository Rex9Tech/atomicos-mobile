// lib/modules/agenda/pages/agenda.page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../ai/helpers/ask_with_neuron.helper.dart';
import '../../home/data/models/models.dart';
import '../../home/widgets/edit_reminder_sheet.dart';
import '../../home/widgets/meetings_block.dart';
import '../controllers/agenda.controller.dart';

/// Multi-lens meetings & knowledge workspace:
/// Timeline (Calendar Strip + Date Jump) | People | Reminders.
class AgendaPage extends StatefulWidget {
  const AgendaPage({super.key, this.controller});

  final AgendaController? controller;

  @override
  State<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<AgendaPage> {
  late final AgendaController controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    final map = args is Map ? args : const <String, dynamic>{};
    final rawTab = map['tab']?.toString().trim();
    final argTab = (rawTab != null && rawTab.isNotEmpty)
        ? rawTab
        : Get.parameters['tab']?.trim();
    final rawContactId = map['contact_id']?.toString().trim();
    final argContactId = (rawContactId != null && rawContactId.isNotEmpty)
        ? rawContactId
        : Get.parameters['contact_id']?.trim();
    final hasRouteArgs =
        (argTab != null && argTab.isNotEmpty) ||
        (argContactId != null && argContactId.isNotEmpty);

    if (widget.controller != null) {
      controller = widget.controller!;
      _ownsController = false;
    } else if (!hasRouteArgs && Get.isRegistered<AgendaController>()) {
      controller = Get.find<AgendaController>();
      _ownsController = false;
    } else {
      _ownsController = true;
      controller = AgendaController(
        initialTab: argTab,
        initialContactId: argContactId,
      )
        ..onInit()
        ..onReady();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      controller.onClose();
    }
    super.dispose();
  }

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
              Design.spacing.sm,
            ),
            child: Obx(
              () => AppTabBar<String>(
                value: controller.activeTab.value,
                onChanged: controller.setActiveTab,
                items: [
                  AppTabItem(
                    value: 'timeline',
                    label: AppLocales.home.timelineTab.tr,
                  ),
                  AppTabItem(
                    value: 'people',
                    label: AppLocales.home.peopleTab.tr,
                  ),
                  AppTabItem(
                    value: 'reminders',
                    label: AppLocales.home.remindersTab.tr,
                    badgeCount: controller.activeRemindersCount,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              switch (controller.activeTab.value) {
                case 'people':
                  return _buildPeopleBody(context);
                case 'reminders':
                  return _buildRemindersBody(context);
                default:
                  return _buildTimelineBody(context);
              }
            }),
          ),
        ],
      ),
    );
  }

  // ===== TIMELINE LENS =====

  Widget _buildTimelineBody(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.screenPadding,
          ),
          child: _buildCalendarStrip(context),
        ),
        SizedBox(height: Design.spacing.sm),
        Expanded(
          child: Obx(() {
            final selected = controller.selectedDate.value;
            final rows = <Widget>[];
            final upcomingEvents = controller.filteredUpcoming;
            final recordedMeetings = controller.filteredPrevious;
            final pastCalendarEvents = controller.filteredPastCalendar;
            final hasPastItems =
                recordedMeetings.isNotEmpty || pastCalendarEvents.isNotEmpty;

            if (selected == null) {
              if (upcomingEvents.isNotEmpty) {
                _appendUpcomingSection(context, rows, upcomingEvents);
              }
              if (hasPastItems) {
                _appendRecordedSection(
                  context,
                  rows,
                  recordedMeetings,
                  calendarEvents: pastCalendarEvents,
                  includeSectionPrefix: upcomingEvents.isNotEmpty,
                );
              }
            } else {
              final now = DateTime.now();
              final isTodaySelected =
                  AgendaController.dateKey(selected) ==
                  AgendaController.dateKey(now);
              if (isTodaySelected) {
                if (upcomingEvents.isNotEmpty) {
                  _appendUpcomingSection(context, rows, upcomingEvents);
                }
                if (hasPastItems) {
                  _appendRecordedSection(
                    context,
                    rows,
                    recordedMeetings,
                    calendarEvents: pastCalendarEvents,
                    includeSectionPrefix: true,
                  );
                }
              } else if (upcomingEvents.isNotEmpty || hasPastItems) {
                _addHeader(
                  context,
                  rows,
                  meetingDateLabel(selected, now),
                  count:
                      upcomingEvents.length +
                      recordedMeetings.length +
                      pastCalendarEvents.length,
                  isFirst: true,
                );
                if (upcomingEvents.isNotEmpty) {
                  _appendUpcomingSection(
                    context,
                    rows,
                    upcomingEvents,
                    includeHeader: false,
                  );
                }
                if (hasPastItems) {
                  _appendRecordedSection(
                    context,
                    rows,
                    recordedMeetings,
                    calendarEvents: pastCalendarEvents,
                    includeHeader: false,
                  );
                }
              }
            }

            if (controller.isLoading.value && rows.isEmpty) {
              return const AppSkeletonList(itemCount: 4, itemHeight: 72);
            }

            if (rows.isEmpty) {
              final now = DateTime.now();
              final dateText = selected != null
                  ? meetingDateLabel(selected, now)
                  : '';
              return Center(
                child: AppScrollView(
                  padding: EdgeInsets.all(Design.spacing.screenPadding),
                  child: selected != null
                      ? AppEmptyState(
                          icon: Design.icons.calendar,
                          title: AppLocales.home.noMeetingsOnDateTitle.trParams({
                            'date': dateText,
                          }),
                          subtitle: AppLocales.home.noMeetingsOnDateSub.tr,
                          primaryLabel: AppLocales.home.showAllDates.tr,
                          onPrimaryTap: () => controller.selectDate(null),
                        )
                      : !controller.calendarConnected.value
                      ? AppEmptyState(
                          icon: Design.icons.calendar,
                          title: AppLocales.home.connectForMeetings.tr,
                          subtitle: AppLocales.home.connectForMeetingsSub.tr,
                          primaryLabel: AppLocales.home.connectForMeetings.tr,
                          primaryIcon: Design.icons.calendar,
                          onPrimaryTap: controller.connectDeviceCalendar,
                        )
                      : AppEmptyState(
                          icon: Design.icons.mic,
                          title: AppLocales.home.noPreviousTitle.tr,
                          subtitle: AppLocales.home.noPreviousSub.tr,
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
              child: ShadowSafeScrollClip(
                child: ListView(
                  clipBehavior: Clip.none,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    Design.spacing.screenPadding,
                    Design.spacing.sm,
                    Design.spacing.screenPadding,
                    Design.spacing.xxl + MediaQuery.paddingOf(context).bottom,
                  ),
                  children: rows,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildCalendarStrip(BuildContext context) {
    final colors = context.colors;

    return Obx(() {
      final weekStart = controller.focusedWeekStart.value;
      final selected = controller.selectedDate.value;
      final activeKeys = controller.activeDateKeys;
      final now = DateTime.now();
      final todayKey = AgendaController.dateKey(now);
      final selectedKey = selected == null
          ? null
          : AgendaController.dateKey(selected);

      final anchorDay = weekStart.add(const Duration(days: 3));
      final monthLabel = MaterialLocalizations.of(
        context,
      ).formatMonthYear(anchorDay);
      final weekdays = MaterialLocalizations.of(context).narrowWeekdays;
      final isShowingAll = selected == null;

      return AppNeumoSurface(
        radius: Design.spacing.radiusLarge,
        padding: EdgeInsets.fromLTRB(
          Design.spacing.md,
          Design.spacing.sm,
          Design.spacing.md,
          Design.spacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isShowingAll
                        ? AppLocales.home.allMeetingsLabel.tr
                        : monthLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.typo.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(width: Design.spacing.sm),
                AppNeumoSurface(
                  depth: ENeumoDepth.inset,
                  soft: true,
                  radius: 999,
                  padding: const EdgeInsets.all(2),
                  child: _FilterPillOption(
                    label: AppLocales.home.showAllDates.tr,
                    active: isShowingAll,
                    onTap: controller.toggleShowAll,
                  ),
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: isShowingAll
                  ? const SizedBox(width: double.infinity)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(height: Design.spacing.xs),
                        Row(
                          children: [
                            if (selectedKey != todayKey)
                              _FilterPillOption(
                                label: AppLocales.home.today.tr,
                                active: false,
                                onTap: controller.selectToday,
                              ),
                            const Spacer(),
                            _CompactIconBtn(
                              icon: Design.icons.calendar,
                              tooltip: AppLocales.home.jumpToDate.tr,
                              onTap: () =>
                                  _pickJumpDate(context, selected),
                            ),
                            _CompactIconBtn(
                              icon: Design.icons.backArrow,
                              onTap: () => controller.shiftWeek(-1),
                            ),
                            _CompactIconBtn(
                              icon: Design.icons.rightArrow,
                              onTap: () => controller.shiftWeek(1),
                            ),
                          ],
                        ),
                        SizedBox(height: Design.spacing.xs),
                        Row(
                          children: List.generate(7, (index) {
                            final day = weekStart.add(Duration(days: index));
                            final key = AgendaController.dateKey(day);
                            final isSelected = selectedKey == key;
                            final isToday = todayKey == key;
                            final hasActivity = activeKeys.contains(key);
                            final weekdayIndex = day.weekday % 7;

                            return Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  controller.selectDate(day);
                                },
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? colors.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(
                                      Design.spacing.radiusMedium,
                                    ),
                                    border: isToday && !isSelected
                                        ? Border.all(
                                            color: colors.primary.withValues(
                                              alpha: 0.45,
                                            ),
                                          )
                                        : null,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        weekdays[weekdayIndex],
                                        style: context.typo.caption.copyWith(
                                          color: isSelected
                                              ? colors.onPrimary.withValues(
                                                  alpha: 0.85,
                                                )
                                              : isToday
                                              ? colors.primary
                                              : colors.textMuted,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${day.day}',
                                        style: context.typo.labelMedium
                                            .copyWith(
                                              color: isSelected
                                                  ? colors.onPrimary
                                                  : isToday
                                                  ? colors.primary
                                                  : colors.textPrimary,
                                              fontWeight: FontWeight.w700,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: hasActivity
                                              ? (isSelected
                                                    ? colors.onPrimary
                                                    : colors.primary)
                                              : Colors.transparent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      );
    });
  }

  Future<void> _pickJumpDate(BuildContext context, DateTime initial) async {
    final picked = await showAppDatePicker(
      context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      controller.jumpToDate(picked);
    }
  }

  void _appendUpcomingSection(
    BuildContext context,
    List<Widget> rows,
    List<Map<String, dynamic>> events, {
    bool includeHeader = true,
  }) {
    final canPrep = controller.previous.isNotEmpty || hasWorkspaceAtoms();
    final now = DateTime.now();
    final groups = _groupByDay<Map<String, dynamic>>(
      events,
      (event) => parseMeetingTime(event['start']),
      now,
    );

    for (final group in groups) {
      if (includeHeader) {
        _addHeader(
          context,
          rows,
          '${AppLocales.home.meetingsUpcoming.tr} - ${group.label}',
          count: group.items.length,
          isFirst: rows.isEmpty,
        );
      }
      for (final event in group.items) {
        final isAllDay = event['all_day'] == true;
        final start = parseMeetingTime(event['start']);
        final end = parseMeetingTime(event['end']);
        final timeLabel = isAllDay
            ? AppLocales.home.allDay.tr
            : start == null
            ? '--:--'
            : meetingTimeRangeLabel(start, end, context: context);
        final countdown = !isAllDay && start != null && start.isAfter(now)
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

  void _appendRecordedSection(
    BuildContext context,
    List<Widget> rows,
    List<AtomModel> atoms, {
    List<Map<String, dynamic>> calendarEvents = const [],
    bool includeHeader = true,
    bool includeSectionPrefix = false,
  }) {
    final now = DateTime.now();
    final combined = <({DateTime? time, AtomModel? atom, Map<String, dynamic>? calendarEvent})>[
      for (final atom in atoms)
        (
          time:
              parseMeetingTime(atom.meetingStartedAt) ??
              DateTime.tryParse(atom.createdAt)?.toLocal(),
          atom: atom,
          calendarEvent: null,
        ),
      for (final event in calendarEvents)
        (
          time: parseMeetingTime(event['start']),
          atom: null,
          calendarEvent: event,
        ),
    ]..sort((a, b) {
        final aMs = a.time?.millisecondsSinceEpoch ?? 0;
        final bMs = b.time?.millisecondsSinceEpoch ?? 0;
        return bMs.compareTo(aMs);
      });

    final groups = _groupByDay(combined, (entry) => entry.time, now);

    for (var i = 0; i < groups.length; i++) {
      final group = groups[i];
      if (includeHeader) {
        final label = includeSectionPrefix && i == 0
            ? '${AppLocales.home.meetingsPrevious.tr} - ${group.label}'
            : group.label;
        _addHeader(
          context,
          rows,
          label,
          count: group.items.length,
          isFirst: rows.isEmpty,
        );
      }
      for (final entry in group.items) {
        if (entry.atom != null) {
          final atom = entry.atom!;
          final time = entry.time;
          rows.add(
            Padding(
              padding: EdgeInsets.only(bottom: Design.spacing.sm),
              child: PreviousMeetingCard(
                atom: atom,
                timeLabel: time == null
                    ? '--:--'
                    : meetingTimeLabel(time, context: context),
                onTap: () => AppRoutes.toAtomDetail(atomId: atom.id),
              ),
            ),
          );
          continue;
        }

        final event = entry.calendarEvent!;
        final isAllDay = event['all_day'] == true;
        final start = entry.time;
        final end = parseMeetingTime(event['end']);
        final timeLabel = isAllDay
            ? AppLocales.home.allDay.tr
            : start == null
            ? '--:--'
            : meetingTimeRangeLabel(start, end, context: context);
        final link = event['link']?.toString();
        rows.add(
          Padding(
            padding: EdgeInsets.only(bottom: Design.spacing.sm),
            child: Opacity(
              opacity: 0.78,
              child: UpcomingMeetingCard(
                title: event['title']?.toString() ?? '',
                timeLabel: timeLabel,
                onTap: () => _openEventLink(link),
              ),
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

  // ===== PEOPLE LENS =====

  Widget _buildPeopleBody(BuildContext context) {
    final colors = context.colors;

    return Obx(() {
      if (controller.isLoading.value && controller.previous.isEmpty) {
        return const AppSkeletonList(itemCount: 4, itemHeight: 76);
      }
      final groups = controller.peopleGroups;
      if (groups.isEmpty) {
        return Center(
          child: AppScrollView(
            padding: EdgeInsets.all(Design.spacing.screenPadding),
            child: AppEmptyState(
              icon: Design.icons.person,
              title: AppLocales.home.noPeopleTitle.tr,
              subtitle: AppLocales.home.noPeopleSub.tr,
            ),
          ),
        );
      }

      final now = DateTime.now();
      return RefreshIndicator(
        onRefresh: controller.load,
        color: colors.primary,
        child: ShadowSafeScrollClip(
          child: ListView.separated(
            clipBehavior: Clip.none,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              Design.spacing.sm,
              Design.spacing.screenPadding,
              Design.spacing.xxl + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: groups.length,
            separatorBuilder: (_, _) => SizedBox(height: Design.spacing.md),
            itemBuilder: (context, index) {
              final group = groups[index];
              final expanded =
                  controller.expandedPerson.value == group.normalizedKey;
              final countLabel = group.meetings.length == 1
                  ? AppLocales.home.meetingsWithOne.tr
                  : AppLocales.home.meetingsWithCount.trParams({
                      'count': '${group.meetings.length}',
                    });
              final lastMetLabel = group.lastMetAt != null
                  ? meetingDateLabel(group.lastMetAt!, now)
                  : '';

              return AppNeumoSurface(
                radius: Design.spacing.radiusLarge,
                padding: EdgeInsets.all(Design.spacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(
                        Design.spacing.radiusMedium,
                      ),
                      onTap: () =>
                          controller.togglePersonExpanded(group.normalizedKey),
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: Design.spacing.xs),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors.neumoTinted,
                                border: Border.all(
                                  color: colors.primary.withValues(alpha: 0.25),
                                ),
                              ),
                              child: ClipOval(
                                child: group.avatarUrl != null &&
                                        group.avatarUrl!.isNotEmpty
                                    ? Image.network(
                                        group.avatarUrl!,
                                        width: 44,
                                        height: 44,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Center(
                                          child: Text(
                                            group.name.isNotEmpty
                                                ? group.name[0].toUpperCase()
                                                : '?',
                                            style: context.typo.labelLarge.copyWith(
                                              color: colors.primary,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      )
                                    : Center(
                                        child: Text(
                                          group.name.isNotEmpty
                                              ? group.name[0].toUpperCase()
                                              : '?',
                                          style: context.typo.labelLarge.copyWith(
                                            color: colors.primary,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            SizedBox(width: Design.spacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          group.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: context.typo.bodyMedium
                                              .copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      if (group.isAtomicUser) ...[
                                        const SizedBox(width: 5),
                                        Tooltip(
                                          message:
                                              AppLocales.atom.atomicUserBadge.tr,
                                          child: Icon(
                                            Design.icons.checkCircle,
                                            size: 14,
                                            color: colors.primary,
                                          ),
                                        ),
                                      ],
                                      if (group.hasVoiceProfile) ...[
                                        const SizedBox(width: 4),
                                        Tooltip(
                                          message:
                                              AppLocales.atom.voiceMatched.tr,
                                          child: Icon(
                                            Design.icons.audioWave,
                                            size: 14,
                                            color: colors.primary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (group.email != null &&
                                      group.email!.isNotEmpty) ...[
                                    const SizedBox(height: 1),
                                    Text(
                                      group.email!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.typo.caption.copyWith(
                                        color: colors.textMuted,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 2),
                                  Text(
                                    lastMetLabel.isNotEmpty
                                        ? '$countLabel · $lastMetLabel'
                                        : countLabel,
                                    style: context.typo.caption.copyWith(
                                      color: colors.textSecondary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AppNeumoPressable(
                              onTap: () {
                                if (!requireOnline()) return;
                                final contactKey =
                                    (group.email ?? group.name)
                                        .trim()
                                        .toLowerCase();
                                AppRoutes.toAi(
                                  mode: 'ask',
                                  profileKey: 'one_on_one',
                                  topicKey: 'contact:$contactKey',
                                  contactName: group.name,
                                  roomTitle: group.name,
                                  initialPrompt: AppLocales
                                      .ai
                                      .recapPersonPrompt
                                      .trParams({'name': group.name}),
                                  autoSend: true,
                                );
                              },
                              soft: true,
                              height: 40,
                              radius: 999,
                              color: colors.neumoTinted,
                              padding: EdgeInsets.symmetric(
                                horizontal: Design.spacing.md,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Design.icons.sparkles,
                                    size: 14,
                                    color: colors.primary,
                                  ),
                                  SizedBox(width: Design.spacing.xs),
                                  Text(
                                    AppLocales.home.recapWithAi.tr,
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
                      ),
                    ),
                    if (expanded) ...[
                      Divider(
                        height: Design.spacing.md,
                        color: colors.border.withValues(alpha: 0.4),
                      ),
                      for (final atom in group.meetings) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(
                            Design.spacing.radiusSmall,
                          ),
                          onTap: () => AppRoutes.toAtomDetail(atomId: atom.id),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: Design.spacing.sm,
                              horizontal: Design.spacing.xs,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  atomSourceIcon(atom.source),
                                  size: 14,
                                  color: colors.textMuted,
                                ),
                                SizedBox(width: Design.spacing.sm),
                                Expanded(
                                  child: Text(
                                    atom.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.typo.bodySmall.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Design.icons.rightArrow,
                                  size: 14,
                                  color: colors.textMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      );
    });
  }

  // ===== REMINDERS LENS =====

  Widget _buildRemindersBody(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.screenPadding,
          ),
          child: Obx(
            () => AppTabBar<bool>(
              value: controller.showCompletedReminders.value,
              onChanged: (val) => controller.showCompletedReminders.value = val,
              items: [
                AppTabItem(
                  value: false,
                  label: AppLocales.home.remindersActive.tr,
                  badgeCount: controller.activeRemindersCount,
                ),
                AppTabItem(
                  value: true,
                  label: AppLocales.home.remindersCompleted.tr,
                  badgeCount: controller.completedRemindersCount,
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: Design.spacing.sm),
        Expanded(
          child: Obx(() {
            if (controller.isLoadingReminders.value &&
                controller.reminders.isEmpty) {
              return const AppSkeletonList(itemCount: 4, itemHeight: 72);
            }

            final items = controller.visibleReminders;
            if (items.isEmpty) {
              return Center(
                child: AppScrollView(
                  padding: EdgeInsets.all(Design.spacing.screenPadding),
                  child: AppEmptyState(
                    icon: Design.icons.bellActive,
                    title: AppLocales.home.noRemindersTitle.tr,
                    subtitle: AppLocales.home.noRemindersSub.tr,
                  ),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: controller.loadReminders,
              color: colors.primary,
              child: ShadowSafeScrollClip(
                child: ListView.separated(
                  clipBehavior: Clip.none,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    Design.spacing.screenPadding,
                    Design.spacing.sm,
                    Design.spacing.screenPadding,
                    Design.spacing.xxl + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => SizedBox(height: Design.spacing.sm),
                  itemBuilder: (context, index) =>
                      _buildReminderCard(context, items[index]),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildReminderCard(BuildContext context, Map<String, dynamic> item) {
    final colors = context.colors;
    final id = item[ApiKeys.id]?.toString() ?? '';
    final atomId = item[AtomKeys.atomId]?.toString() ?? '';
    final atomTitle = item[AtomKeys.atomTitle]?.toString() ?? '';
    final title = item[AtomKeys.title]?.toString() ?? '';
    final completed = item[AtomKeys.completed] == true;
    final dueLocal = AppDateTime.fromUtc(item[AtomKeys.dueAt]);
    final isOverdue =
        !completed && dueLocal != null && dueLocal.isBefore(DateTime.now());
    final whenLabel = dueLocal != null
        ? _formatLocalReminderTime(context, dueLocal)
        : AppLocales.home.noDueTime.tr;

    return AppNeumoSurface(
      radius: Design.spacing.radiusLarge,
      padding: EdgeInsets.all(Design.spacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: id.isEmpty || atomId.isEmpty
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    controller.toggleReminder(atomId, id, !completed);
                  },
            borderRadius: BorderRadius.circular(Design.spacing.radiusSmall),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: completed ? colors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: completed ? colors.primary : colors.textMuted,
                      width: 1.6,
                    ),
                  ),
                  child: completed
                      ? Icon(
                          Design.icons.listCheck,
                          size: 14,
                          color: colors.onPrimary,
                        )
                      : null,
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.typo.bodyMedium.copyWith(
                    color: completed ? colors.textMuted : colors.textPrimary,
                    fontWeight: FontWeight.w600,
                    decoration: completed ? TextDecoration.lineThrough : null,
                  ),
                ),
                SizedBox(height: Design.spacing.xs),
                Wrap(
                  spacing: Design.spacing.xs,
                  runSpacing: Design.spacing.xs,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: Design.spacing.sm,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: (isOverdue ? colors.error : colors.primary)
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Design.icons.clock,
                            size: 12,
                            color: isOverdue ? colors.error : colors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isOverdue
                                ? '${AppLocales.home.overdue.tr} · $whenLabel'
                                : whenLabel,
                            style: context.typo.caption.copyWith(
                              color: isOverdue
                                  ? colors.error
                                  : colors.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (atomTitle.isNotEmpty && atomId.isNotEmpty)
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => AppRoutes.toAtomDetail(atomId: atomId),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: Design.spacing.sm,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: colors.border.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Design.icons.mic,
                                size: 12,
                                color: colors.textMuted,
                              ),
                              const SizedBox(width: 4),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 160),
                                child: Text(
                                  atomTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.typo.caption.copyWith(
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (!completed)
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: id.isEmpty || atomId.isEmpty
                  ? null
                  : () => _openEditReminderSheet(context, item),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  Design.icons.edit,
                  size: Design.spacing.iconSmall,
                  color: colors.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openEditReminderSheet(
    BuildContext context,
    Map<String, dynamic> item,
  ) async {
    if (item[AtomKeys.completed] == true) return;
    final id = item[ApiKeys.id]?.toString() ?? '';
    final atomId = item[AtomKeys.atomId]?.toString() ?? '';
    if (id.isEmpty || atomId.isEmpty) return;

    await AppBottomSheet.show<void>(
      avoidKeyboard: true,
      maxHeightFraction: 0.72,
      scrollable: true,
      physics: const ClampingScrollPhysics(),
      child: EditReminderSheet(
        initialTitle: item[AtomKeys.title]?.toString() ?? '',
        initialDueLocal: AppDateTime.fromUtc(item[AtomKeys.dueAt]),
        onSave: (title, dueLocal) => controller.editReminder(
          atomId: atomId,
          reminderId: id,
          title: title,
          dueAtLocal: dueLocal,
        ),
        onDismiss: () => controller.dismissReminder(atomId, id),
      ),
    );
  }

  String _formatLocalReminderTime(BuildContext context, DateTime local) {
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month · ${AppDateTime.formatLocalTime(local, context: context)}';
  }

  // ===== Shared helpers =====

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

class _CompactIconBtn extends StatelessWidget {
  const _CompactIconBtn({
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        width: 36,
        height: 36,
        child: Icon(
          icon,
          size: 16,
          color: context.colors.textSecondary,
        ),
      ),
    );
    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

class _FilterPillOption extends StatelessWidget {
  const _FilterPillOption({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: Design.timers.short,
        curve: Curves.easeOutCubic,
        height: 28,
        padding: EdgeInsets.symmetric(horizontal: Design.spacing.sm),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: active ? colors.neumoTinted : Colors.transparent,
          boxShadow: active ? colors.neumoShadowSoft : null,
        ),
        child: Text(
          label,
          style: context.typo.caption.copyWith(
            color: active ? colors.primary : colors.textSecondary,
            fontWeight: active ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
