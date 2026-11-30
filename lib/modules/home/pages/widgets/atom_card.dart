// lib/modules/home/pages/widgets/atom_card.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:get/get.dart';
import 'package:rexone_mobile/constants/constants.dart';
import 'package:rexone_mobile/design/design.dart';
import 'package:rexone_mobile/helpers/helpers.dart';
import 'package:rexone_mobile/modules/molecule/molecule.dart';
import 'package:rexone_mobile/routes/routes.dart';

import '../../controllers/home.controller.dart';
import '../../data/models/atom.model.dart';
import '../../services/home.service.dart';

/// Summary card for one atom — shared by Home and Search results.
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

    return GestureDetector(
      onTap: () => AppRoutes.toAtomDetail(atomId: atom.id),
      onLongPress: () => _showQuickActions(context),
      behavior: HitTestBehavior.opaque,
      child: AppNeumoSurface(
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
                styleSheet: MarkdownStyleSheet(
                  p: context.typo.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.4,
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
              Row(
                children: [
                  if (date.isNotEmpty) ...[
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
                      ),
                    ),
                  ],
                  if (date.isNotEmpty && duration.isNotEmpty)
                    Text(
                      ' · ',
                      style: context.typo.caption.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  if (duration.isNotEmpty) ...[
                    Icon(Design.icons.clock, size: 13, color: colors.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      duration,
                      style: context.typo.caption.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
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
      AppNeumoSurface(
        margin: EdgeInsets.all(Design.spacing.sm),
        radius: Design.spacing.radiusXLarge,
        padding: EdgeInsets.all(Design.spacing.lg),
        child: SafeArea(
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
                icon: Design.icons.molecule,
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
              SizedBox(height: Design.spacing.sm),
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
      ),
    );
  }

  Future<void> _moveToMolecule() async {
    final pickedId = await showMoleculePickerSheet();
    if (pickedId == null) return;
    final res = await Get.find<HomeService>().setCategory(
      atomId: atom.id,
      categoryId: pickedId,
    );
    if (res.success) {
      AppSnackbar.success(AppLocales.category.updated.tr);
      _refreshLists();
    } else {
      AppSnackbar.error(res.error ?? res.message);
    }
  }

  Future<void> _promptRename(BuildContext context) async {
    final textController = TextEditingController(text: atom.title);
    final next = await Get.dialog<String>(
      AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Design.spacing.radiusXLarge),
        ),
        title: Text(
          AppLocales.common.rename.tr,
          style: context.typo.headline4.copyWith(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: textController,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: (v) {
            Get.closeAllSnackbars();
            Get.back(result: v.trim());
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.closeAllSnackbars();
              Get.back();
            },
            child: Text(AppLocales.common.cancel.tr),
          ),
          TextButton(
            onPressed: () {
              Get.closeAllSnackbars();
              Get.back(result: textController.text.trim());
            },
            child: Text(AppLocales.common.save.tr),
          ),
        ],
      ),
    );
    final clean = next?.trim() ?? '';
    if (clean.isEmpty || clean == atom.title) return;
    final res = await Get.find<HomeService>().renameAtom(
      atomId: atom.id,
      title: clean,
    );
    if (res.success) {
      AppSnackbar.success(AppLocales.atom.renamed.tr);
      _refreshLists();
    } else {
      AppSnackbar.error(res.error ?? res.message);
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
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
      _refreshLists();
    } else {
      AppSnackbar.error(res.error ?? AppLocales.atom.deleteFailed.tr);
    }
  }

  void _refreshLists() {
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().refreshAll();
    }
    MoleculeController.active?.reload();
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
      radius: Design.spacing.radiusMedium,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.md,
        vertical: Design.spacing.md,
      ),
      child: Row(
        children: [
          Icon(icon, size: Design.spacing.iconSmall, color: tint),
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
        ],
      ),
    );
  }
}

/// Recessed source label — the "GOOGLE MEET" well from the soft-UI mock.
class _SourceChip extends StatelessWidget {
  const _SourceChip({required this.source});

  final String source;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoSurface(
      depth: ENeumoDepth.inset,
      soft: true,
      radius: 999,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.sm,
        vertical: Design.spacing.xs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            atomSourceIcon(source),
            size: Design.spacing.iconSmall,
            color: colors.textSecondary,
          ),
          SizedBox(width: Design.spacing.xs),
          Text(
            source.toUpperCase(),
            style: context.typo.caption.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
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
  final label = status.isEmpty ? 'draft' : status;
  return AppBadge(
    text: label[0].toUpperCase() + label.substring(1).toLowerCase(),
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
