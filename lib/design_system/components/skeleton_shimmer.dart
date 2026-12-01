import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/tokens/app_motion.dart';

/// The single shimmer of the app (spec, F7 A2).
///
/// It owns the only shimmer [AnimationController]. Every `SkeletonBox` below
/// it paints the same diagonal band, in phase, in the coordinates of this
/// widget, so the band sweeps across all the skeletons on screen at once.
///
/// The controller only runs while at least one animated skeleton is
/// mounted: with no skeleton on screen, nothing ticks. Skeletons do not join
/// it when the platform asks to reduce motion, so they stay static.
///
/// It goes once, above the navigator (`MaterialApp.builder`).
class SkeletonShimmer extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  /// The shimmer above [context], if any.
  static SkeletonShimmerScope? maybeOf(BuildContext context) {
    return context
        .getInheritedWidgetOfExactType<_SkeletonShimmerInherited>()
        ?.scope;
  }

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

/// What a skeleton needs from the shimmer: the shared animation, the area
/// the band sweeps over, and a way to say it is on screen.
abstract interface class SkeletonShimmerScope {
  /// Progress of the sweep, from 0 to 1, repeating.
  Animation<double> get animation;

  /// The area the band sweeps over, once laid out.
  RenderBox? get area;

  /// A skeleton is on screen: the animation runs while there is at least one.
  void join();

  /// A skeleton left the screen.
  void leave();
}

class _SkeletonShimmerState extends State<SkeletonShimmer>
    with SingleTickerProviderStateMixin
    implements SkeletonShimmerScope {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.shimmer,
  );
  int _members = 0;

  @override
  Animation<double> get animation => _controller;

  @override
  RenderBox? get area {
    final box = context.findRenderObject();
    return box is RenderBox && box.hasSize ? box : null;
  }

  @override
  void join() {
    if (_members++ == 0) _controller.repeat();
  }

  @override
  void leave() {
    if (--_members == 0) _controller.stop();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SkeletonShimmerInherited(scope: this, child: widget.child);
  }
}

class _SkeletonShimmerInherited extends InheritedWidget {
  const new({required this.scope, required super.child});

  final SkeletonShimmerScope scope;

  @override
  bool updateShouldNotify(_SkeletonShimmerInherited oldWidget) =>
      scope != oldWidget.scope;
}

/// Paints a rounded block of [color] and, when [shimmer] is set, the shared
/// band on top of it. It repaints on every tick without rebuilding.
class SkeletonShimmerPaint extends LeafRenderObjectWidget {
  const new({
    required this.color,
    required this.radius,
    required this.shimmer,
    super.key,
  });

  final Color color;
  final double radius;

  /// The shimmer to join, or null for a static block.
  final SkeletonShimmerScope? shimmer;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return RenderSkeletonShimmer(
      color: color,
      radius: radius,
      shimmer: shimmer,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderSkeletonShimmer renderObject,
  ) {
    renderObject
      ..color = color
      ..radius = radius
      ..shimmer = shimmer;
  }
}

/// The render object of [SkeletonShimmerPaint].
class RenderSkeletonShimmer extends RenderBox {
  new({required this._color, required this._radius, required this._shimmer});

  static const _bandStops = <double>[0.35, 0.5, 0.65];

  Color _color;
  Color get color => _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  double _radius;
  double get radius => _radius;
  set radius(double value) {
    if (value == _radius) return;
    _radius = value;
    markNeedsPaint();
  }

  SkeletonShimmerScope? _shimmer;
  SkeletonShimmerScope? get shimmer => _shimmer;
  set shimmer(SkeletonShimmerScope? value) {
    if (value == _shimmer) return;
    if (attached) _leave();
    _shimmer = value;
    if (attached) _join();
    markNeedsPaint();
  }

  void _join() {
    final shimmer = _shimmer;
    if (shimmer == null) return;
    shimmer
      ..join()
      ..animation.addListener(markNeedsPaint);
  }

  void _leave() {
    final shimmer = _shimmer;
    if (shimmer == null) return;
    shimmer.animation.removeListener(markNeedsPaint);
    shimmer.leave();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _join();
  }

  @override
  void detach() {
    _leave();
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    return Size(
      constraints.hasBoundedWidth ? constraints.maxWidth : constraints.minWidth,
      constraints.hasBoundedHeight
          ? constraints.maxHeight
          : constraints.minHeight,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final rrect = RRect.fromRectAndRadius(
      offset & size,
      Radius.circular(_radius),
    );
    final canvas = context.canvas..drawRRect(rrect, Paint()..color = _color);
    final band = _band();
    if (band == null) return;
    final colour = Colors.white.withValues(alpha: AppMotion.shimmerBandAlpha);
    final clear = colour.withValues(alpha: 0);
    final centre = offset + band.centre;
    final shader = ui.Gradient.linear(
      centre - band.direction * band.halfLength,
      centre + band.direction * band.halfLength,
      [clear, colour, clear],
      _bandStops,
    );
    canvas.drawRRect(rrect, Paint()..shader = shader);
  }

  /// Centre of the band, in global coordinates, or null when this box does
  /// not shimmer. Every box under the same shimmer gives the same centre:
  /// that is what keeps them in phase.
  @visibleForTesting
  Offset? get debugBandCentre {
    final band = _band();
    return band == null ? null : localToGlobal(band.centre);
  }

  /// The band, laid out over the whole shimmer area and moved along the
  /// sweep. Its centre is in the coordinates of this box.
  ({Offset centre, Offset direction, double halfLength})? _band() {
    final shimmer = _shimmer;
    final area = shimmer?.area;
    if (shimmer == null || area == null || !attached) return null;
    // Where the area starts, seen from this box.
    final areaOrigin = -localToGlobal(Offset.zero, ancestor: area);
    final width = area.size.width;
    final height = area.size.height;
    // A CSS angle: 0° points up and grows clockwise.
    const angle = AppMotion.shimmerBandAngle * math.pi / 180;
    final direction = Offset(math.sin(angle), -math.cos(angle));
    final sweep = (shimmer.animation.value * 2 - 1) * width;
    return (
      centre: areaOrigin + Offset(width / 2 + sweep, height / 2),
      direction: direction,
      halfLength:
          (width * direction.dx.abs() + height * direction.dy.abs()) / 2,
    );
  }
}
