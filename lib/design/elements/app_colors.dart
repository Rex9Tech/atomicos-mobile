// lib/design/elements/app_colors.dart
import 'package:flutter/material.dart';

/// RexOne Design System Colors - Unified with Rex9 Design System.
/// Provides pure brand, semantic, day (light), night (dark), and glassmorphic tokens.
class AppColors {
  const AppColors();

  // ===== BRAND (AtomicOS Green Palette) =====
  Color get primary => const Color(0xFF22C55E);
  Color get primaryLight => const Color(0xFF4ADE80);
  Color get primaryDark => const Color(0xFF15803D);
  Color get secondary => const Color(0xFF34D399);
  Color get accent => const Color(0xFF166534);

  // ===== NEON GLOW COLORS =====
  Color get glowWhite => const Color(0xFFF0FDF4);
  Color get glowRuby => const Color(0xFF14532D);

  // ===== SEMANTIC (Unified across Light & Dark) =====
  Color get success => const Color(0xFF10B981);
  Color get warning => const Color(0xFFF59E0B);
  Color get error => const Color(0xFFEF4444);
  Color get info => const Color(0xFF38BDF8);

  // ===== DAY THEME (Light Mode) =====
  AppDayColors get day => const AppDayColors();

  // ===== NIGHT THEME (Dark Mode - AtomicOS Deep Forest) =====
  AppNightColors get night => const AppNightColors();

  // ===== GLASSMORPHISM =====
  AppGlassColors get glass => const AppGlassColors();

  // ===== GRADIENTS & SHADOWS =====
  GradientColors get gradient => const GradientColors();
  Shadows get shadows => const Shadows();
}

class AppDayColors {
  const AppDayColors();

  // Soft-UI clay: a cool mid-gray so white highlights and cool shades both
  // read when raised surfaces share this exact tone.
  Color get background => const Color(0xFFE8ECF1);
  // Material surface tokens stay a hair lighter for non-neumo chrome.
  Color get surface => const Color(0xFFF4F6F9);
  Color get card => const Color(0xFFF4F6F9);
  Color get border => const Color(0xFFDCE1E8);
  Color get divider => const Color(0xFFE4E8EE);
  Color get textPrimary => const Color(0xFF111827);
  Color get textSecondary => const Color(0xFF4B5563);
  Color get textMuted => const Color(0xFF9CA3AF);
}

class AppNightColors {
  const AppNightColors();

  // Soft-UI dark base: lifted slate so dual shadows and surfaces share one
  // cohesive palette across sheets, dialogs, and cards.
  Color get background => const Color(0xFF2F3642);
  Color get surface => const Color(0xFF282E39);
  Color get card => const Color(0xFF353D4B);
  Color get border => const Color(0xFF424B5B);
  Color get divider => const Color(0xFF3B4352);
  Color get textPrimary => const Color(0xFFFFFFFF);
  Color get textSecondary => const Color(0xFFC9D2DF);
  Color get textMuted => const Color(0xFF8E99AA);
}

class AppGlassColors {
  const AppGlassColors();

  Color get nav => const Color(0xBF242934);
  Color get card => const Color(0x7A282E39);
  Color get cardHover => const Color(0xA6353D4B);
  Color get form => const Color(0xB3282E39);
  Color get project => const Color(0x99242934);
  Color get border => const Color(0x47424B5B);
  Color get borderHover => const Color(0x8C22C55E);
  Color get tag => const Color(0xA622C55E);
  Color get tagBg => const Color(0x1422C55E);
}

class GradientColors {
  const GradientColors();
  final AppColors _colors = const AppColors();

  LinearGradient get primary => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_colors.primary, _colors.secondary],
  );

  LinearGradient get success => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_colors.success, const Color(0xFF34D399)],
  );

  LinearGradient get error => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_colors.error, const Color(0xFFF87171)],
  );
}

class Shadows {
  const Shadows();

  List<BoxShadow> get sm => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.05),
      blurRadius: 10,
      offset: const Offset(0, 2),
    ),
  ];

  List<BoxShadow> get md => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.08),
      blurRadius: 20,
      offset: const Offset(0, 4),
    ),
  ];

  List<BoxShadow> get lg => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.12),
      blurRadius: 30,
      offset: const Offset(0, 8),
    ),
  ];

  List<BoxShadow> get neon => const [
    BoxShadow(color: Color(0xFF22C55E), blurRadius: 8),
    BoxShadow(color: Color(0xFF15803D), blurRadius: 25),
  ];

  List<BoxShadow> get neonLg => const [
    BoxShadow(color: Color(0xFF22C55E), blurRadius: 8),
    BoxShadow(color: Color(0xFF15803D), blurRadius: 25),
    BoxShadow(color: Color(0xFF14532D), blurRadius: 50),
  ];

  List<BoxShadow> get glassCard => const [
    BoxShadow(color: Color(0x5922C55E), blurRadius: 30, offset: Offset(0, 6)),
  ];

  List<BoxShadow> get glassHover => const [
    BoxShadow(color: Color(0x7322C55E), blurRadius: 32, offset: Offset(0, 8)),
  ];
}
