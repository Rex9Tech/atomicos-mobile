// lib/design/components/molecule_picker_sheet.dart
//
// Molecule choosers.
//
// `showMoleculePickerSheet` is the post-recording chooser: after a recording
// becomes an atom, the user picks which molecule it belongs to. Dismissing
// leaves the atom uncategorized - both paths are valid.
//
// `showMoleculePickerForAsk` is the ask chooser: asking the AI starts by
// naming its neuron, so selection is REQUIRED (dismissing cancels the ask)
// and a "create new neuron" row quick-adds a missing one on the spot.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_locales.dart';
import 'package:atomicos_mobile/modules/home/data/models/category.model.dart';
import 'package:atomicos_mobile/services/services.dart';

/// Asks which molecule a freshly created atom should be filed under.
/// Returns the picked molecule id, or null when dismissed or when the user
/// has no molecules yet.
Future<String?> showMoleculePickerSheet({
  String? title,
  String? subtitle,
}) async {
  if (Get.find<CategoryService>().categories.isEmpty) return null;

  return Get.bottomSheet<String>(
    _MoleculePickerSheet(title: title, subtitle: subtitle),
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
  );
}

class _MoleculePickerSheet extends StatelessWidget {
  const _MoleculePickerSheet({this.title, this.subtitle});

  final String? title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final categories = Get.find<CategoryService>().categories.toList();

