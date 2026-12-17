// lib/modules/home/widgets/edit_reminder_sheet.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';

/// Shared bottom sheet to edit a reminder's title, date/time, or dismiss it.
class EditReminderSheet extends StatefulWidget {
  const EditReminderSheet({
    super.key,
    required this.initialTitle,
    this.initialDueLocal,
    required this.onSave,
    this.onDismiss,
  });

  final String initialTitle;
  final DateTime? initialDueLocal;
  final Future<bool> Function(String title, DateTime? dueLocal) onSave;
  final Future<void> Function()? onDismiss;

  @override
  State<EditReminderSheet> createState() => _EditReminderSheetState();
}

class _EditReminderSheetState extends State<EditReminderSheet> {
  late final TextEditingController _titleController;
  DateTime? _dueLocal;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _dueLocal = widget.initialDueLocal;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final base = _dueLocal ?? DateTime.now().add(const Duration(hours: 1));
    final pickedDate = await showAppDatePicker(
      context,
      initialDate: base,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showAppTimePicker(
      context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (pickedTime == null || !mounted) return;
    setState(() {
      _dueLocal = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  String _formatLocal(DateTime time) {
    final day = time.day.toString().padLeft(2, '0');
    final month = time.month.toString().padLeft(2, '0');
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$day/$month/${time.year} · $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppBottomSheet(
      avoidKeyboard: true,
      maxHeightFraction: 0.72,
      padding: EdgeInsets.fromLTRB(
        Design.spacing.lg,
        Design.spacing.sm,
        Design.spacing.lg,
        Design.spacing.md,
      ),
      child: AppScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppLocales.atom.editReminderTitle.tr,
                    style: context.typo.headline3,
                  ),
                ),
                if (widget.onDismiss != null)
                  AppButton(
                    type: EButtonType.icon,
                    icon: Design.icons.delete,
                    color: colors.textMuted,
                    onPressed: _saving
                        ? null
                        : () async {
                            setState(() => _saving = true);
                            await widget.onDismiss!.call();
                            if (mounted) Get.back<void>();
                          },
                  ),
              ],
            ),
            SizedBox(height: Design.spacing.md),
            AppInputField(
              label: AppLocales.atom.reminderTitleLabel.tr,
              hint: AppLocales.atom.reminderTitleLabel.tr,
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
            ),
            SizedBox(height: Design.spacing.md),
            Text(
              AppLocales.atom.reminderTimeLabel.tr,
              style: context.typo.labelMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            SizedBox(height: Design.spacing.xs),
            AppNeumoPressable(
              onTap: _saving ? null : _pickDateTime,
              soft: true,
              height: 52,
              radius: Design.spacing.radiusMedium,
              padding: EdgeInsets.symmetric(
                horizontal: Design.spacing.md,
                vertical: Design.spacing.sm,
              ),
              child: Row(
                children: [
                  Icon(
                    Design.icons.calendar,
                    size: Design.spacing.iconSmall,
                    color: colors.primary,
                  ),
                  SizedBox(width: Design.spacing.sm),
                  Expanded(
                    child: Text(
                      _dueLocal != null
                          ? _formatLocal(_dueLocal!)
                          : AppLocales.calendar.updateDateTime.tr,
                      style: context.typo.bodyMedium.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Icon(
                    Design.icons.edit,
                    size: Design.spacing.iconSmall,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
            SizedBox(height: Design.spacing.lg),
            Row(
              children: [
                AppButton(
                  type: EButtonType.text,
                  color: colors.textSecondary,
                  text: AppLocales.common.cancel.tr,
                  onPressed: _saving ? null : () => Get.back<void>(),
                ),
                const Spacer(),
                AppButton(
                  type: EButtonType.primary,
                  text: AppLocales.common.save.tr,
                  onPressed: _saving
                      ? null
                      : () async {
                          setState(() => _saving = true);
                          final ok = await widget.onSave(
                            _titleController.text,
                            _dueLocal,
                          );
                          if (mounted) {
                            if (ok) {
                              Get.back<void>();
                            } else {
                              setState(() => _saving = false);
                            }
                          }
                        },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
