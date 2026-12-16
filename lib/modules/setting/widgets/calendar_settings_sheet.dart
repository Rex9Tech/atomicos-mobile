// lib/modules/setting/widgets/calendar_settings_sheet.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/modules/agenda/agenda.dart';
import 'package:atomicos_mobile/modules/home/home.dart';
import 'package:atomicos_mobile/modules/setting/setting.dart';
import 'package:atomicos_mobile/services/services.dart';

/// Refreshes every screen and reminder service backed by device calendar sync.
Future<void> refreshCalendarConsumers() async {
  if (Get.isRegistered<SettingController>()) {
    await Get.find<SettingController>().refreshDeviceCalendarStatus();
  }
  if (Get.isRegistered<MeetingReminderService>()) {
    await Get.find<MeetingReminderService>().refresh();
  }
  if (Get.isRegistered<HomeController>()) {
    unawaited(Get.find<HomeController>().refreshUpcomingMeetings());
  }
  final agenda = AgendaController.active ??
      (Get.isRegistered<AgendaController>()
          ? Get.find<AgendaController>()
          : null);
  if (agenda != null && !agenda.isClosed) {
    unawaited(agenda.refreshUpcomingMeetings());
  }
}

/// Runs the account-scoped calendar connect flow:
/// auto-matches the signed-in email when found, or opens [showCalendarSettingsSheet]
/// in pick mode when no device calendar matches so another account's calendar is
/// never exposed implicitly.
Future<bool> connectDeviceCalendarFlow({bool showSuccessSnackbar = true}) async {
  if (!Get.isRegistered<DeviceCalendarService>()) return false;
  final device = Get.find<DeviceCalendarService>();
  final outcome = await device.connectForCurrentUser();

  switch (outcome) {
    case CalendarConnectOutcome.connectedAutoMatched:
      await refreshCalendarConsumers();
      if (showSuccessSnackbar) {
        _showConnectSuccessSnackbar();
      }
      return true;
    case CalendarConnectOutcome.needsCalendarPicker:
      final picked = await showCalendarSettingsSheet(initialPickMode: true);
      if (picked == true) {
        await refreshCalendarConsumers();
        if (showSuccessSnackbar) {
          _showConnectSuccessSnackbar();
        }
        return true;
      }
      await refreshCalendarConsumers();
      return false;
    case CalendarConnectOutcome.permissionDenied:
      await refreshCalendarConsumers();
      AppSnackbar.error(AppLocales.calendar.permissionDenied.tr);
      return false;
    case CalendarConnectOutcome.unsupported:
      return false;
  }
}

/// Disconnects device calendar sync for the current AtomicOS account only.
Future<void> disconnectDeviceCalendarFlow() async {
  if (!Get.isRegistered<DeviceCalendarService>()) return;
  await Get.find<DeviceCalendarService>().disconnectForCurrentUser();
  await refreshCalendarConsumers();
  AppSnackbar.success(AppLocales.calendar.disconnected.tr);
}

void _showConnectSuccessSnackbar() {
  final count = Get.isRegistered<MeetingReminderService>()
      ? Get.find<MeetingReminderService>().armedCount
      : 0;
  AppSnackbar.success(
    count > 0
        ? AppLocales.calendar.connectDone.trParams({'count': '$count'})
        : AppLocales.calendar.connectedSub.tr,
  );
}

/// Opens the Device Calendar settings & calendar picker modal sheet.
/// Returns `true` if the user saved an active calendar selection, `false` if
/// disconnected or dismissed without saving.
Future<bool?> showCalendarSettingsSheet({bool initialPickMode = false}) {
  return Get.bottomSheet<bool>(
    _CalendarSettingsSheet(initialPickMode: initialPickMode),
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
  );
}

class _CalendarSettingsSheet extends StatefulWidget {
  const _CalendarSettingsSheet({required this.initialPickMode});

  final bool initialPickMode;

  @override
  State<_CalendarSettingsSheet> createState() => _CalendarSettingsSheetState();
}

class _CalendarSettingsSheetState extends State<_CalendarSettingsSheet> {
  bool _loading = true;
  bool _saving = false;
  List<DeviceCalendar> _calendars = const [];
  final Set<String> _selectedIds = <String>{};

