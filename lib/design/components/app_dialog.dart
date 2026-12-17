// lib/design/components/app_dialog.dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import '../design.dart';

class AppDialog {
  AppDialog._();

  static bool get isIOS =>
      GetPlatform.isIOS || defaultTargetPlatform == TargetPlatform.iOS;

  static Future<void> error({
    required BuildContext context,
    required String title,
    required String message,
  }) {
    final colors = context.colors;
    return _show(
      context: context,
      title: title,
      message: message,
      background: Color.alphaBlend(
        Design.colors.error.withValues(alpha: colors.isDark ? 0.16 : 0.10),
        colors.neumo,
      ),
      foreground: Design.colors.error,
      icon: Design.icons.error,
    );
  }

  static Future<void> success({
    required BuildContext context,
    required String title,
    required String message,
  }) {
    final colors = context.colors;
    return _show(
      context: context,
      title: title,
      message: message,
      background: Color.alphaBlend(
        Design.colors.success.withValues(alpha: colors.isDark ? 0.16 : 0.10),
        colors.neumo,
      ),
      foreground: Design.colors.success,
      icon: Design.icons.check,
    );
  }

  static Future<void> warning({
    required BuildContext context,
    required String title,
    required String message,
  }) {
    final colors = context.colors;
    return _show(
      context: context,
      title: title,
      message: message,
      background: Color.alphaBlend(
        Design.colors.warning.withValues(alpha: colors.isDark ? 0.16 : 0.10),
        colors.neumo,
      ),
      foreground: Design.colors.warning,
      icon: Design.icons.warning,
    );
  }

  static Future<void> info({
    required BuildContext context,
    required String title,
    required String message,
  }) {
    final colors = context.colors;
    return _show(
      context: context,
      title: title,
      message: message,
      background: Color.alphaBlend(
        colors.primary.withValues(alpha: colors.isDark ? 0.16 : 0.10),
        colors.neumo,
      ),
      foreground: colors.primary,
      icon: Design.icons.info,
    );
  }

  static Future<void> _show({
    required BuildContext context,
    required String title,
    required String message,
    required Color background,
    required Color foreground,
    required IconData icon,
  }) {
    final okLabel = Get.translations.isNotEmpty
        ? AppLocales.common.ok.tr
        : 'OK';
    return _showOsDialog<void>(
      context: context,
      backgroundColor: background,
      title: Row(
        children: [
          Icon(icon, color: foreground),
          SizedBox(width: Design.spacing.md),
          Expanded(
            child: Text(
              title,
              style: context.typo.headline4.copyWith(color: foreground),
            ),
          ),
        ],
      ),
      content: Text(
        message,
        style: context.typo.bodyMedium.copyWith(color: context.colors.textPrimary),
      ),
      actions: [
        AppButton(type: EButtonType.text, onPressed: Get.back, text: okLabel),
      ],
    );
  }

  /// Soft-UI text input prompt dialog that owns and disposes its controller.
  static Future<String?> prompt({
    required BuildContext context,
    required String title,
    required String hint,
    required String confirmLabel,
    String initialValue = '',
    TextCapitalization textCapitalization = TextCapitalization.sentences,
  }) async {
    if (Get.translations.isEmpty) {
      Get.addTranslations(AppTranslations().keys);
    }
    return Get.dialog<String>(
      _PromptDialog(
        title: title,
        hint: hint,
        confirmLabel: confirmLabel,
        initialValue: initialValue,
        textCapitalization: textCapitalization,
      ),
    );
  }

