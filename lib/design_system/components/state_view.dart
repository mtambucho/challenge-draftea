import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/components/primary_button.dart';
import 'package:pokedex/design_system/theme/app_palette.dart';
import 'package:pokedex/design_system/tokens/app_spacing.dart';

/// The action button of a [StateView].
typedef StateViewAction = ({
  String label,
  IconData icon,
  VoidCallback onPressed,
});

/// A full-area message for empty and error states: an icon in coloured
/// rings, a title, a line of copy and an optional action.
class StateView extends StatelessWidget {
  const new({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    this.action,
    super.key,
  });

  final IconData icon;

  /// Colour of the icon disc; the rings use it with transparency.
  final Color color;
  final String title;
  final String message;
  final StateViewAction? action;

  static const double _outerRing = 176;
  static const double _innerRing = 124;
  static const double _disc = 80;
  static const double _iconSize = 40;
  static const double _messageMaxWidth = 290;
  static const double _outerRingAlpha = 0.06;
  static const double _innerRingAlpha = 0.12;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final action = this.action;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxxl,
        AppSpacing.xxl,
        AppSpacing.xxxl,
        AppSpacing.xxxl,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: _Disc(
                size: _outerRing,
                color: color.withValues(alpha: _outerRingAlpha),
                child: _Disc(
                  size: _innerRing,
                  color: color.withValues(alpha: _innerRingAlpha),
                  child: _Disc(
                    size: _disc,
                    color: color,
                    child: Icon(icon, size: _iconSize, color: palette.onAccent),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _MaxWidthBox(
              maxWidth: _messageMaxWidth,
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.xxl),
              PrimaryButton(
                label: action.label,
                icon: action.icon,
                onPressed: action.onPressed,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Disc extends StatelessWidget {
  const new({required this.size, required this.color, required this.child});

  final double size;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: child,
    );
  }
}

/// Limits its child to [maxWidth], also when its intrinsic height is
/// measured.
///
/// A [ConstrainedBox] measures the child at the full incoming width, so a
/// message that wraps at [maxWidth] reports fewer lines than it shows. A
/// `SliverFillRemaining(hasScrollBody: false)` then makes the state too
/// short and it overflows when the space left is small.
class _MaxWidthBox extends SingleChildRenderObjectWidget {
  const new({required this.maxWidth, super.child});

  final double maxWidth;

  @override
  RenderConstrainedBox createRenderObject(BuildContext context) =>
      _RenderMaxWidthBox(maxWidth);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMaxWidthBox renderObject,
  ) {
    renderObject.additionalConstraints = BoxConstraints(maxWidth: maxWidth);
  }
}

class _RenderMaxWidthBox extends RenderConstrainedBox {
  new(double maxWidth)
    : super(additionalConstraints: BoxConstraints(maxWidth: maxWidth));

  double _limit(double width) =>
      math.min(width, additionalConstraints.maxWidth);

  @override
  double computeMinIntrinsicHeight(double width) =>
      super.computeMinIntrinsicHeight(_limit(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      super.computeMaxIntrinsicHeight(_limit(width));
}
