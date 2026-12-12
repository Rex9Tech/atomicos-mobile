// lib/design/components/app_input_field.dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';

class AppInputField extends StatelessWidget {
  const AppInputField({
    super.key,
    this.label,
    required this.hint,
    this.onChanged,
    this.error,
    this.helper,
    this.controller,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction,
    this.textAlignVertical,
    this.readOnly = false,
    this.prefixIcon,
    this.suffixIcon,
    this.focusNode,
    this.autoFocus = false,
    this.maxLines = 1,
    this.minLines = 1,
    this.enabled = true,
    this.textCapitalization = TextCapitalization.none,
    this.onSubmitted,
    this.onCtrlEnter,
  });

  final String? label;
  final String hint;
  final Function(String)? onChanged;
  final String? error;
  final String? helper;
  final TextEditingController? controller;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final TextAlignVertical? textAlignVertical;
  final bool readOnly;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final FocusNode? focusNode;
  final bool autoFocus;
  final int maxLines;
  final int? minLines;
  final bool enabled;
  final TextCapitalization textCapitalization;
  final VoidCallback? onSubmitted;
  final VoidCallback? onCtrlEnter;

  static bool get isIOS => GetPlatform.isIOS;

  void _handleCtrlEnter(BuildContext context) {
    if (onCtrlEnter != null) {
      onCtrlEnter!();
    } else if (onSubmitted != null) {
      onSubmitted!();
    } else {
      FocusScope.of(context).nextFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Helper/error sit below the neumo shell - not inside the inset surface.
    final field = _NeumoFieldShell(
      focusNode: focusNode,
      hasError: error != null,
        child: osTextField(
          context: context,
          controller: controller,
          focusNode: focusNode,
          autofocus: autoFocus,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          textAlignVertical: textAlignVertical,
          readOnly: readOnly,
          onChanged: onChanged,
          maxLines: maxLines,
          minLines: minLines,
          enabled: enabled,
          textCapitalization: textCapitalization,
          hint: hint,
          prefixIcon: prefixIcon,
          suffixIcon: suffixIcon,
          onSubmitted: onSubmitted != null ? (_) => onSubmitted!() : null,
        ),
    );

    final supporting = error != null
        ? Text(
            error!,
            style: Design.typo.caption.copyWith(color: theme.colorScheme.error),
          )
        : (helper != null
            ? Text(
                helper!,
                style: Design.typo.caption.copyWith(
                  color: theme.colorScheme.onSurfaceVariant
                      .withValues(alpha: 0.7),
                ),
              )
            : null);

    final inputBlock = supporting == null
        ? field
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              field,
              SizedBox(height: Design.spacing.xs),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: Design.spacing.xs),
                child: supporting,
              ),
            ],
          );

    final content = (label != null && label!.isNotEmpty)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label!, style: context.typo.labelMedium),
              SizedBox(height: Design.spacing.xs),
              inputBlock,
            ],
          )
        : inputBlock;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter, control: true): () =>
            _handleCtrlEnter(context),
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): () =>
            _handleCtrlEnter(context),
      },
      child: content,
    );
  }

  /// Platform text field only - helper/error are rendered by [build] outside
  /// the neumo shell.
  static Widget osTextField({
    BuildContext? context,
    TextEditingController? controller,
    FocusNode? focusNode,
    bool autofocus = false,
    bool obscureText = false,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    TextAlignVertical? textAlignVertical,
    bool readOnly = false,
    ValueChanged<String>? onChanged,
    int maxLines = 1,
    int? minLines,
    bool enabled = true,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? hint,
    Widget? prefixIcon,
    Widget? suffixIcon,
    ValueChanged<String>? onSubmitted,
  }) {
    final theme = context != null ? Theme.of(context) : Get.theme;
    if (isIOS) {
      return CupertinoTextField(
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        obscureText: obscureText,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        textAlignVertical: textAlignVertical,
        scrollPadding: const EdgeInsets.only(bottom: 120),
        readOnly: readOnly,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        maxLines: maxLines,
        minLines: minLines,
        enabled: enabled,
        textCapitalization: textCapitalization,
        placeholder: hint,
        placeholderStyle: Design.typo.helper.copyWith(
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
        ),
        style: Design.typo.bodyMedium.copyWith(
          color: theme.colorScheme.onSurface,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: Design.spacing.inputHorizontal,
          vertical: Design.spacing.inputVertical,
        ),
        prefix: prefixIcon != null
            ? Padding(
                padding: EdgeInsets.only(left: Design.spacing.md),
                child: prefixIcon,
              )
            : null,
        suffix: suffixIcon != null
            ? Padding(
                padding: EdgeInsets.only(right: Design.spacing.md),
                child: suffixIcon,
              )
            : null,
        // Transparent: the neumo shell around the field paints the soft
        // same-tone clay (see _NeumoFieldShell).
        decoration: const BoxDecoration(color: Colors.transparent),
      );
    }
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      obscureText: obscureText,
      readOnly: readOnly,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textAlignVertical: textAlignVertical,
      scrollPadding: const EdgeInsets.only(bottom: 120),
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      maxLines: maxLines,
      minLines: minLines,
      enabled: enabled,
      textCapitalization: textCapitalization,
      decoration: Design.styles.input(
        hint: hint,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
      ),
    );
  }
}

/// Neumo shell for [AppInputField]: same-tone surface + soft dual shadow,
/// with a thin tinted border only while focused or in error - so the field
/// still reads as interactive without a hairline at rest.
class _NeumoFieldShell extends StatefulWidget {
  const _NeumoFieldShell({
    required this.focusNode,
    required this.hasError,
    required this.child,
  });

  final FocusNode? focusNode;
  final bool hasError;
  final Widget child;

  @override
  State<_NeumoFieldShell> createState() => _NeumoFieldShellState();
}

class _NeumoFieldShellState extends State<_NeumoFieldShell> {
  bool _focused = false;
  FocusNode? _attached;

  @override
  void initState() {
    super.initState();
    _attach(widget.focusNode);
  }

  void _attach(FocusNode? node) {
    _attached?.removeListener(_onFocusChange);
    _attached = node;
    _focused = node?.hasFocus ?? false;
    node?.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted) setState(() => _focused = _attached?.hasFocus ?? false);
  }

  @override
  void didUpdateWidget(covariant _NeumoFieldShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      _attach(widget.focusNode);
    }
  }

  @override
  void dispose() {
    _attached?.removeListener(_onFocusChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // Inputs remain recessed wells at rest and carry a soft primary/error ring
    // on top when focused or invalid so depth never abruptly flattens.
    final radius = Design.spacing.radiusMedium;
    final outline = widget.hasError
        ? Border.all(color: colors.error, width: 1.2)
        : (_focused
              ? Border.all(
                  color: colors.primary.withValues(alpha: 0.55),
                  width: 1.3,
                )
              : null);

    return Focus(
      canRequestFocus: false,
      onFocusChange: (hasFocus) {
        if (mounted && _focused != hasFocus) {
          setState(() => _focused = hasFocus);
        }
      },
      child: AnimatedContainer(
        duration: Design.timers.short,
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: outline,
        ),
        child: AppNeumoSurface(
          depth: ENeumoDepth.inset,
          soft: true,
          radius: radius,
          padding: EdgeInsets.zero,
          child: widget.child,
        ),
      ),
    );
  }
}
