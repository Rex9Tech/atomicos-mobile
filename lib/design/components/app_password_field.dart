// lib/design/components/app_password_field.dart
import 'package:flutter/material.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

/// A 6-digit password field with consistent styling across the app.
/// Strictly masked with asterisks (*) for enhanced security.
class AppPasswordField extends StatelessWidget {
  const AppPasswordField({
    super.key,
    required this.pinController,
    this.onChanged,
    this.onCompleted,
    this.enabled = true,
    this.obscureText = true,
    this.error,
  });

  final PinInputController pinController;
  final Function(String)? onChanged;
  final Function(String)? onCompleted;
  final bool enabled;
  final bool obscureText;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final spacing = Design.spacing.sm;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: Design.spacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              // Six cells plus five gaps must fit the row. Fixed 48px cells
              // overflowed narrow screens by ~6px, so derive the cell width
              // from the available space and cap it at the design's 48px.
              var cellWidth = 48.0;
              if (constraints.hasBoundedWidth) {
                final available = constraints.maxWidth - spacing * 5;
                cellWidth = (available / 6).clamp(32.0, 48.0).toDouble();
              }

              return MaterialPinField(
                length: 6,
                pinController: pinController,
                enabled: enabled,
                obscureText: obscureText,
                blinkWhenObscuring: false,
                onChanged: onChanged,
                onCompleted: onCompleted,
                theme: MaterialPinTheme(
                  obscuringCharacter: '*',
                  shape: MaterialPinShape.outlined,
                  cellSize: Size(cellWidth, 56),
                  spacing: spacing,
                  borderRadius: BorderRadius.circular(
                    Design.spacing.radiusMedium,
                  ),
                  borderWidth: 1.2,
                  focusedBorderWidth: 1.6,
                  // Neumo cells: same-tone raised surfaces (soft dual shadow,
                  // no hairline at rest); focus keeps a primary ring.
                  boxShadows: context.colors.neumoShadowSoft,
                  focusedBoxShadows: context.colors.neumoShadowSoft,
                  borderColor: Colors.transparent,
                  focusedBorderColor: context.colors.primary,
                  filledBorderColor: Colors.transparent,
                  completeBorderColor: Colors.transparent,
                  fillColor: context.colors.neumo,
                  focusedFillColor: context.colors.neumo,
                  filledFillColor: context.colors.neumo,
                  completeFillColor: context.colors.neumo,
                  cursorColor: context.colors.primary,
                  errorColor: context.colors.error,
                  textStyle: context.typo.headline3.copyWith(
                    fontWeight: FontWeight.bold,
                    color: context.colors.textPrimary,
                  ),
                  completeTextStyle: context.typo.headline3.copyWith(
                    fontWeight: FontWeight.bold,
                    color: context.colors.textPrimary,
                  ),
                  entryAnimation: MaterialPinAnimation.scale,
                  animationDuration: Design.timers.short,
                  errorAnimationDuration: Design.timers.medium,
                  enableErrorShake: true,
                ),
              );
            },
          ),
          if (error != null) ...[
            SizedBox(height: Design.spacing.xs),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: Design.spacing.xs),
              child: Text(
                error!,
                style: context.typo.caption.copyWith(
                  color: context.colors.error,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