  /// Optional update prompt with 'Later' and 'Update' actions.
  /// Mandatory updates are handled by the sovereign full-screen SplashPage view.
  static Future<void> update({
    required BuildContext context,
    required String title,
    required String message,
    required VoidCallback onUpdate,
  }) {
    if (Get.translations.isEmpty) {
      Get.addTranslations(AppTranslations().keys);
    }
    final laterLabel = AppLocales.update.later.tr;
    final updateLabel = AppLocales.update.update.tr;
    final prompt = AppLocales.update.prompt.tr;
    final contentAlign = isIOS ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final content = Padding(
      padding: Design.spacing.paddingOnly(t: Design.spacing.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: contentAlign,
        children: [
          Text(message, style: context.typo.bodyMedium),
          Padding(
            padding: Design.spacing.paddingOnly(t: Design.spacing.lg),
            child: Text(prompt, style: context.typo.bodyMedium),
          ),
        ],
      ),
    );

    final Widget dialog;
    if (isIOS) {
      dialog = CupertinoAlertDialog(
        title: Text(title, style: context.typo.headline4),
        content: content,
        actions: [
          CupertinoDialogAction(
            onPressed: Get.back,
            child: Text(laterLabel),
          ),
          CupertinoDialogAction(
            onPressed: onUpdate,
            isDefaultAction: true,
            child: Text(updateLabel),
          ),
        ],
      );
    } else {
      dialog = AlertDialog(
        backgroundColor: context.colors.neumo,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Design.spacing.radiusLarge),
        ),
        title: Text(
          title,
          style: context.typo.headline4.copyWith(
            color: context.colors.textPrimary,
          ),
        ),
        content: content,
        actions: [
          AppButton(
            type: EButtonType.text,
            onPressed: Get.back,
            text: laterLabel,
          ),
          AppButton(
            type: EButtonType.text,
            onPressed: onUpdate,
            text: updateLabel,
          ),
        ],
      );
    }

    return Get.dialog<void>(
      dialog,
      barrierDismissible: true,
    );
  }

  static Future<bool> confirm({
    required BuildContext context,
    required String title,
    required String message,
    String? confirmLabel,
    String? cancelLabel,
    Color? confirmColor,
    Color? cancelColor,
    bool destructive = false,
  }) async {
    if (Get.translations.isEmpty) {
      Get.addTranslations(AppTranslations().keys);
    }
    final label = confirmLabel ?? AppLocales.setting.confirmDelete.tr;
    final cancelText = cancelLabel ?? AppLocales.common.cancel.tr;
    // The primary action reads as the app's green (Atomic Green) unless the
    // caller asked for a destructive confirm - red is reserved for
    // destructive/dangerous actions, never for ordinary actions like
    // "Enable" or "Open Settings".
    final actionColor = destructive
        ? (confirmColor ?? context.colors.error)
        : (confirmColor ?? context.colors.primary);
    if (isIOS) {
      final result = await Get.dialog<bool>(
        CupertinoAlertDialog(
          title: Text(title, style: context.typo.headline4),
          content: Padding(
            padding: EdgeInsets.only(top: Design.spacing.xs),
            child: Text(message, style: context.typo.bodyMedium),
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () {
                AppSnackbar.dismiss();
                Get.back(result: false);
              },
              isDefaultAction: true,
              child: Text(
                cancelText,
                style: cancelColor == null
                    ? null
                    : TextStyle(color: cancelColor),
              ),
            ),
            CupertinoDialogAction(
              onPressed: () {
                AppSnackbar.dismiss();
                Get.back(result: true);
              },
              isDestructiveAction: destructive,
              child: Text(
                label,
                style: destructive && confirmColor == null
                    ? null
                    : TextStyle(color: actionColor),
              ),
            ),
          ],
        ),
      );
      return result ?? false;
    }
    final result = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: context.colors.neumo,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Design.spacing.radiusLarge),
        ),
        title: Text(
          title,
          style: context.typo.headline4.copyWith(
            color: context.colors.textPrimary,
          ),
        ),
        content: Text(
          message,
          style: context.typo.bodyMedium.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        actions: [
          AppButton(
            type: EButtonType.text,
            onPressed: () {
              AppSnackbar.dismiss();
              Get.back(result: false);
            },
            text: cancelText,
            color: cancelColor,
          ),
          AppButton(
            type: EButtonType.text,
            onPressed: () {
              AppSnackbar.dismiss();
              Get.back(result: true);
            },
            text: label,
            color: actionColor,
          ),
        ],
      ),
    );
    return result ?? false;
  }

  static Future<bool> exit(BuildContext context) async {
    if (Get.translations.isEmpty) {
      Get.addTranslations(AppTranslations().keys);
    }
    if (isIOS) {
      final result = await Get.dialog<bool>(
        CupertinoAlertDialog(
          title: Text(
            AppLocales.common.exitTitle.tr,
            style: context.typo.headline4,
          ),
          content: Padding(
            padding: EdgeInsets.only(top: Design.spacing.xs),
            child: Text(
              AppLocales.common.exitConfirm.tr,
              style: context.typo.bodyMedium,
            ),
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () {
                AppSnackbar.dismiss();
                Get.back(result: false);
              },
              isDefaultAction: true,
              child: Text(AppLocales.common.cancel.tr),
            ),
            CupertinoDialogAction(
              onPressed: () {
                AppSnackbar.dismiss();
                Get.back(result: true);
              },
              isDestructiveAction: true,
              child: Text(AppLocales.common.exit.tr),
            ),
          ],
        ),
      );
      return result ?? false;
    }
    final result = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: context.colors.neumo,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Design.spacing.radiusLarge),
        ),
        title: Text(
          AppLocales.common.exitTitle.tr,
          style: context.typo.headline4.copyWith(
            color: context.colors.textPrimary,
          ),
        ),
        content: Text(
          AppLocales.common.exitConfirm.tr,
          style: context.typo.bodyMedium.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        actions: [
          AppButton(
            type: EButtonType.text,
            onPressed: () {
              AppSnackbar.dismiss();
              Get.back(result: false);
            },
            text: AppLocales.common.cancel.tr,
            color: context.colors.textSecondary,
          ),
          AppButton(
            type: EButtonType.text,
            onPressed: () {
              AppSnackbar.dismiss();
              Get.back(result: true);
            },
            text: AppLocales.common.exit.tr,
            color: context.colors.error,
          ),
        ],
      ),
    );
    return result ?? false;
  }

  static Future<T?> _showOsDialog<T>({
    required BuildContext context,
    required Widget title,
    required Widget content,
    required List<AppButton> actions,
    Color? backgroundColor,
  }) {
    if (isIOS) {
      return Get.dialog<T>(
        CupertinoAlertDialog(
          title: title,
          content: content,
          actions: actions.map((action) {
            return CupertinoDialogAction(
              onPressed: action.onPressed ?? () => Get.back(),
              isDestructiveAction: action.color == Design.colors.error,
              child: Text(action.text ?? ''),
            );
          }).toList(),
        ),
      );
    }
    return Get.dialog<T>(
      AlertDialog(
        backgroundColor: backgroundColor ?? context.colors.neumo,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Design.spacing.radiusLarge),
        ),
        title: title,
        content: content,
        actions: actions,
      ),
    );
  }
}

