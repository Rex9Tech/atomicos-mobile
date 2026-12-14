// lib/design/components/app_neumo_menu_button.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:atomicos_mobile/design/design.dart';

/// Single menu entry inside [AppNeumoMenuButton].
class AppNeumoMenuItem<T> {
  const AppNeumoMenuItem({
    required this.value,
    required this.label,
    this.leading,
  });

  final T value;
  final String label;
  final Widget? leading;
}

/// Right-aligned neumorphic overlay dropdown matching the active light/dark
/// theme surface, replacing flat unstyled Material [PopupMenuButton]s.
class AppNeumoMenuButton<T> extends StatelessWidget {
  const AppNeumoMenuButton({
    super.key,
    required this.items,
    required this.onSelected,
    required this.child,
    this.selectedValue,
    this.minWidth = 200,
    this.maxWidth = 264,
    this.enabled = true,
  });

  final List<AppNeumoMenuItem<T>> items;
  final T? selectedValue;
  final ValueChanged<T> onSelected;
  final Widget child;
  final double minWidth;
  final double maxWidth;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled && items.isNotEmpty ? () => _openMenu(context) : null,
      child: child,
    );
  }

  Future<void> _openMenu(BuildContext context) async {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox) return;
    final overlay = Navigator.of(context).overlay?.context.findRenderObject();
    if (overlay is! RenderBox) return;

    HapticFeedback.selectionClick();
    final offset = renderObject.localToGlobal(Offset.zero, ancestor: overlay);
    final triggerRect = offset & renderObject.size;
    final chosen = await Navigator.of(context).push<T>(
      _NeumoMenuRoute<T>(
        triggerRect: triggerRect,
        items: items,
        selectedValue: selectedValue,
        minWidth: minWidth,
        maxWidth: maxWidth,
      ),
    );
    if (chosen != null) {
      onSelected(chosen);
    }
  }
}

class _NeumoMenuRoute<T> extends PopupRoute<T> {
  _NeumoMenuRoute({
    required this.triggerRect,
    required this.items,
    required this.selectedValue,
    required this.minWidth,
    required this.maxWidth,
  });

  final Rect triggerRect;
  final List<AppNeumoMenuItem<T>> items;
  final T? selectedValue;
  final double minWidth;
  final double maxWidth;

  @override
  Color? get barrierColor => Colors.black.withValues(alpha: 0.14);

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 180);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 140);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final media = MediaQuery.of(context);
    final screenWidth = media.size.width;
    final screenHeight = media.size.height;
    const screenMargin = 12.0;

    final menuWidth = maxWidth.clamp(minWidth, screenWidth - screenMargin * 2);
    final rightEdge = (screenWidth - triggerRect.right).clamp(
      screenMargin,
      screenWidth - menuWidth - screenMargin,
    );

    final estimatedHeight = (items.length * 46.0 + 12.0).clamp(48.0, 320.0);
    final roomBelow =
        screenHeight - triggerRect.bottom - media.padding.bottom - screenMargin;
    final roomAbove = triggerRect.top - media.padding.top - screenMargin;
    final openAbove = roomBelow < estimatedHeight && roomAbove > roomBelow;

    final double? top = openAbove
        ? null
        : (triggerRect.bottom + 6).clamp(
            media.padding.top + screenMargin,
            screenHeight - screenMargin - 64,
          );
    final double? bottom = openAbove
        ? (screenHeight - triggerRect.top + 6).clamp(
            media.padding.bottom + screenMargin,
            screenHeight - screenMargin - 64,
          )
        : null;

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return Stack(
      children: [
        Positioned(
          top: top,
          bottom: bottom,
          right: rightEdge,
          child: FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              alignment: openAbove
                  ? Alignment.bottomRight
                  : Alignment.topRight,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: minWidth,
                  maxWidth: menuWidth,
                  maxHeight: 320,
                ),
                child: _NeumoMenuCard<T>(
                  items: items,
                  selectedValue: selectedValue,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NeumoMenuCard<T> extends StatelessWidget {
  const _NeumoMenuCard({
    required this.items,
    required this.selectedValue,
  });

  final List<AppNeumoMenuItem<T>> items;
  final T? selectedValue;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Material(
      type: MaterialType.transparency,
      child: AppNeumoSurface(
        radius: Design.spacing.radiusLarge,
        padding: EdgeInsets.symmetric(vertical: Design.spacing.xs + 2),
        child: AppScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 0.5,
                    color: colors.divider.withValues(alpha: 0.45),
                    indent: Design.spacing.md,
                    endIndent: Design.spacing.md,
                  ),
                _NeumoMenuRow<T>(
                  item: items[i],
                  selected: items[i].value == selectedValue,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NeumoMenuRow<T> extends StatelessWidget {
  const _NeumoMenuRow({
    required this.item,
    required this.selected,
  });

  final AppNeumoMenuItem<T> item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.of(context).pop<T>(item.value);
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: Design.spacing.md,
            vertical: Design.spacing.sm,
          ),
          child: Row(
            children: [
              if (item.leading != null) ...[
                item.leading!,
                SizedBox(width: Design.spacing.sm),
              ],
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.typo.bodyMedium.copyWith(
                    color: selected ? colors.primary : colors.textPrimary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (selected) ...[
                SizedBox(width: Design.spacing.sm),
                Icon(
                  Design.icons.check,
                  size: Design.spacing.iconSmall,
                  color: colors.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
