// test/design/shadow_clip_guard_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Walks balancing parentheses from [openParenIdx] and returns `(closeIdx, topCommaIndices)`.
(int, List<int>) _scanCall(String source, int openParenIdx) {
  final n = source.length;
  var i = openParenIdx + 1;
  var depth = 1;
  final commas = <int>[];

  while (i < n && depth > 0) {
    final ch = source[i];
    if (ch == '/' && i + 1 < n && source[i + 1] == '/') {
      final nl = source.indexOf('\n', i);
      i = nl == -1 ? n : nl + 1;
      continue;
    }
    if (ch == '/' && i + 1 < n && source[i + 1] == '*') {
      final end = source.indexOf('*/', i + 2);
      i = end == -1 ? n : end + 2;
      continue;
    }
    if (ch == '\'' || ch == '"') {
      final triple = i + 3 <= n ? source.substring(i, i + 3) : '';
      if (triple == '\'\'\'' || triple == '"""') {
        i += 3;
        while (i < n) {
          if (source[i] == '\\') {
            i += 2;
            continue;
          }
          if (i + 3 <= n && source.substring(i, i + 3) == triple) {
            i += 3;
            break;
          }
          i++;
        }
        continue;
      }
      final q = ch;
      i++;
      while (i < n) {
        if (source[i] == '\\') {
          i += 2;
          continue;
        }
        if (source[i] == q || source[i] == '\n') {
          i++;
          break;
        }
        i++;
      }
      continue;
    }
    if (ch == '(') {
      depth++;
    } else if (ch == ')') {
      depth--;
      if (depth == 0) return (i, commas);
    } else if (ch == ',' && depth == 1) {
      commas.add(i);
    }
    i++;
  }
  return (n - 1, commas);
}

void main() {
  test('every scrollable in lib uses AppScrollView or Clip.none + ShadowSafeScrollClip', () {
    final libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue);

    final violations = <String>[];
    final scsvPattern = RegExp(r'\bSingleChildScrollView\s*\(');
    final rawSwitchPattern = RegExp(r'\b(?:CupertinoSwitch|Switch)\s*\(');
    final rawTimePickerPattern = RegExp(r'\bshowTimePicker\s*\(');
    final listViewPattern = RegExp(r'\bListView(?:\.(?:separated|builder))?\s*\(');
    final clipNoneArg = RegExp(r'^\s*clipBehavior\s*:\s*Clip\.none\b');
    final shadowSafeWrap = RegExp(r'ShadowSafeScrollClip\s*\([^)]*child\s*:\s*$');

    final files = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

    for (final file in files) {
      final rel = file.path.replaceAll('\\', '/');
      if (rel.endsWith('lib/design/components/app_scroll_view.dart')) continue;

      final content = file.readAsStringSync();

      for (final match in scsvPattern.allMatches(content)) {
        final line = '\n'.allMatches(content.substring(0, match.start)).length + 1;
        violations.add(
          '$rel:$line uses raw SingleChildScrollView (use AppScrollView instead)',
        );
      }

      for (final match in rawSwitchPattern.allMatches(content)) {
        final line = '\n'.allMatches(content.substring(0, match.start)).length + 1;
        violations.add(
          '$rel:$line uses raw Switch/CupertinoSwitch (use AppToggle instead)',
        );
      }

      for (final match in rawTimePickerPattern.allMatches(content)) {
        final line = '\n'.allMatches(content.substring(0, match.start)).length + 1;
        violations.add(
          '$rel:$line uses raw showTimePicker (use showAppTimePicker instead)',
        );
      }

      for (final match in listViewPattern.allMatches(content)) {
        final line = '\n'.allMatches(content.substring(0, match.start)).length + 1;
        final openIdx = content.indexOf('(', match.start);
        final (closeIdx, commas) = _scanCall(content, openIdx);

        var prev = openIdx + 1;
        var hasClipNone = false;
        for (final c in [...commas, closeIdx]) {
          final seg = content.substring(prev, c);
          if (clipNoneArg.hasMatch(seg)) {
            hasClipNone = true;
            break;
          }
          prev = c + 1;
        }
        if (!hasClipNone) {
          violations.add(
            '$rel:$line ListView is missing clipBehavior: Clip.none',
          );
        }

        final ctxStart = match.start > 200 ? match.start - 200 : 0;
        final prefix = content.substring(ctxStart, match.start);
        if (!shadowSafeWrap.hasMatch(prefix)) {
          violations.add(
            '$rel:$line ListView is not wrapped in ShadowSafeScrollClip',
          );
        }
      }
    }

    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
