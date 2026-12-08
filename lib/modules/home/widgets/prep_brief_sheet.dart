// lib/modules/home/widgets/prep_brief_sheet.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/modules/home/home.dart';
import 'package:atomicos_mobile/routes/routes.dart';

/// Opens a 30-second pre-meeting prep brief pulled from related prior atoms.
Future<void> showPrepBriefSheet(
  BuildContext context,
  Map<String, dynamic> event,
) async {
  final title = event['title']?.toString() ?? '';
  if (title.trim().isEmpty) return;

  final startAt = event['start']?.toString();
  final rawAttendees = event['attendees'];
  final attendees = rawAttendees is List
      ? rawAttendees.map((e) => e.toString()).toList(growable: false)
      : const <String>[];

  await Get.bottomSheet<void>(
    _PrepBriefSheet(title: title, attendees: attendees, startAt: startAt),
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
  );
}

class _PrepBriefSheet extends StatefulWidget {
  const _PrepBriefSheet({
    required this.title,
    required this.attendees,
    this.startAt,
  });

  final String title;
  final List<String> attendees;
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
        attendees: widget.attendees,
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocales.home.prepNoHistory.tr,
                    style: context.typo.labelLarge,
                  ),
                  SizedBox(height: Design.spacing.xs),
                  Text(
                    AppLocales.home.prepNoHistorySub.tr,
                    style: context.typo.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            Flexible(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if ((_brief!.summary ?? '').isNotEmpty) ...[
                      Text(
                        _brief!.summary!,
                        style: context.typo.bodyMedium,
                      ),
                      SizedBox(height: Design.spacing.md),
                    ],
                    for (final bullet in _brief!.bullets)
                      Padding(
                        padding: EdgeInsets.only(bottom: Design.spacing.xs),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '• ',
                              style: context.typo.bodyMedium.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                bullet,
                                style: context.typo.bodyMedium,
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
                      SizedBox(height: Design.spacing.xs),
                      for (final atom in _brief!.relatedAtoms)
                        Padding(
                          padding: EdgeInsets.only(bottom: Design.spacing.xs),
                          child: AppNeumoPressable(
                            onTap: () {
                              Get.back();
                              AppRoutes.toAtomDetail(atomId: atom.id);
                            },
                            padding: EdgeInsets.symmetric(
                              horizontal: Design.spacing.md,
                              vertical: Design.spacing.sm,
                            ),
                            radius: Design.spacing.radiusMedium,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    atom.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.typo.bodySmall.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Design.icons.rightArrow,
                                  size: Design.spacing.iconSmall,
                                  color: colors.textMuted,
                                ),
                              ],
                            ),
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
              AppRoutes.toLiveActivity();
            },
          ),
        ],
      ),
    );
  }
}
