// lib/design/components/app_date_picker_sheet.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';

/// Opens a unified neumorphic date picker sheet across both iOS and Android,
/// matching the active light or dark theme and sibling [AppTimePickerSheet].
Future<DateTime?> showAppDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  return Get.bottomSheet<DateTime>(
    _AppDatePickerSheet(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    ),
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
  );
}

class _AppDatePickerSheet extends StatefulWidget {
  const _AppDatePickerSheet({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_AppDatePickerSheet> createState() => _AppDatePickerSheetState();
}

class _AppDatePickerSheetState extends State<_AppDatePickerSheet> {
  static const List<String> _shortMonths = [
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

  static const List<String> _fullMonths = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _weekdays = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  late DateTime _firstDay;
  late DateTime _lastDay;
  late DateTime _selectedDate;
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    _firstDay = _dateOnly(widget.firstDate);
    _lastDay = _dateOnly(widget.lastDate);
    if (_lastDay.isBefore(_firstDay)) {
      _lastDay = _firstDay;
    }
    _selectedDate = _clampDate(_dateOnly(widget.initialDate));
    _visibleMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _clampDate(DateTime d) {
    if (d.isBefore(_firstDay)) return _firstDay;
    if (d.isAfter(_lastDay)) return _lastDay;
    return d;
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _inRange(DateTime day) =>
      !day.isBefore(_firstDay) && !day.isAfter(_lastDay);

  bool get _canGoPrevMonth {
    final prev = DateTime(_visibleMonth.year, _visibleMonth.month - 1, 1);
    final minMonth = DateTime(_firstDay.year, _firstDay.month, 1);
    return !prev.isBefore(minMonth);
  }

  bool get _canGoNextMonth {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 1);
    final maxMonth = DateTime(_lastDay.year, _lastDay.month, 1);
    return !next.isAfter(maxMonth);
  }

  void _stepMonth(int delta) {
    final target = DateTime(_visibleMonth.year, _visibleMonth.month + delta, 1);
    final minMonth = DateTime(_firstDay.year, _firstDay.month, 1);
    final maxMonth = DateTime(_lastDay.year, _lastDay.month, 1);
    if (target.isBefore(minMonth) || target.isAfter(maxMonth)) return;
    HapticFeedback.selectionClick();
    setState(() => _visibleMonth = target);
  }

  String _formatHeaderDate(DateTime d) =>
      '${_shortMonths[d.month - 1]} ${d.day}, ${d.year}';

  String _formatMonthTitle(DateTime m) =>
      '${_fullMonths[m.month - 1]} ${m.year}';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final today = _dateOnly(DateTime.now());
    final daysInMonth = DateUtils.getDaysInMonth(
      _visibleMonth.year,
      _visibleMonth.month,
    );
    // DateTime.weekday: Monday=1..Sunday=7 -> Sunday-first column offset 0..6
    final leadingEmpty = _visibleMonth.weekday % 7;
    final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;
    final rowCount = totalCells ~/ 7;

    return AppBottomSheet(
      padding: EdgeInsets.fromLTRB(
        Design.spacing.lg,
        Design.spacing.xs,
        Design.spacing.lg,
        Design.spacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppButton(
                type: EButtonType.text,
                color: colors.textSecondary,
                text: AppLocales.common.cancel.tr,
                onPressed: () => Get.back<DateTime>(),
              ),
              Expanded(
                child: Text(
                  _formatHeaderDate(_selectedDate),
                  textAlign: TextAlign.center,
                  style: typo.headline4.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              AppButton(
                type: EButtonType.text,
                color: colors.primary,
                text: AppLocales.permission.done.tr,
                onPressed: () => Get.back<DateTime>(result: _selectedDate),
              ),
            ],
          ),
          SizedBox(height: Design.spacing.xs),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: Design.spacing.xs),
            child: Row(
              children: [
                AppNeumoPressable(
                  onTap: _canGoPrevMonth ? () => _stepMonth(-1) : null,
                  circle: true,
                  soft: true,
                  width: 38,
                  height: 38,
                  padding: EdgeInsets.zero,
                  child: Icon(
                    Design.icons.leftArrow,
                    size: 18,
                    color: _canGoPrevMonth
                        ? colors.textPrimary
                        : colors.textMuted.withValues(alpha: 0.4),
                  ),
                ),
                Expanded(
                  child: Text(
                    _formatMonthTitle(_visibleMonth),
                    textAlign: TextAlign.center,
                    style: typo.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                AppNeumoPressable(
                  onTap: _canGoNextMonth ? () => _stepMonth(1) : null,
                  circle: true,
                  soft: true,
                  width: 38,
                  height: 38,
                  padding: EdgeInsets.zero,
                  child: Icon(
                    Design.icons.rightArrow,
                    size: 18,
                    color: _canGoNextMonth
                        ? colors.textPrimary
                        : colors.textMuted.withValues(alpha: 0.4),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: Design.spacing.sm),
          AppNeumoSurface(
            depth: ENeumoDepth.inset,
            radius: Design.spacing.radiusLarge,
            padding: EdgeInsets.all(Design.spacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    for (final label in _weekdays)
                      Expanded(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Text(
                              label,
                              style: typo.caption.copyWith(
                                color: colors.textMuted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                for (var row = 0; row < rowCount; row++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        for (var col = 0; col < 7; col++)
                          Expanded(
                            child: _buildDayCell(
                              context,
                              cellIndex: row * 7 + col,
                              leadingEmpty: leadingEmpty,
                              daysInMonth: daysInMonth,
                              today: today,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayCell(
    BuildContext context, {
    required int cellIndex,
    required int leadingEmpty,
    required int daysInMonth,
    required DateTime today,
  }) {
    final dayNum = cellIndex - leadingEmpty + 1;
    if (dayNum < 1 || dayNum > daysInMonth) {
      return const SizedBox(height: 40);
    }

    final colors = context.colors;
    final typo = context.typo;
    final day = DateTime(_visibleMonth.year, _visibleMonth.month, dayNum);
    final enabled = _inRange(day);
    final isSelected = _isSameDay(day, _selectedDate);
    final isToday = _isSameDay(day, today);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled
          ? () {
              HapticFeedback.selectionClick();
              setState(() => _selectedDate = day);
            }
          : null,
      child: SizedBox(
        height: 40,
        child: Center(
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: isSelected ? colors.neumoPrimaryGradient() : null,
              boxShadow: isSelected ? colors.neumoPrimaryShadowSoft : null,
              border: !isSelected && isToday
                  ? Border.all(
                      color: colors.primary.withValues(alpha: 0.45),
                      width: 1.5,
                    )
                  : null,
            ),
            child: Text(
              '$dayNum',
              style: typo.labelMedium.copyWith(
                color: isSelected
                    ? colors.onPrimary
                    : !enabled
                    ? colors.textMuted.withValues(alpha: 0.35)
                    : isToday
                    ? colors.primary
                    : colors.textPrimary,
                fontWeight: isSelected || isToday
                    ? FontWeight.w700
                    : FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
