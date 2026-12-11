// lib/modules/home/widgets/prep_brief_sheet.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/modules/home/home.dart';
import 'package:atomicos_mobile/routes/routes.dart';

/// Opens a 30-second pre-meeting prep brief pulled from related prior atoms.
Future<void> showPrepBriefSheet(
  BuildContext context,
  Map<String, dynamic> event,
) async {
  if (!requireOnline()) return;
  final title = event['title']?.toString() ?? '';
  if (title.trim().isEmpty) return;

  final startAt = event['start']?.toString();
  final rawContacts = event['contacts'];
  final contactLabels = rawContacts is List
      ? rawContacts
            .map((e) {
              if (e is Map) {
                final name = e['name']?.toString().trim() ?? '';
                final email = e['email']?.toString().trim() ?? '';
                return name.isNotEmpty ? name : email;
              }
              return e.toString().trim();
            })
            .where((entry) => entry.isNotEmpty)
            .toList(growable: false)
      : const <String>[];
  final structuredContacts = rawContacts is List
      ? rawContacts
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(growable: false)
      : const <Map<String, dynamic>>[];

  await Get.bottomSheet<void>(
    _PrepBriefSheet(
      title: title,
      contacts: contactLabels,
      structuredContacts: structuredContacts,
      startAt: startAt,
    ),
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
  );
}

class _PrepBriefSheet extends StatefulWidget {
  const _PrepBriefSheet({
    required this.title,
    required this.contacts,
    this.structuredContacts = const [],
    this.startAt,
  });

  final String title;
  final List<String> contacts;
  final List<Map<String, dynamic>> structuredContacts;
  final String? startAt;

  @override
  State<_PrepBriefSheet> createState() => _PrepBriefSheetState();
}

class _PrepBriefSheetState extends State<_PrepBriefSheet> {
  bool _loading = true;
  bool _hasError = false;
  PrepBriefModel? _brief;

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
      final result = await home.getPrepBrief(
        title: widget.title,
        contacts: widget.contacts,
        startAt: widget.startAt,
      );
      if (mounted) {
        setState(() {
          if (result.success && result.data != null) {
            _brief = result.data;
            _hasError = false;
          } else {
            _hasError = true;
          }
          _loading = false;
        });
      }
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

    return AppBottomSheet(
      maxHeightFraction: 0.72,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Design.icons.sparkles,
                size: Design.spacing.iconSmall,
                color: colors.primary,
              ),
              SizedBox(width: Design.spacing.xs),
              Expanded(
                child: Text(
                  AppLocales.home.prepTitle.tr,
                  style: context.typo.headline3,
                ),
              ),
            ],
          ),
          SizedBox(height: Design.spacing.xs),
          Text(
            widget.title,
            style: context.typo.labelLarge.copyWith(
              color: colors.textSecondary,
            ),
          ),
          SizedBox(height: Design.spacing.md),
          Divider(
            height: 1,
            thickness: 1,
            color: colors.border.withValues(alpha: 0.35),
          ),
          if (_loading)
            Padding(
              padding: EdgeInsets.symmetric(vertical: Design.spacing.sm),
              child: const AppSkeletonList(itemCount: 2, itemHeight: 72),
            )
          else if (_hasError)
            AppToneCard(
              title: AppLocales.home.prepLoadFailed.tr,
              leadingIcon: Design.icons.warning,
              tone: EAppToneCardTone.error,
              footer: AppButton(
                text: AppLocales.atom.retry.tr,
                onPressed: _load,
              ),
            )
          else if (_brief == null || !_brief!.hasHistory)
            Padding(
              padding: EdgeInsets.symmetric(vertical: Design.spacing.md),
              child: AppEmptyState(
                compact: true,
                framed: false,
                icon: Design.icons.sparkles,
                title: AppLocales.home.prepNoHistory.tr,
                subtitle: AppLocales.home.prepNoHistorySub.tr,
              ),
            )
          else
            Flexible(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.symmetric(
                  horizontal: Design.spacing.xs,
                  vertical: Design.spacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if ((_brief!.summary ?? '').isNotEmpty) ...[
                      Text(
                        _brief!.summary!,
                        style: context.typo.bodyMedium.copyWith(
                          color: colors.textPrimary,
                          height: 1.45,
                        ),
                      ),
                      SizedBox(height: Design.spacing.md),
                    ],
                    for (final bullet in _brief!.bullets)
                      Padding(
                        padding: EdgeInsets.only(bottom: Design.spacing.sm),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 7),
                              child: Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: colors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            SizedBox(width: Design.spacing.sm),
                            Expanded(
                              child: Text(
                                bullet,
                                style: context.typo.bodyMedium.copyWith(
                                  color: colors.textSecondary,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_brief!.openActions.isNotEmpty) ...[
                      SizedBox(height: Design.spacing.md),
                      Text(
                        AppLocales.home.prepOpenActions.tr,
                        style: context.typo.labelMedium.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: Design.spacing.xs),
                      for (final action in _brief!.openActions)
                        Padding(
                          padding: EdgeInsets.only(bottom: Design.spacing.xs),
                          child: Row(
                            children: [
                              Icon(
                                Design.icons.task,
                                size: Design.spacing.iconSmall,
                                color: colors.warning,
                              ),
                              SizedBox(width: Design.spacing.xs),
                              Expanded(
                                child: Text(
                                  action.title,
                                  style: context.typo.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    if (_brief!.relatedAtoms.isNotEmpty) ...[
                      SizedBox(height: Design.spacing.md),
                      Text(
                        AppLocales.home.prepRelatedNotes.tr,
                        style: context.typo.labelMedium.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: Design.spacing.sm),
                      Container(
                        decoration: BoxDecoration(
                          color: colors.card,
                          borderRadius: BorderRadius.circular(
                            Design.spacing.radiusMedium,
                          ),
                          border: Border.all(
                            color: colors.border.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          children: [
                            for (
                              var i = 0;
                              i < _brief!.relatedAtoms.length;
                              i++
                            ) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: colors.border.withValues(alpha: 0.28),
                                ),
                              _RelatedNoteRow(atom: _brief!.relatedAtoms[i]),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          SizedBox(height: Design.spacing.md),
          AppButton(
            text: AppLocales.home.recordMeeting.tr,
            isExpanded: true,
            onPressed: () {
              Get.back();
              if (!requireOnline()) return;
              AppRoutes.toLiveActivity(
                title: widget.title.trim().isNotEmpty ? widget.title : null,
                contacts: widget.structuredContacts.isNotEmpty
                    ? widget.structuredContacts
                    : null,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RelatedNoteRow extends StatelessWidget {
  const _RelatedNoteRow({required this.atom});

  final PrepBriefRelatedAtom atom;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final formattedDate = AppDateTime.formatLocalDate(atom.date);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Get.back();
          AppRoutes.toAtomDetail(atomId: atom.id);
        },
        borderRadius: BorderRadius.circular(Design.spacing.radiusMedium),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.md,
            vertical: Design.spacing.sm + 2,
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Design.icons.note,
                  size: 14,
                  color: colors.primary,
                ),
              ),
              SizedBox(width: Design.spacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      atom.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.typo.bodySmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (formattedDate != '-') ...[
                      const SizedBox(height: 2),
                      Text(
                        formattedDate,
                        style: context.typo.caption.copyWith(
                          color: colors.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: Design.spacing.xs),
              Icon(
                Design.icons.rightArrow,
                size: Design.spacing.iconSmall,
                color: colors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
