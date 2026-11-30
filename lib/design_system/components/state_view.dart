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
            _MaxWidth(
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

/// Limits its child to [maxWidth], also when asked for its intrinsic height.
///
/// A `ConstrainedBox(maxWidth:)` measures its child's intrinsic height at
/// the full incoming width, so a `SliverFillRemaining` sized from it is too
/// short for a message that wraps more in [maxWidth], and the state
/// overflows instead of scrolling.
class _MaxWidth extends SingleChildRenderObjectWidget {
  const new({required this.maxWidth, required super.child});

  final double maxWidth;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMaxWidth(maxWidth);

  @override
  void updateRenderObject(BuildContext context, _RenderMaxWidth renderObject) {
    renderObject.maxWidth = maxWidth;
  }
}

class _RenderMaxWidth extends RenderConstrainedBox {
  new(double maxWidth)
    : super(additionalConstraints: BoxConstraints(maxWidth: maxWidth));

  double get maxWidth => additionalConstraints.maxWidth;

  set maxWidth(double value) {
    additionalConstraints = BoxConstraints(maxWidth: value);
  }

  double _clamp(double width) => width.isFinite
      ? additionalConstraints.constrainWidth(width)
      : additionalConstraints.maxWidth;

  @override
  double computeMinIntrinsicHeight(double width) =>
      super.computeMinIntrinsicHeight(_clamp(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      super.computeMaxIntrinsicHeight(_clamp(width));
}
