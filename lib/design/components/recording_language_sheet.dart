// lib/design/components/recording_language_sheet.dart
//
// The recording-language chooser: shown when a live recording starts so the
// user picks what the live transcript should recognize (Burmese or English).
// Native labels stay in their own script; the last pick is persisted.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_locales.dart';
import 'package:atomicos_mobile/services/services.dart';

/// Native labels for the live-STT languages the recorder can choose from.
const Map<String, String> recordingLanguageOptions = {
  'my-MM': 'မြန်မာ',
  'en-US': 'English',
};

/// Native label for a live-STT language code (falls back to the code).
String recordingLanguageLabel(String code) =>
    recordingLanguageOptions[code] ?? code;

/// Asks which language an upcoming live recording should transcribe.
/// Preselects the last choice (or the locale default); an explicit pick is
/// persisted and applied to [SpeechService.recordingLanguage]. Dismissing
/// keeps the current selection. Returns the language code that will be used.
/// [title]/[subtitle] let callers swap the copy (e.g. audio-file uploads).
Future<String> showRecordingLanguageSheet({String? title, String? subtitle}) async {
  final speech = Get.find<SpeechService>();
  final storage = Get.find<StorageService>();
  final current = speech.recordingLanguage.value.isNotEmpty
      ? speech.recordingLanguage.value
      : (storage.getRecordingLanguage() ?? speech.sttLanguage);

  final picked = await Get.bottomSheet<String>(
    _RecordingLanguageSheet(
      current: current,
      title: title,
      subtitle: subtitle,
    ),
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
  );

  final applied = picked ?? current;
  speech.recordingLanguage.value = applied;
  if (picked != null) {
    storage.setRecordingLanguage(picked);
  }
  return applied;
}

class _RecordingLanguageSheet extends StatelessWidget {
  const _RecordingLanguageSheet({
    required this.current,
    this.title,
    this.subtitle,
  });

  final String current;
  final String? title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppBottomSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title ?? AppLocales.recording.languageTitle.tr,
            style: context.typo.headline3,
          ),
          SizedBox(height: Design.spacing.xs),
          Text(
            subtitle ?? AppLocales.recording.languageSub.tr,
            style: context.typo.bodySmall.copyWith(color: colors.textMuted),
          ),
          SizedBox(height: Design.spacing.md),
          for (var i = 0; i < recordingLanguageOptions.length; i++) ...[
            if (i > 0) SizedBox(height: Design.spacing.sm),
            Builder(
              builder: (context) {
                final entry = recordingLanguageOptions.entries.elementAt(i);
                final selected = entry.key == current;
                return AppNeumoPressable(
                  onTap: () => Get.back(result: entry.key),
                  padding: EdgeInsets.all(Design.spacing.md),
                  radius: Design.spacing.radiusLarge,
                  color: selected ? colors.neumoTinted : null,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.value,
                          style: context.typo.labelMedium.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (selected)
                        Icon(
                          Design.icons.check,
                          size: Design.spacing.iconSmall,
                          color: colors.primary,
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
