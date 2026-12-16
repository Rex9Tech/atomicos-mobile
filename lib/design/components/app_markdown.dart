// lib/design/components/app_markdown.dart
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/routes/app.routes.dart';

/// Shared markdown renderer across AI chat bubbles, atom summaries, and cards.
/// Routes internal entity/deep links through [AppRoutes.handleMarkdownLink].
class AppMarkdown extends StatelessWidget {
  const AppMarkdown({
    super.key,
    required this.data,
    this.compact = false,
    this.showRichBlocks = true,
    this.onTapLink,
  });

  final String data;
  final bool compact;
  final bool showRichBlocks;
  final void Function(String? href)? onTapLink;

  static final RegExp _backtickedMarkdownLink = RegExp(
    r'`(\[[^\]]+\]\([^)]+\))`',
  );
  static final RegExp _wrappedHref = RegExp(
    r'\]\(\s*[`<]([^`>\s]+)[`>]\s*\)',
  );

  /// Normalizes persisted legacy markdown links (backtick-wrapped or
  /// angle-bracketed) so every link renders cleanly as a tappable target.
  static String normalizeLinkMarkup(String input) {
    return input
        .replaceAllMapped(_backtickedMarkdownLink, (m) => m.group(1) ?? '')
        .replaceAllMapped(_wrappedHref, (m) => '](${m.group(1) ?? ''})');
  }

  @override
  Widget build(BuildContext context) {
    final normalizedData = normalizeLinkMarkup(data);
    final colors = context.colors;
    final base = compact
        ? context.typo.bodySmall.copyWith(
            color: colors.textSecondary,
            height: 1.4,
          )
        : context.typo.bodyMedium.copyWith(
            color: colors.textPrimary,
            height: 1.45,
          );
    final linkStyle = base.copyWith(
      color: colors.primary,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: colors.primary.withValues(alpha: 0.45),
    );

    return MarkdownBody(
      data: normalizedData,
      shrinkWrap: true,
      onTapLink: (_, href, _) {
        final handler = onTapLink ?? AppRoutes.handleMarkdownLink;
        handler(href);
      },
      styleSheet: MarkdownStyleSheet(
        p: base,
        pPadding: showRichBlocks && !compact
            ? const EdgeInsets.only(bottom: 6)
            : EdgeInsets.zero,
        strong: base.copyWith(fontWeight: FontWeight.w700),
        em: base.copyWith(fontStyle: FontStyle.italic),
        h1: (compact ? context.typo.headline4 : context.typo.headline3)
            .copyWith(color: colors.textPrimary, fontWeight: FontWeight.w700),
        h1Padding: showRichBlocks
            ? const EdgeInsets.only(top: 6, bottom: 4)
            : EdgeInsets.zero,
        h2: (compact ? context.typo.labelLarge : context.typo.headline4)
            .copyWith(color: colors.textPrimary, fontWeight: FontWeight.w700),
        h2Padding: showRichBlocks
            ? const EdgeInsets.only(top: 6, bottom: 4)
            : EdgeInsets.zero,
        h3: context.typo.labelLarge.copyWith(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        h3Padding: showRichBlocks
            ? const EdgeInsets.only(top: 4, bottom: 2)
            : EdgeInsets.zero,
        listIndent: 14.0,
        listBulletPadding: const EdgeInsets.only(right: 6),
        listBullet: base,
        blockquote: base.copyWith(
          color: compact ? colors.textMuted : colors.textSecondary,
        ),
        blockquoteDecoration: showRichBlocks && !compact
            ? BoxDecoration(
                color: colors.primary.withValues(alpha: 0.08),
                border: Border(
                  left: BorderSide(color: colors.primary, width: 3),
                ),
              )
            : null,
        code: (compact ? context.typo.caption : context.typo.bodySmall).copyWith(
          color: colors.primary,
          backgroundColor: !compact
              ? colors.primary.withValues(alpha: 0.08)
              : null,
        ),
        codeblockDecoration: showRichBlocks && !compact
            ? BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(Design.spacing.radiusMedium),
                border: Border.all(color: colors.border),
              )
            : null,
        codeblockPadding: showRichBlocks && !compact
            ? EdgeInsets.all(Design.spacing.sm)
            : EdgeInsets.zero,
        tableBorder: showRichBlocks && !compact
            ? TableBorder.all(color: colors.border)
            : null,
        a: linkStyle,
      ),
    );
  }
}
