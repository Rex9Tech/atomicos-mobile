import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/modules/home/data/models/models.dart';
import 'package:atomicos_mobile/modules/home/services/home.service.dart';
import 'package:atomicos_mobile/routes/routes.dart';

/// Opens the neumorphic contact brief bottom sheet showing the person's
/// details, linked notes/meetings/files, and one-tap AI recap trigger.
Future<void> showPersonBriefSheet(
  BuildContext context, {
  required String contactId,
  String? fallbackName,
  String? fallbackEmail,
  String? moleculeId,
}) {
  return AppBottomSheet.show<void>(
    maxHeightFraction: 0.78,
    scrollable: true,
    child: _PersonBriefSheet(
      contactId: contactId,
      fallbackName: fallbackName,
      fallbackEmail: fallbackEmail,
      moleculeId: moleculeId,
    ),
  );
}

class _PersonBriefSheet extends StatefulWidget {
  const _PersonBriefSheet({
    required this.contactId,
    this.fallbackName,
    this.fallbackEmail,
    this.moleculeId,
  });

  final String contactId;
  final String? fallbackName;
  final String? fallbackEmail;
  final String? moleculeId;

  @override
  State<_PersonBriefSheet> createState() => _PersonBriefSheetState();
}

class _PersonBriefSheetState extends State<_PersonBriefSheet> {
  bool _loading = true;
  bool _hasError = false;
  ContactDetailModel? _detail;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _hasError = false;
      });
    }
    try {
      final home = Get.find<HomeService>();
      final response = await home.getContactDetail(widget.contactId);
      if (!mounted) return;
      setState(() {
        if (response.success && response.data != null) {
          _detail = response.data;
          _hasError = false;
        } else {
          _hasError = true;
        }
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final detail = _detail;
    final displayName =
        detail != null && detail.displayName.trim().isNotEmpty
        ? detail.displayName.trim()
        : (widget.fallbackName?.trim().isNotEmpty == true
              ? widget.fallbackName!.trim()
              : (widget.fallbackEmail?.trim() ?? ''));
    final email = detail?.email.trim().isNotEmpty == true
        ? detail!.email.trim()
        : (widget.fallbackEmail?.trim() ?? '');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AppAvatar(
              url: detail?.avatarUrl,
              name: displayName,
              radius: 24,
            ),
            SizedBox(width: Design.spacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName.isNotEmpty
                        ? displayName
                        : AppLocales.home.peopleTab.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.typo.headline4.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (email.isNotEmpty && email != displayName) ...[
                    const SizedBox(height: 2),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.typo.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (detail != null)
              AppNeumoSurface(
                soft: true,
                radius: 999,
                color: colors.neumoTinted,
                padding: EdgeInsets.symmetric(
                  horizontal: Design.spacing.sm + 2,
                  vertical: Design.spacing.xs,
                ),
                child: Text(
                  (detail.atomsCount == 1
                          ? AppLocales.molecule.atomsCountOne
                          : AppLocales.molecule.atomsCount)
                      .trParams({'count': '${detail.atomsCount}'}),
                  style: context.typo.caption.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: Design.spacing.md),
        if (_loading)
          const AppSkeletonList(itemCount: 3, itemHeight: 56)
        else if (_hasError)
          AppToneCard(
            title: AppLocales.atom.loadFailed.tr,
            leadingIcon: Design.icons.warning,
            tone: EAppToneCardTone.error,
            footer: AppButton(
              text: AppLocales.atom.retry.tr,
              onPressed: _load,
            ),
          )
        else if (detail == null || detail.atoms.isEmpty)
          AppToneCard(
            title: AppLocales.atom.nothingHere.tr,
            leadingIcon: Design.icons.person,
          )
        else
          AppNeumoSurface(
            depth: ENeumoDepth.inset,
            radius: Design.spacing.radiusLarge,
            padding: EdgeInsets.symmetric(vertical: Design.spacing.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < detail.atoms.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: colors.border.withValues(alpha: 0.28),
                    ),
                  _ContactAtomTile(item: detail.atoms[i]),
                ],
              ],
            ),
          ),
        if (displayName.isNotEmpty) ...[
          SizedBox(height: Design.spacing.lg),
          AppButton(
            type: EButtonType.primary,
            icon: Design.icons.sparkles,
            text: AppLocales.ai.askAboutPerson.trParams({'name': displayName}),
            isExpanded: true,
            onPressed: () {
              Get.back<void>();
              if (!requireOnline()) return;
              final contactKey =
                  (email.isNotEmpty ? email : displayName).toLowerCase();
              AppRoutes.toAi(
                mode: 'ask',
                moleculeId: widget.moleculeId,
                profileKey: 'one_on_one',
                topicKey: 'contact:$contactKey',
                contactName: displayName,
                roomTitle: displayName,
                initialPrompt: AppLocales.ai.recapPersonPrompt.trParams({
                  'name': displayName,
                }),
                autoSend: true,
              );
            },
          ),
        ],
      ],
    );
  }
}

class _ContactAtomTile extends StatelessWidget {
  const _ContactAtomTile({required this.item});

  final ContactLinkedAtomModel item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dateLabel = atomShortDate(item.displayDateIso);
    final metaParts = <String>[
      if (item.spaceName != null && item.spaceName!.trim().isNotEmpty)
        item.spaceName!.trim(),
      if (dateLabel.isNotEmpty) dateLabel,
    ];

    return InkWell(
      onTap: () {
        Get.back<void>();
        AppRoutes.toAtomDetail(atomId: item.id);
      },
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: Design.spacing.md,
          vertical: Design.spacing.sm + 2,
        ),
        child: Row(
          children: [
            Icon(
              atomSourceIcon(item.source),
              size: Design.spacing.iconSmall,
              color: colors.primary,
            ),
            SizedBox(width: Design.spacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.typo.labelMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (metaParts.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      metaParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.typo.caption.copyWith(
                        color: colors.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Design.icons.rightArrow,
              size: 16,
              color: colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
