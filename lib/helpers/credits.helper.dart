// lib/helpers/credits.helper.dart
import 'money.helper.dart';

/// Shared formatter for credit quantities across badges, plan cards, and rows.
///
/// Rule:
/// - Whole integers omit decimals (`480`, `5,760`, `0`).
/// - Magnitudes under 10 (single digit) use up to 4 decimal places (`9.4998`).
/// - Magnitudes 10 to < 100 (two digits) use up to 3 decimal places (`12.346`).
/// - Magnitudes of 100 or more use up to 2 decimal places (`100.46`).
String formatCredits(double value) {
  if (!value.isFinite) return '0';

  final magnitude = value.abs();
  final decimals = magnitude >= 100
      ? 2
      : magnitude >= 10
      ? 3
      : 4;
  final rounded = double.parse(value.toStringAsFixed(decimals));
  if (rounded == 0) return '0';
  if (rounded == rounded.roundToDouble()) {
    return withThousandsSeparator(rounded.round());
  }

  final fixed = rounded.abs().toStringAsFixed(decimals);
  final trimmed = fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  final dotIndex = trimmed.indexOf('.');
  final sign = rounded < 0 ? '-' : '';
  if (dotIndex < 0) {
    return '$sign${withThousandsSeparator(int.parse(trimmed))}';
  }

  final intPart = int.parse(trimmed.substring(0, dotIndex));
  final fracPart = trimmed.substring(dotIndex);
  return '$sign${withThousandsSeparator(intPart)}$fracPart';
}