    return AppBottomSheet(
      maxHeightFraction: 0.65,
      padding: EdgeInsets.only(bottom: Design.spacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              Design.spacing.xl,
              0,
              Design.spacing.xl,
              Design.spacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title ?? AppLocales.category.selectTitle.tr,
                  style: context.typo.headline3,
                ),
                SizedBox(height: Design.spacing.xs),
                Text(
                  subtitle ?? AppLocales.molecule.assignSub.tr,
                  style: context.typo.bodySmall.copyWith(
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: ShadowSafeScrollClip(
              child: ListView.separated(
                clipBehavior: Clip.none,
                shrinkWrap: true,
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.symmetric(
                  horizontal: Design.spacing.xl,
                  vertical: Design.spacing.md,
                ),
                itemCount: categories.length,
                separatorBuilder: (_, _) => SizedBox(height: Design.spacing.sm),
                itemBuilder: (context, index) {
                  final category = categories[index];
                  return AppNeumoPressable(
                    onTap: () => Get.back(result: category.id),
                    padding: EdgeInsets.all(Design.spacing.md),
                    radius: Design.spacing.radiusLarge,
                    child: Row(
                      children: [
                        Icon(
                          Design.icons.molecule,
                          size: Design.spacing.iconSmall,
                          color: colors.primary,
                        ),
                        SizedBox(width: Design.spacing.sm),
                        Expanded(
                          child: Text(
                            category.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.typo.labelMedium.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The ask chooser: asking the AI must name its neuron first. Selection is
/// required - dismissing cancels the ask - and the trailing row quick-adds a
/// missing neuron (name dialog → create → resolves with the fresh neuron) so
/// creation and selection are one gesture.
Future<CategoryModel?> showMoleculePickerForAsk({
  String? title,
  String? subtitle,
}) {
  final service = Get.find<CategoryService>();
  // Best-effort freshness: the sheet lists what is loaded and updates live
  // when this lands.
  unawaited(service.refresh());

  return Get.bottomSheet<CategoryModel>(
    _AskMoleculePickerSheet(title: title, subtitle: subtitle),
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
  );
}

class _AskMoleculePickerSheet extends StatefulWidget {
  const _AskMoleculePickerSheet({this.title, this.subtitle});

  final String? title;
  final String? subtitle;

  @override
  State<_AskMoleculePickerSheet> createState() =>
      _AskMoleculePickerSheetState();
}

class _AskMoleculePickerSheetState extends State<_AskMoleculePickerSheet> {
  bool _creating = false;

  /// Name dialog → create → resolve the sheet with the fresh neuron, so the
  /// ask routes straight into it.
  Future<void> _createNeuron() async {
    if (_creating) return;

    final name = await AppDialog.prompt(
      context: context,
      title: AppLocales.category.createNew.tr,
      hint: AppLocales.category.nameHint.tr,
      confirmLabel: AppLocales.category.add.tr,
    );

    final clean = name?.trim() ?? '';
    if (clean.isEmpty) return;

    setState(() => _creating = true);
    try {
      final service = Get.find<CategoryService>();
      final result = await service.create(clean);
      if (!result.success) {
        AppSnackbar.error(result.error ?? result.message);
        return;
      }
      await service.refresh();
      final created = result.data;
      if (created == null || created.id.isEmpty) return;
      // GetX's back() closes an open snackbar INSTEAD of popping a route,
      // so the sheet must pop first and the confirmation toast follows it.
      if (mounted) {
        Get.back(result: created);
      }
      AppSnackbar.success(AppLocales.category.created.tr);
    } catch (error, stackTrace) {
      AppSnackbar.error(AppLocales.common.error.tr, e: error, stk: stackTrace);
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final service = Get.find<CategoryService>();

    return AppBottomSheet(
      maxHeightFraction: 0.65,
      padding: EdgeInsets.only(bottom: Design.spacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              Design.spacing.xl,
              0,
              Design.spacing.xl,
              Design.spacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title ?? AppLocales.category.selectTitle.tr,
                  style: context.typo.headline3,
                ),
                SizedBox(height: Design.spacing.xs),
                Text(
                  widget.subtitle ?? AppLocales.molecule.assignSub.tr,
                  style: context.typo.bodySmall.copyWith(
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: Obx(() {
              final categories = service.categories.toList();

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (categories.isEmpty) ...[
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: Design.spacing.xl,
                      ),
                      child: Text(
                        AppLocales.category.empty.tr,
                        style: context.typo.bodySmall.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                    SizedBox(height: Design.spacing.xs),
                  ],
                  Flexible(
                    child: ShadowSafeScrollClip(
                      child: ListView.separated(
                        clipBehavior: Clip.none,
                        shrinkWrap: true,
                        physics: const ClampingScrollPhysics(),
                        padding: EdgeInsets.symmetric(
                          horizontal: Design.spacing.xl,
                          vertical: Design.spacing.md,
                        ),
                        itemCount: categories.length + 1,
                        separatorBuilder: (_, _) =>
                            SizedBox(height: Design.spacing.sm),
                        itemBuilder: (context, index) {
                          if (index == categories.length) {
                            return _buildCreateRow(context);
                          }
                          return _buildMoleculeRow(context, categories[index]);
                        },
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildMoleculeRow(BuildContext context, CategoryModel category) {
    final colors = context.colors;

    return AppNeumoPressable(
      onTap: _creating ? null : () => Get.back(result: category),
      padding: EdgeInsets.all(Design.spacing.md),
      radius: Design.spacing.radiusLarge,
      child: Row(
        children: [
          Icon(
            Design.icons.molecule,
            size: Design.spacing.iconSmall,
            color: colors.primary,
          ),
          SizedBox(width: Design.spacing.sm),
          Expanded(
            child: Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.typo.labelMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            (category.atomsCount == 1
                    ? AppLocales.molecule.atomsCountOne
                    : AppLocales.molecule.atomsCount)
                .trParams({'count': '${category.atomsCount}'}),
            style: context.typo.caption.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildCreateRow(BuildContext context) {
    final colors = context.colors;

    return AppNeumoPressable(
      onTap: _creating ? null : _createNeuron,
      padding: EdgeInsets.all(Design.spacing.md),
      radius: Design.spacing.radiusLarge,
      child: Row(
        children: [
          Icon(
            Design.icons.add,
            size: Design.spacing.iconSmall,
            color: colors.primary,
          ),
          SizedBox(width: Design.spacing.sm),
          Expanded(
            child: Text(
              AppLocales.category.createNew.tr,
              style: context.typo.labelMedium.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (_creating) const AppLoading(size: LoadingSize.small),
        ],
      ),
    );
  }
}