  @override
  void initState() {
    super.initState();
    _loadCalendars();
  }

  Future<void> _loadCalendars() async {
    if (mounted) {
      setState(() => _loading = true);
    }

    if (!Get.isRegistered<DeviceCalendarService>()) {
      if (mounted) {
        setState(() {
          _calendars = const [];
          _loading = false;
        });
      }
      return;
    }

    final device = Get.find<DeviceCalendarService>();
    final items = await device.allCalendars();
    final saved = device.selectedCalendarIds;
    final availableIds = items.map((c) => c.id).toSet();
    final preselected = device.isAllCalendarsMode
        ? availableIds
        : saved.where(availableIds.contains);

    if (!mounted) return;
    setState(() {
      _calendars = items;
      _selectedIds
        ..clear()
        ..addAll(preselected);
      _loading = false;
    });
  }

  void _toggleCalendar(String id, bool enabled) {
    setState(() {
      if (enabled) {
        _selectedIds.add(id);
      } else {
        _selectedIds.remove(id);
      }
    });
  }

  Future<void> _saveSelection() async {
    if (_selectedIds.isEmpty || _saving) return;
    setState(() => _saving = true);

    try {
      final device = Get.find<DeviceCalendarService>();
      await device.setSelectedCalendarIds(
        _selectedIds.toList(growable: false),
        allCalendarsMode:
            _calendars.isNotEmpty && _selectedIds.length == _calendars.length,
      );
      await refreshCalendarConsumers();
      if (mounted) {
        Get.back(result: true);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _openCalendarApp() async {
    if (!Get.isRegistered<DeviceCalendarService>()) return;
    await Get.find<DeviceCalendarService>().openCalendarApp();
  }

  Future<void> _disconnect() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await disconnectDeviceCalendarFlow();
      if (mounted) {
        Get.back(result: false);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Map<String, List<DeviceCalendar>> _groupByAccount() {
    final grouped = <String, List<DeviceCalendar>>{};
    final fallbackAccount = AppLocales.calendar.deviceAccountFallback.tr;
    for (final cal in _calendars) {
      final key = cal.accountName.trim().isNotEmpty
          ? cal.accountName.trim()
          : fallbackAccount;
      grouped.putIfAbsent(key, () => <DeviceCalendar>[]).add(cal);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final selectedCount = _selectedIds.length;
    final hasCalendars = _calendars.isNotEmpty;

    return AppBottomSheet(
      maxHeightFraction: 0.78,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(
                    Design.spacing.radiusMedium,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Design.icons.calendar,
                  size: Design.spacing.iconMedium,
                  color: colors.primary,
                ),
              ),
              SizedBox(width: Design.spacing.md),
              Expanded(
                child: Text(
                  widget.initialPickMode
                      ? AppLocales.calendar.chooseCalendarsTitle.tr
                      : AppLocales.calendar.manageCalendars.tr,
                  style: typo.headline3,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(
                width: 44,
                height: 44,
                child: IconButton(
                  onPressed: _saving ? null : () => Get.back(result: false),
                  icon: Icon(Design.icons.close, color: colors.textSecondary),
                  tooltip: AppLocales.common.close.tr,
                ),
              ),
            ],
          ),
          SizedBox(height: Design.spacing.xs),
          Text(
            widget.initialPickMode
                ? AppLocales.calendar.chooseCalendarsSubtitle.tr
                : AppLocales.calendar.settingsSubtitle.tr,
            style: typo.bodyMedium.copyWith(color: colors.textSecondary),
          ),
          if (!_loading && hasCalendars) ...[
            SizedBox(height: Design.spacing.md),
            Row(
              children: [
                AppBadge(
                  text: selectedCount == 1
                      ? AppLocales.calendar.syncedSingle.tr
                      : AppLocales.calendar.syncedCount.trParams({
                          'count': '$selectedCount',
                        }),
                  type: selectedCount > 0
                      ? EBadgeVariant.primary
                      : EBadgeVariant.defaultVariant,
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _saving ? null : _loadCalendars,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    padding: EdgeInsets.symmetric(horizontal: Design.spacing.sm),
                  ),
                  icon: Icon(
                    Design.icons.refresh,
                    size: Design.spacing.iconSmall,
                    color: colors.primary,
                  ),
                  label: Text(
                    AppLocales.calendar.reconnect.tr,
                    style: typo.labelLarge.copyWith(color: colors.primary),
                  ),
                ),
              ],
            ),
          ] else
            SizedBox(height: Design.spacing.md),
          Divider(
            height: 1,
            thickness: 1,
            color: colors.border.withValues(alpha: 0.35),
          ),
          if (_loading)
            Padding(
              padding: EdgeInsets.symmetric(vertical: Design.spacing.md),
              child: const AppSkeletonList(itemCount: 3, itemHeight: 56),
            )
          else if (!hasCalendars)
            Padding(
              padding: EdgeInsets.symmetric(vertical: Design.spacing.lg),
              child: AppEmptyState(
                compact: true,
                framed: false,
                icon: Design.icons.calendar,
                title: AppLocales.calendar.syncedCalendarsSection.tr,
                subtitle: AppLocales.calendar.noCalendarsFound.tr,
              ),
            )
          else
            Flexible(
              child: AppScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.symmetric(vertical: Design.spacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _buildAccountGroups(context),
                ),
              ),
            ),
          if (!_loading && hasCalendars && selectedCount == 0)
            Padding(
              padding: EdgeInsets.only(bottom: Design.spacing.sm),
              child: Text(
                AppLocales.calendar.selectAtLeastOne.tr,
                style: typo.bodySmall.copyWith(color: colors.warning),
                textAlign: TextAlign.center,
              ),
            ),
          if (!_loading && hasCalendars) ...[
            AppButton(
              type: EButtonType.primary,
              isExpanded: true,
              text: widget.initialPickMode
                  ? AppLocales.calendar.connectSelected.tr
                  : AppLocales.calendar.saveCalendars.tr,
              onPressed: selectedCount == 0 || _saving ? null : _saveSelection,
            ),
            SizedBox(height: Design.spacing.sm),
          ],
          AppButton(
            type: EButtonType.secondary,
            isExpanded: true,
            icon: Design.icons.openLink,
            text: AppLocales.calendar.openCalendarApp.tr,
            onPressed: _saving ? null : _openCalendarApp,
          ),
          if (!widget.initialPickMode) ...[
            SizedBox(height: Design.spacing.xs),
            Center(
              child: AppButton(
                type: EButtonType.text,
                color: colors.error,
                text: AppLocales.calendar.disconnect.tr,
                onPressed: _saving ? null : _disconnect,
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildAccountGroups(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final grouped = _groupByAccount();
    final entries = grouped.entries.toList(growable: false);
    final widgets = <Widget>[];

    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      if (i > 0) {
        widgets.add(SizedBox(height: Design.spacing.md));
      }
      widgets.add(
        Padding(
          padding: EdgeInsets.only(
            left: Design.spacing.xs,
            bottom: Design.spacing.xs,
          ),
          child: Text(
            entry.key,
            style: typo.labelMedium.copyWith(color: colors.textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
      widgets.add(
        AppCard(
          borderRadius: Design.spacing.radiusLarge,
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var j = 0; j < entry.value.length; j++) ...[
                if (j > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: colors.border.withValues(alpha: 0.25),
                  ),
                _buildCalendarRow(context, entry.value[j]),
              ],
            ],
          ),
        ),
      );
    }

    return widgets;
  }

  Widget _buildCalendarRow(BuildContext context, DeviceCalendar cal) {
    final colors = context.colors;
    final typo = context.typo;
    final isSelected = _selectedIds.contains(cal.id);
    final title = cal.name.trim().isNotEmpty
        ? cal.name.trim()
        : AppLocales.calendar.deviceAccountFallback.tr;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _saving ? null : () => _toggleCalendar(cal.id, !isSelected),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.md,
            vertical: Design.spacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: typo.bodyLarge,
                    ),
                    if (cal.isReadOnly) ...[
                      SizedBox(height: Design.spacing.xs),
                      Text(
                        AppLocales.calendar.readOnlyLabel.tr,
                        style: typo.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: Design.spacing.sm),
              AppToggle(
                value: isSelected,
                onChanged: (next) {
                  if (!_saving) {
                    _toggleCalendar(cal.id, next);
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
