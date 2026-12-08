// lib/design/components/app_button.dart
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.onPressed,
    this.type = EButtonType.primary,
    this.isExpanded = false,
    this.text,
    this.icon,
    this.tooltip,
    this.color,
  });

  final VoidCallback? onPressed;
  final EButtonType type;
  final bool isExpanded;
  final String? text;
  final IconData? icon;
  final String? tooltip;
  final Color? color;

  static bool get isIOS => GetPlatform.isIOS;

  @override
  Widget build(BuildContext context) {
    final button = _buildButton(context);

    return isExpanded
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }

  Widget _buildButton(BuildContext context) {
    final child = _buildContent(context);

    switch (type) {
      case EButtonType.primary:
        return _InteractivePrimaryButton(onPressed: onPressed, child: child);

      case EButtonType.neon:
        return _InteractiveNeonButton(onPressed: onPressed, child: child);

      case EButtonType.secondary:
        return _InteractiveSecondaryButton(onPressed: onPressed, child: child);

      case EButtonType.destructive:
        return _InteractiveDestructiveButton(
          onPressed: onPressed,
          child: child,
        );

      case EButtonType.tertiary:
      case EButtonType.text:
        return osTextButton(
          context: context,
          onPressed: onPressed,
          child: child,
          color: color,
        );

      case EButtonType.icon:
        return osIconButton(
          context: context,
          onPressed: onPressed,
          icon: icon!,
          tooltip: tooltip,
          color: color,
        );

      case EButtonType.google:
        return _InteractiveGoogleButton(onPressed: onPressed, child: child);
    }
  }

  Widget _buildContent(BuildContext context) {
    if (type == EButtonType.google) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppImage.asset(
            Design.media.googleLogo,
            height: Design.spacing.iconMedium,
            width: Design.spacing.iconMedium,
          ),
          SizedBox(width: Design.spacing.sm),
          Text(
            text ?? AppLocales.auth.initial.continueWithGoogle.tr,
            style: Design.typo.bodyMedium,
          ),
        ],
      );
    }

    if (icon != null && text != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon),
          SizedBox(width: Design.spacing.sm),
          Flexible(
            child: Text(
              text!,
              style: Design.typo.button,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }

    return Text(
      text ?? '',
      style: Design.typo.button,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  static Widget osTextButton({
    BuildContext? context,
    required VoidCallback? onPressed,
    required Widget child,
    Color? color,
  }) {
    final theme = context != null ? Theme.of(context) : Get.theme;
    if (isIOS) {
      return CupertinoButton(
        onPressed: onPressed,
        padding: EdgeInsets.symmetric(
          horizontal: Design.spacing.sm,
          vertical: Design.spacing.sm,
        ),
        child: DefaultTextStyle(
          style: Design.typo.labelLarge.copyWith(
            color: color ?? theme.colorScheme.primary,
          ),
          child: child,
        ),
      );
    }
    return TextButton(
      onPressed: onPressed,
      style: color == null
          ? Design.styles.buttonText
          : Design.styles.buttonText.copyWith(
              foregroundColor: WidgetStatePropertyAll<Color?>(color),
            ),
      child: child,
    );
  }

  static Widget osIconButton({
    BuildContext? context,
    required VoidCallback? onPressed,
    required IconData icon,
    String? tooltip,
    Color? color,
  }) {
    final theme = context != null ? Theme.of(context) : Get.theme;
    final iconColor = color ?? theme.colorScheme.onSurface;
    if (isIOS) {
      return CupertinoButton(
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        child: Icon(icon, color: iconColor),
      );
    }
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, color: iconColor),
      tooltip: tooltip,
    );
  }

}

/// Google sign-in button in the neumo language: same-tone soft surface with
/// the logo + label; presses scale down like the other interactive types.
class _InteractiveGoogleButton extends StatefulWidget {
  const _InteractiveGoogleButton({
    required this.onPressed,
    required this.child,
  });

  final VoidCallback? onPressed;
  final Widget child;

