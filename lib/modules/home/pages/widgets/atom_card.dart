// lib/modules/home/pages/widgets/atom_card.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/modules/molecule/molecule.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../../controllers/home.controller.dart';
import '../../data/models/atom.model.dart';
import '../../services/home.service.dart';

/// Summary card for one atom - shared by Home and Search results.
///
/// Classic raised soft-UI: same clay as the page, extruded by the dual
/// diagonal shadow pair. The source tag sits in a soft inset well.
class AtomCard extends StatelessWidget {
  const AtomCard({super.key, required this.atom});

  final AtomModel atom;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final date = atomShortDate(atom.createdAt);
    final duration = atomCompactDuration(atom.durationSecs);
    // Cards have a fixed size budget: the body is capped to a few lines'
    // worth of text (first paragraph, collapsed, word-safe ellipsis).
    final summary = _cardSummary(atom);

    return AppNeumoPressable(
      onTap: () => AppRoutes.toAtomDetail(atomId: atom.id),
      onLongPress: () => _showQuickActions(context),
      radius: Design.spacing.radiusXLarge,
      padding: EdgeInsets.all(Design.spacing.lg),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _SourceChip(source: atom.source),
                const Spacer(),
                _statusBadge(atom.status),
              ],
            ),
            SizedBox(height: Design.spacing.md),
            Text(
              atom.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.typo.bodyLarge.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            if (summary.isNotEmpty) ...[
              SizedBox(height: Design.spacing.xs),
              MarkdownBody(
                data: summary,
                shrinkWrap: true,
                onTapLink: (_, href, _) {
                  if (href != null && href.isNotEmpty) {
                    AppRoutes.handleDeepLink(href);
                  }
                },
                styleSheet: MarkdownStyleSheet(
                  p: context.typo.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.4,
                  ),
                  a: context.typo.bodySmall.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    decoration: TextDecoration.underline,
                    decorationColor: colors.primary.withValues(alpha: 0.45),
                  ),
                  strong: context.typo.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                  ),
                  em: context.typo.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.4,
                    fontStyle: FontStyle.italic,
                  ),
                  listBullet: context.typo.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.4,
                  ),
                  blockquote: context.typo.bodySmall.copyWith(
                    color: colors.textMuted,
                    height: 1.4,
                  ),
                  code: context.typo.caption.copyWith(color: colors.primary),
                ),
              ),
            ],
            if (date.isNotEmpty || duration.isNotEmpty) ...[
              SizedBox(height: Design.spacing.sm),
              Wrap(
                spacing: Design.spacing.sm,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (date.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Design.icons.calendar,
                          size: 13,
                          color: colors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          date,
                          style: context.typo.caption.copyWith(
                            color: colors.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  if (duration.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Design.icons.clock,
                          size: 13,
                          color: colors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          duration,
                          style: context.typo.caption.copyWith(
                            color: colors.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ],
        ),
    );
  }

  /// Long-press quick actions so users can organize, rename, or delete an atom
  /// directly from a list without opening the details screen first.
  void _showQuickActions(BuildContext context) {
    if (!Get.isRegistered<HomeService>()) return;
    HapticFeedback.mediumImpact();
    final colors = context.colors;

    Get.bottomSheet<void>(
      AppBottomSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              atom.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.typo.labelLarge.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: Design.spacing.md),
            _QuickActionTile(
              icon: Design.icons.space,
              label: AppLocales.atom.setCategory.tr,
              onTap: () async {
                Get.back();
                await _moveToMolecule();
              },
            ),
            SizedBox(height: Design.spacing.sm),
            _QuickActionTile(
              icon: Design.icons.edit,
              label: AppLocales.common.rename.tr,
              onTap: () async {
                Get.back();
                await _promptRename(context);
              },
            ),
            Divider(
              height: Design.spacing.lg,
              thickness: 1,
              color: colors.border.withValues(alpha: 0.5),
            ),
            _QuickActionTile(
              icon: Design.icons.delete,
              label: AppLocales.atom.deleteAtom.tr,
              color: colors.error,
              onTap: () async {
                Get.back();
                await _confirmDelete(context);
              },
            ),
          ],
        ),
      ),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
    );
  }

  Future<void> _moveToMolecule() async {
    if (!requireOnline()) return;
    final pickedId = await showMoleculePickerSheet();
    if (pickedId == null) return;
    final previousCategoryId = atom.categoryId;
    final res = await Get.find<HomeService>().setCategory(
      atomId: atom.id,
      categoryId: pickedId,
    );
    if (res.success) {
      AppSnackbar.success(AppLocales.category.updated.tr);
      final updated = (res.data != null && res.data!.id.isNotEmpty)
          ? res.data!
          : atom.copyWith(categoryId: pickedId);
      MoleculeController.active?.updateAtomLocal(updated);
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().updateAtomLocal(
          updated,
          previousCategoryId: previousCategoryId,
        );
      }
      if (previousCategoryId != pickedId &&
          Get.isRegistered<CategoryService>()) {
        final categoryService = Get.find<CategoryService>();
        categoryService.adjustAtomCount(previousCategoryId, -1);
        categoryService.adjustAtomCount(pickedId, 1);
      }
    } else {
      AppSnackbar.error(res.error ?? res.message);
    }
  }

  Future<void> _promptRename(BuildContext context) async {
    if (!requireOnline()) return;
    final next = await AppDialog.prompt(
      context: context,
      title: AppLocales.common.rename.tr,
      hint: AppLocales.atom.name.tr,
      confirmLabel: AppLocales.common.save.tr,
      initialValue: atom.title,
    );
    final clean = next?.trim() ?? '';
    if (clean.isEmpty || clean == atom.title) return;
    final res = await Get.find<HomeService>().renameAtom(
      atomId: atom.id,
      title: clean,
    );
    if (res.success) {
      AppSnackbar.success(AppLocales.atom.renamed.tr);
      final updated = (res.data != null && res.data!.id.isNotEmpty)
          ? res.data!
          : atom.copyWith(title: clean);
      MoleculeController.active?.updateAtomLocal(updated);
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().updateAtomLocal(updated);
      }
    } else {
      AppSnackbar.error(res.error ?? res.message);
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    if (!requireOnline()) return;
    final ok = await AppDialog.confirm(
      context: context,
      title: AppLocales.atom.deleteTitle.tr,
      message: AppLocales.atom.deleteConfirmMsg.trParams({'title': atom.title}),
      confirmLabel: AppLocales.setting.confirmDelete.tr,
      confirmColor: context.colors.error,
      destructive: true,
    );
    if (!ok) return;
    final res = await Get.find<HomeService>().deleteAtom(atom.id);
    if (res.success) {
      AppSnackbar.success(AppLocales.atom.deleted.tr);
      MoleculeController.active?.removeAtomLocal(atom.id);
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().removeAtomLocal(atom.id);
      }
      if (Get.isRegistered<CategoryService>()) {
        Get.find<CategoryService>().adjustAtomCount(atom.categoryId, -1);
      }
    } else {
      AppSnackbar.error(res.error ?? AppLocales.atom.deleteFailed.tr);
    }
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = color ?? colors.textPrimary;

    return AppNeumoPressable(
      onTap: onTap,
      height: 54,
      radius: Design.spacing.radiusLarge,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.lg,
        vertical: Design.spacing.md,
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: tint),
          SizedBox(width: Design.spacing.md),
          Expanded(
            child: Text(
              label,
              style: context.typo.bodyMedium.copyWith(
                color: tint,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Icon(
            Design.icons.rightArrow,
            size: Design.spacing.iconSmall,
            color: tint.withValues(alpha: 0.55),
          ),
        ],
      ),
    );
  }
}

