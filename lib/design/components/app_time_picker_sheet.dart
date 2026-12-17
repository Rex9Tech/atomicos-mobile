// lib/design/components/app_time_picker_sheet.dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';

/// Opens a unified iOS-style spinning wheel time picker inside [AppBottomSheet]
/// across both iOS and Android, matching the active light or dark theme.
Future<TimeOfDay?> showAppTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
}) {
  return Get.bottomSheet<TimeOfDay>(
    _AppTimePickerSheet(initialTime: initialTime),
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
  );
}

class _AppTimePickerSheet extends StatefulWidget {
  const _AppTimePickerSheet({required this.initialTime});

  final TimeOfDay initialTime;

  @override
  State<_AppTimePickerSheet> createState() => _AppTimePickerSheetState();
}

class _AppTimePickerSheetState extends State<_AppTimePickerSheet> {
  late DateTime _selectedDateTime;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDateTime = DateTime(
      now.year,
      now.month,
      now.day,
      widget.initialTime.hour,
      widget.initialTime.minute,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
    final selectedTime = TimeOfDay.fromDateTime(_selectedDateTime);
    final formatted = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(selectedTime, alwaysUse24HourFormat: use24h);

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
                onPressed: () => Get.back<TimeOfDay>(),
              ),
              Expanded(
                child: Text(
                  formatted,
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
                onPressed: () => Get.back<TimeOfDay>(result: selectedTime),
              ),
            ],
          ),
          SizedBox(height: Design.spacing.xs),
          AppNeumoSurface(
            depth: ENeumoDepth.inset,
            radius: Design.spacing.radiusLarge,
            padding: EdgeInsets.symmetric(vertical: Design.spacing.xs),
            child: SizedBox(
              height: 216,
              child: CupertinoTheme(
                data: CupertinoThemeData(
                  brightness: Theme.of(context).brightness,
                  textTheme: CupertinoTextThemeData(
                    dateTimePickerTextStyle: typo.headline4.copyWith(
                      color: colors.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.time,
                  initialDateTime: _selectedDateTime,
                  use24hFormat: use24h,
                  onDateTimeChanged: (next) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedDateTime = next);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
