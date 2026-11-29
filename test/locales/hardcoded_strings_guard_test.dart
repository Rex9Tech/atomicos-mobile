// test/locales/hardcoded_strings_guard_test.dart
//
// Guards against user-facing English (or Burmese) literals sneaking back into
// widgets and controllers — the "mixed language" complaint (Nov 2026).
// Every AppSnackbar/AppDialog message and key widget params must go through
// AppLocales.*.tr. Brand names and product nouns are explicitly allow-listed.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _allowlistedTokens = <String>[
  'KBZPay',
  'WavePay',
  'AYA Pay',
  'CB Pay',
  r'OK\$',
  'OnePay',
  'UAB Pay',
  'SaiSaiPay',
  'AtomicOS',
  'PDF',
];

List<String> _scan(RegExp pattern) {
  final offenders = <String>[];
  for (final entity in Directory('lib').listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    // Translation/locale sources legitimately hold `key: 'value'` entries.
    if (entity.path.contains('${Platform.pathSeparator}locales${Platform.pathSeparator}')) {
      continue;
    }
    final lines = entity.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (!pattern.hasMatch(line)) continue;
      if (_allowlistedTokens.any(line.contains)) continue;
      // A literal that interpolates a localized string is fine.
      if (line.contains('AppLocales.')) continue;
      offenders.add('${entity.path}:${i + 1}: ${line.trim()}');
    }
  }
  return offenders;
}

void main() {
  test('no hardcoded user-facing strings in snackbars', () {
    final offenders = _scan(RegExp(r"AppSnackbar\.\w+\(\s*'[^']"));

    expect(
      offenders,
      isEmpty,
      reason:
          'Localize via AppLocales.*.tr (see app_translations.dart):\n'
          '${offenders.join('\n')}',
    );
  });

  test('no hardcoded literals in user-facing widget params', () {
    final offenders = _scan(
      RegExp(r"\b(label|hint|confirmLabel|cancelLabel|title): '[^']"),
    );

    expect(
      offenders,
      isEmpty,
      reason:
          'Localize via AppLocales.*.tr (see app_translations.dart):\n'
          '${offenders.join('\n')}',
    );
  });
}