/// Raised soft-UI source badge (e.g. MEETING, NOTE, ASSET).
class _SourceChip extends StatelessWidget {
  const _SourceChip({required this.source});

  final String source;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.primary.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            atomSourceIcon(source),
            size: Design.spacing.iconSmall,
            color: colors.primary,
          ),
          SizedBox(width: Design.spacing.xs),
          Text(
            atomSourceLabel(source),
            style: context.typo.caption.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

Widget _statusBadge(String status) {
  final variant = switch (status.toLowerCase()) {
    'completed' => EBadgeVariant.success,
    'processing' => EBadgeVariant.warning,
    'failed' => EBadgeVariant.error,
    _ => EBadgeVariant.info,
  };
  return AppBadge(
    text: atomStatusLabel(status),
    type: variant,
  );
}

String _summaryMarkdown(AtomModel atom) {
  if (atom.summaryBlocks.isNotEmpty) {
    final text = _extractMarkdownText(atom.summaryBlocks.first).trim();
    if (text.isNotEmpty) return text;
  }
  return atom.note?.trim() ?? '';
}

/// Card size budget: max characters of body text kept on an atom card.
const int _maxSummaryChars = 150;

/// Collapses whitespace/newlines and truncates at a word boundary so home
/// and search cards stay a predictable height regardless of how long the
/// atom's summary or note is.
String _cardSummary(AtomModel atom) {
  final raw = _summaryMarkdown(atom).replaceAll(RegExp(r'\s+'), ' ').trim();
  if (raw.length <= _maxSummaryChars) return raw;

  final cut = raw.substring(0, _maxSummaryChars);
  final lastSpace = cut.lastIndexOf(' ');
  final body = lastSpace >= _maxSummaryChars ~/ 2
      ? cut.substring(0, lastSpace)
      : cut;
  return '${body.trimRight()}…';
}

String _extractMarkdownText(dynamic value) {
  if (value == null) return '';
  if (value is String) return value;
  if (value is num || value is bool) return value.toString();
  if (value is List) {
    return value
        .map(_extractMarkdownText)
        .where((text) => text.trim().isNotEmpty)
        .join('\n');
  }
  if (value is Map) {
    const priorityKeys = [
      'markdown',
      'text',
      'content',
      'body',
      'summary',
      'title',
      'description',
    ];
    final parts = <String>[];

    for (final key in priorityKeys) {
      if (value.containsKey(key)) {
        final text = _extractMarkdownText(value[key]);
        if (text.trim().isNotEmpty) {
          parts.add(text.trim());
        }
      }
    }

    for (final entry in value.entries) {
      if (priorityKeys.contains(entry.key)) continue;
      final text = _extractMarkdownText(entry.value);
      if (text.trim().isNotEmpty) {
        parts.add(text.trim());
      }
    }

    return parts.join('\n\n');
  }
  return value.toString();
}
