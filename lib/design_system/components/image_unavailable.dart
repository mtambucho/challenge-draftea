import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';

/// Missing image treatment from `V2_S_Detail_ImageError`:
/// a dashed ring and a label.
class ImageUnavailable extends StatelessWidget {
  const new({required this.label, super.key});
  final String label;
  static const double _iconSize = 64;
  static const double _discSize = 168;
  static const double _discAlpha = 0.30;
  static const double _strokeAlpha = 0.5;
  static const double _labelAlpha = 0.72;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Flexible(
        child: ExcludeSemantics(
          child: SizedBox.square(
            dimension: _discSize,
            child: CustomPaint(
              painter: _DashedRing(
                fill: context.palette.bg.withValues(alpha: _discAlpha),
                stroke: context.palette.text.withValues(alpha: _strokeAlpha),
              ),
              child: const Icon(Icons.hide_image_outlined, size: _iconSize),
            ),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: context.palette.bg.withValues(alpha: _labelAlpha),
          borderRadius: BorderRadius.circular(AppRadius.line),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ],
  );
}

class _DashedRing extends CustomPainter {
  const new({required this.fill, required this.stroke});
  final Color fill;
  final Color stroke;
  static const double _strokeWidth = 2;
  static const double _dash = 0.06;
  static const double _step = 0.10;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: math.min(size.width, size.height) / 2 - _strokeWidth / 2,
    );
    canvas.drawOval(rect, Paint()..color = fill);
    final border = Paint()
      ..color = stroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;
    for (var angle = 0.0; angle < math.pi * 2; angle += _step) {
      canvas.drawArc(rect, angle, _dash, false, border);
    }
  }

  @override
  bool shouldRepaint(_DashedRing oldDelegate) =>
      fill != oldDelegate.fill || stroke != oldDelegate.stroke;
}
