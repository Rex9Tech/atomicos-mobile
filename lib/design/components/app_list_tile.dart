// lib/design/components/app_list_tile.dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../design.dart';

class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.backgroundColor,
    this.isDestructive = false,
    this.contentPadding,
  });

  final Widget leading;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final bool isDestructive;
  final EdgeInsetsGeometry? contentPadding;

  static bool get isIOS => GetPlatform.isIOS;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;

    return osListTile(
      leading: leading,
      title: DefaultTextStyle(
        style: isDestructive
            ? typo.bodyLarge.copyWith(color: colors.error)
            : typo.bodyLarge,
        child: title,
      ),
      subtitle: subtitle != null
          ? DefaultTextStyle(style: typo.bodyMedium, child: subtitle!)
          : null,
      trailing: trailing,
      onTap: onTap,
      // Transparent by default: tiles sit INSIDE neumo cards, so the card's
      // same-tone surface must show through (a surface fill here rendered
      // every settings card near-white - tester report).
      backgroundColor: backgroundColor ?? Colors.transparent,
      contentPadding:
          contentPadding ??
          EdgeInsets.symmetric(
            horizontal: Design.spacing.lg,
            vertical: Design.spacing.sm,
          ),
      isDestructive: isDestructive,
    );
  }

  static Widget osListTile({
    required Widget leading,
    required Widget title,
    Widget? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    Color? backgroundColor,
    EdgeInsetsGeometry? contentPadding,
    bool isDestructive = false,
  }) {
    if (isIOS) {
      return CupertinoListTile(
        leadingSize: 44,
        leading: leading,
        title: title,
        subtitle: subtitle,
        trailing: trailing,
        onTap: onTap,
        backgroundColor: backgroundColor ?? Colors.transparent,
        padding: contentPadding ?? EdgeInsets.zero,
      );
    }
    return Material(
      color: backgroundColor ?? Colors.transparent,
      borderRadius: BorderRadius.circular(Design.spacing.radiusMedium),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: leading,
        title: title,
        subtitle: subtitle,
        trailing: trailing,
        onTap: onTap,
        contentPadding:
            contentPadding ??
            EdgeInsets.symmetric(
              horizontal: Design.spacing.lg,
              vertical: Design.spacing.sm,
            ),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