class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.title,
    required this.hint,
    required this.confirmLabel,
    required this.initialValue,
    required this.textCapitalization,
  });

  final String title;
  final String hint;
  final String confirmLabel;
  final String initialValue;
  final TextCapitalization textCapitalization;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit([String? override]) {
    AppSnackbar.dismiss();
    Get.back(result: (override ?? _controller.text).trim());
  }

  @override
  Widget build(BuildContext context) {
    final cancelLabel = Get.translations.isNotEmpty
        ? AppLocales.common.cancel.tr
        : 'Cancel';

    if (AppDialog.isIOS) {
      return CupertinoAlertDialog(
        title: Text(
          widget.title,
          style: context.typo.headline4,
        ),
        content: Padding(
          padding: EdgeInsets.only(top: Design.spacing.md),
          child: CupertinoTextField(
            controller: _controller,
            placeholder: widget.hint,
            autofocus: true,
            minLines: 1,
            maxLines: 3,
            keyboardType: TextInputType.multiline,
            textCapitalization: widget.textCapitalization,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () {
              AppSnackbar.dismiss();
              Get.back();
            },
            child: Text(cancelLabel),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => _submit(),
            child: Text(widget.confirmLabel),
          ),
        ],
      );
    }

    return AlertDialog(
      backgroundColor: context.colors.neumo,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Design.spacing.radiusXLarge),
      ),
      title: Text(
        widget.title,
        style: context.typo.headline4.copyWith(
          fontWeight: FontWeight.w700,
          color: context.colors.textPrimary,
        ),
      ),
      content: AppInputField(
        controller: _controller,
        hint: widget.hint,
        autoFocus: true,
        minLines: 1,
        maxLines: 3,
        keyboardType: TextInputType.multiline,
        textCapitalization: widget.textCapitalization,
        textInputAction: TextInputAction.done,
        onSubmitted: () => _submit(),
      ),
      actions: [
        AppButton(
          type: EButtonType.text,
          onPressed: () {
            AppSnackbar.dismiss();
            Get.back();
          },
          text: cancelLabel,
          color: context.colors.textSecondary,
        ),
        AppButton(
          type: EButtonType.text,
          onPressed: () => _submit(),
          text: widget.confirmLabel,
          color: context.colors.primary,
        ),
      ],
    );
  }
}