  @override
  State<_InteractiveGoogleButton> createState() =>
      _InteractiveGoogleButtonState();
}

class _InteractiveGoogleButtonState extends State<_InteractiveGoogleButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null;
    final colors = context.colors;

    return AnimatedScale(
      scale: (_isPressed && isEnabled) ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      // Pressing sinks the surface into the page rather than just dimming it.
      child: AppNeumoSurface(
        depth: (_isPressed && isEnabled)
            ? ENeumoDepth.inset
            : ENeumoDepth.raised,
        soft: true,
        radius: 999,
        padding: EdgeInsets.zero,
        height: Design.spacing.buttonHeight,
        width: double.infinity,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onPressed,
            onHighlightChanged: (highlighted) {
              if (isEnabled) setState(() => _isPressed = highlighted);
            },
            borderRadius: BorderRadius.circular(999),
            child: Center(
              child: DefaultTextStyle(
                style: Design.typo.bodyMedium.copyWith(
                  color: colors.textPrimary,
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive Primary Button with crisp solid idle state and touch Press & Hold neon glow reaction
class _InteractivePrimaryButton extends StatefulWidget {
  const _InteractivePrimaryButton({
    required this.onPressed,
    required this.child,
  });

  final VoidCallback? onPressed;
  final Widget child;

  @override
  State<_InteractivePrimaryButton> createState() =>
      _InteractivePrimaryButtonState();
}

class _InteractivePrimaryButtonState extends State<_InteractivePrimaryButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null;
    final colors = context.colors;

    return GestureDetector(
      onTapDown: isEnabled ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: isEnabled ? (_) => setState(() => _isPressed = false) : null,
      onTapCancel: isEnabled ? () => setState(() => _isPressed = false) : null,
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: (_isPressed && isEnabled) ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: AppNeumoSurface(
          radius: 999,
          depth: (_isPressed && isEnabled)
              ? ENeumoDepth.inset
              : ENeumoDepth.raised,
          color: isEnabled ? null : colors.neumo,
          gradient: isEnabled
              ? colors.neumoPrimaryGradient(pressed: _isPressed)
              : null,
          shadows: isEnabled
              ? (_isPressed
                  ? colors.neumoPrimaryInsetShadow
                  : colors.neumoPrimaryShadow)
              : null,
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.xl,
            vertical: Design.spacing.md,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: Design.spacing.buttonHeight - Design.spacing.md * 2,
            ),
            child: Center(
              child: DefaultTextStyle(
                style: Design.typo.button.copyWith(
                  color: isEnabled ? colors.onPrimary : colors.textMuted,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
                child: IconTheme(
                  data: IconThemeData(
                    color: isEnabled ? colors.onPrimary : colors.textMuted,
                    size: Design.spacing.iconSmall,
                  ),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive Neon Button with touch Press & Hold animated glow reaction
class _InteractiveNeonButton extends StatefulWidget {
  const _InteractiveNeonButton({required this.onPressed, required this.child});

  final VoidCallback? onPressed;
  final Widget child;

  @override
  State<_InteractiveNeonButton> createState() => _InteractiveNeonButtonState();
}

class _InteractiveNeonButtonState extends State<_InteractiveNeonButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null;

    return AnimatedScale(
      scale: (_isPressed && isEnabled) ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      // Idle is a raised neumo surface; pressing lights it up in brand green,
      // so the glow - not depth - carries the active state here.
      child: (_isPressed && isEnabled)
          ? AppNeumoSurface(
              depth: ENeumoDepth.inset,
              radius: 999,
              gradient: context.colors.neumoPrimaryGradient(pressed: true),
              shadows: context.colors.neumoPrimaryInsetShadow,
              padding: EdgeInsets.zero,
              child: _buildBody(context),
            )
          : AppNeumoSurface(
              soft: true,
              radius: 999,
              padding: EdgeInsets.zero,
              child: _buildBody(context),
            ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final isEnabled = widget.onPressed != null;
    final lit = _isPressed && isEnabled;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onPressed,
        onHighlightChanged: (highlighted) {
          if (isEnabled) {
            setState(() => _isPressed = highlighted);
          }
        },
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.xl,
            vertical: Design.spacing.md,
          ),
          child: Center(
            child: DefaultTextStyle(
              style: Design.typo.button.copyWith(
                color: lit ? Design.colors.glowWhite : context.colors.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
              child: IconTheme(
                data: IconThemeData(
                  color: lit ? Design.colors.glowWhite : context.colors.primary,
                  size: Design.spacing.iconSmall,
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft-UI pill secondary button: extruded from page clay, sinks on press.
class _InteractiveSecondaryButton extends StatefulWidget {
  const _InteractiveSecondaryButton({
    required this.onPressed,
    required this.child,
  });

  final VoidCallback? onPressed;
  final Widget child;

  @override
  State<_InteractiveSecondaryButton> createState() =>
      _InteractiveSecondaryButtonState();
}

class _InteractiveSecondaryButtonState
    extends State<_InteractiveSecondaryButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null;
    final colors = context.colors;
    final fgColor = isEnabled
        ? colors.primary
        : colors.textMuted.withValues(alpha: 0.7);

    return GestureDetector(
      onTapDown: isEnabled ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: isEnabled ? (_) => setState(() => _isPressed = false) : null,
      onTapCancel: isEnabled ? () => setState(() => _isPressed = false) : null,
      onTap: widget.onPressed,
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: (_isPressed && isEnabled) ? 0.97 : 1.0,
        duration: Design.timers.short,
        curve: Curves.easeOutCubic,
        child: AppNeumoSurface(
          radius: 999,
          soft: true,
          depth: (_isPressed && isEnabled)
              ? ENeumoDepth.inset
              : ENeumoDepth.raised,
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.xl,
            vertical: Design.spacing.md,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: Design.spacing.buttonHeight - Design.spacing.md * 2,
            ),
            child: Center(
              child: DefaultTextStyle(
                style: Design.typo.button.copyWith(
                  color: fgColor,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
                child: IconTheme(
                  data: IconThemeData(
                    color: fgColor,
                    size: Design.spacing.iconSmall,
                  ),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft-UI pill destructive action button: error-tinted clay surface.
class _InteractiveDestructiveButton extends StatefulWidget {
  const _InteractiveDestructiveButton({
    required this.onPressed,
    required this.child,
  });

  final VoidCallback? onPressed;
  final Widget child;

  @override
  State<_InteractiveDestructiveButton> createState() =>
      _InteractiveDestructiveButtonState();
}

class _InteractiveDestructiveButtonState
    extends State<_InteractiveDestructiveButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null;
    final colors = context.colors;
    final fgColor = isEnabled
        ? colors.error
        : colors.error.withValues(alpha: 0.45);
    final fillColor = Color.alphaBlend(
      colors.error.withValues(alpha: colors.isDark ? 0.16 : 0.10),
      colors.neumo,
    );

    return GestureDetector(
      onTapDown: isEnabled ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: isEnabled ? (_) => setState(() => _isPressed = false) : null,
      onTapCancel: isEnabled ? () => setState(() => _isPressed = false) : null,
      onTap: widget.onPressed,
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: (_isPressed && isEnabled) ? 0.97 : 1.0,
        duration: Design.timers.short,
        curve: Curves.easeOutCubic,
        child: AppNeumoSurface(
          radius: 999,
          soft: true,
          color: fillColor,
          depth: (_isPressed && isEnabled)
              ? ENeumoDepth.inset
              : ENeumoDepth.raised,
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.xl,
            vertical: Design.spacing.md,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: Design.spacing.buttonHeight - Design.spacing.md * 2,
            ),
            child: Center(
              child: DefaultTextStyle(
                style: Design.typo.button.copyWith(
                  color: fgColor,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
                child: IconTheme(
                  data: IconThemeData(
                    color: fgColor,
                    size: Design.spacing.iconSmall,
                  ),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
