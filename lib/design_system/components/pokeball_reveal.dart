import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/theme/app_palette.dart';
import 'package:pokedex/design_system/tokens/app_motion.dart';

/// The Pokémon coming out of its Pokéball (spec, F7, A1; D32).
///
/// While [child] is null the Pokéball waits in the middle of the square,
/// shifting from side to side. When [child] arrives the Pokéball opens: its
/// two halves move apart along the seam and fade, light bursts out of them
/// (a flash and orbs shooting outwards), [child] grows out of the flash as a
/// white silhouette that fades into its colours, and a ring widens around it
/// while a few star sparkles shine, in [AppMotion.pokeballOpen]. Only
/// position, scale and opacity change: nothing turns.
///
/// The Pokéball always waits a moment before it opens, even when [child]
/// is ready from the start (an artwork already in the cache): until the
/// page transition ends and then for [AppMotion.pokeballMinWait]. Otherwise
/// the opening would run, unseen, during the transition.
///
/// With "reduce motion" on the Pokéball stands still and [child] replaces
/// it at once, with no flash and no wait. Tickers stop while the route is
/// covered.
class PokeballReveal extends StatefulWidget {
  const new({
    required this.size,
    this.child,
    this.silhouette = true,
    super.key,
  });

  /// Side of the square the Pokéball and [child] are drawn in.
  final double size;

  /// What comes out of the Pokéball; null while it is not ready.
  final Widget? child;

  /// Whether [child] comes out as a white silhouette first. Off for a
  /// placeholder, which has no shape worth lighting.
  final bool silhouette;

  static const asset = 'assets/images/pokeball.png';

  /// Width of the Pokéball relative to [size].
  static const double ballFraction = 0.5;

  /// Width over height of [asset] (384 × 471, shadow included), so the
  /// Pokéball takes its room before the image loads.
  static const double assetAspectRatio = 384 / 471;

  @override
  State<PokeballReveal> createState() => _PokeballRevealState();
}

class _PokeballRevealState extends State<PokeballReveal>
    with TickerProviderStateMixin {
  late final AnimationController _wobble = AnimationController(
    vsync: this,
    duration: AppMotion.pokeballWobble,
  );
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: AppMotion.pokeballOpen,
  );

  // One back-and-forth, then a rest: 0 → left → right → left → 0, still.
  late final Animation<Offset> _shift = _wobble.drive(
    TweenSequence<Offset>([
      _shiftStep(0, -1, 1),
      _shiftStep(-1, 1, 2),
      _shiftStep(1, -0.5, 2),
      _shiftStep(-0.5, 0, 1),
      TweenSequenceItem(tween: ConstantTween(Offset.zero), weight: 6),
    ]),
  );

  // The halves part at once and fade as the light bursts out of them.
  late final Animation<double> _part = _interval(0, 0.25);
  late final Animation<double> _halvesOut = _interval(0.15, 0.3);
  // The Pokémon grows out of the flash, first as a white silhouette.
  late final Animation<double> _childScale = _interval(
    0.2,
    0.6,
  ).drive(Tween(begin: _childStartScale, end: 1));
  late final Animation<double> _childOpacity = _interval(0.2, 0.35);
  late final Animation<double> _silhouetteOut = _interval(0.45, 0.75);

  // Built once, not on every frame of the opening.
  late final Animation<double> _halvesOpacity = ReverseAnimation(_halvesOut);
  late final Animation<double> _silhouetteOpacity = ReverseAnimation(
    _silhouetteOut,
  );
  late final Animation<Offset> _topOffset = _part.drive(
    Tween(begin: Offset.zero, end: _topPart),
  );
  late final Animation<Offset> _bottomOffset = _part.drive(
    Tween(begin: Offset.zero, end: _bottomPart),
  );

  static const double _childStartScale = 0.3;

  /// How far each half travels from the seam, relative to the Pokéball.
  static const Offset _topPart = Offset(-0.06, -0.32);
  static const Offset _bottomPart = Offset(0.03, 0.16);

  Animation<double> _interval(double begin, double end) => CurvedAnimation(
    parent: _open,
    curve: Interval(begin, end, curve: AppMotion.standard),
  );

  static TweenSequenceItem<Offset> _shiftStep(
    double from,
    double to,
    double weight,
  ) => TweenSequenceItem(
    tween: Tween(
      begin: Offset(from * AppMotion.pokeballWobbleShift, 0),
      end: Offset(to * AppMotion.pokeballWobbleShift, 0),
    ).chain(CurveTween(curve: AppMotion.pokeballWobbleCurve)),
    weight: weight,
  );

  /// Whether the Pokéball is still in its minimum wait: the child is held
  /// back until it ends.
  bool _holding = true;
  bool _holdStarted = false;
  Timer? _holdTimer;
  Animation<double>? _routeAnimation;

  /// What comes out of the Pokéball now: [PokeballReveal.child], once the
  /// wait is over.
  Widget? get _child => _holding ? null : widget.child;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_holdStarted) {
      _holdStarted = true;
      // After the first frame: during the first build of a pushed route,
      // `ModalRoute.of(context)?.animation` still reads as completed (seen
      // in the test of the transition), so the wait would not see it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startHold();
      });
    }
    _sync(arrived: _child != null && _open.isDismissed);
  }

  @override
  void didUpdateWidget(PokeballReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    final had = _holding ? null : oldWidget.child;
    if (_child == null && had != null) _open.value = 0;
    _sync(arrived: _child != null && had == null);
  }

  /// Waits for the page transition, if one is running, and then for
  /// [AppMotion.pokeballMinWait].
  void _startHold() {
    final route = ModalRoute.of(context)?.animation;
    if (route != null && !route.isCompleted) {
      _routeAnimation = route..addStatusListener(_onRouteStatus);
    } else {
      _holdTimer = Timer(AppMotion.pokeballMinWait, _release);
    }
  }

  void _onRouteStatus(AnimationStatus status) {
    if (!status.isCompleted) return;
    _routeAnimation?.removeStatusListener(_onRouteStatus);
    _routeAnimation = null;
    _holdTimer ??= Timer(AppMotion.pokeballMinWait, _release);
  }

  void _release() {
    _holdTimer = null;
    if (!mounted || !_holding) return;
    // Not while the page is leaving or covered: the opening would run
    // unseen. Checked again later; a page that goes away cancels it.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) {
      _holdTimer = Timer(AppMotion.pokeballMinWait, _release);
      return;
    }
    setState(() => _holding = false);
    _sync(arrived: _child != null);
  }

  /// Starts what the current state needs: the wobble while waiting, the
  /// opening when [arrived]. With reduce motion, everything at rest at its
  /// end.
  void _sync({required bool arrived}) {
    if (AppMotion.reduced(context)) {
      _holding = false;
      _wobble
        ..stop()
        ..value = 0;
      if (widget.child != null) _open.value = 1;
      return;
    }
    if (_child == null) {
      if (!_wobble.isAnimating) _wobble.repeat();
      return;
    }
    _wobble.stop();
    if (arrived) _open.forward(from: 0);
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _routeAnimation?.removeStatusListener(_onRouteStatus);
    _wobble.dispose();
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = _child;
    final ballWidth = widget.size * PokeballReveal.ballFraction;
    // Its own layer: the endless wobble and the opening repaint only the
    // square, not the scrolling detail around it.
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _open,
          builder: (context, _) {
            final opening = child != null && _open.isAnimating;
            return Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Behind the Pokémon: the flash, the ring and the orbs.
                if (opening) _Burst(progress: _open, size: widget.size),
                if (child != null)
                  FadeTransition(
                    opacity: _childOpacity,
                    child: ScaleTransition(
                      scale: _childScale,
                      child: SizedBox.expand(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            child,
                            // A white copy on top that fades: the Pokémon
                            // comes out as a silhouette of light.
                            if (opening && widget.silhouette)
                              ExcludeSemantics(
                                child: FadeTransition(
                                  key: const Key('pokeballReveal_silhouette'),
                                  opacity: _silhouetteOpacity,
                                  child: ColorFiltered(
                                    colorFilter: ColorFilter.mode(
                                      context.palette.text,
                                      BlendMode.srcATop,
                                    ),
                                    child: child,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (child == null || opening)
                  ExcludeSemantics(
                    child: SlideTransition(
                      key: const Key('pokeballReveal_ball'),
                      position: _shift,
                      child: FadeTransition(
                        opacity: _halvesOpacity,
                        child: SizedBox(
                          width: ballWidth,
                          height: ballWidth / PokeballReveal.assetAspectRatio,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              _Half(top: true, offset: _topOffset),
                              _Half(top: false, offset: _bottomOffset),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// One half of the Pokéball image, cut along its seam.
class _Half extends StatelessWidget {
  const new({required this.top, required this.offset});
  final bool top;
  final Animation<Offset> offset;

  @override
  Widget build(BuildContext context) => SlideTransition(
    position: offset,
    child: ClipPath(
      clipper: _SeamClipper(top: top),
      child: Image.asset(PokeballReveal.asset, fit: BoxFit.fill),
    ),
  );
}

/// Cuts the Pokéball image along the black band between its halves, which
/// is tilted in the picture.
class _SeamClipper extends CustomClipper<Path> {
  const new({required this.top});
  final bool top;

  // Where the seam meets the left and right edges of the image, as a
  // fraction of its height (`assets/images/pokeball.png`).
  static const double _left = 0.572;
  static const double _right = 0.308;

  @override
  Path getClip(Size size) {
    final left = Offset(0, size.height * _left);
    final right = Offset(size.width, size.height * _right);
    final edge = top ? 0.0 : size.height;
    return Path()
      ..moveTo(left.dx, left.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(size.width, edge)
      ..lineTo(0, edge)
      ..close();
  }

  @override
  bool shouldReclip(_SeamClipper oldClipper) => oldClipper.top != top;
}

/// The light out of the open Pokéball: a flash, orbs that shoot outwards,
/// a ring that widens around the Pokémon and a few star sparkles. Each part
/// only moves, scales and fades, over its own stretch of [progress].
class _Burst extends StatelessWidget {
  const new({required this.progress, required this.size});
  final Animation<double> progress;
  final double size;

  /// Directions of the orbs, in turns from the right, and how far each one
  /// goes, relative to the square.
  static const _orbs = [
    (0.02, 0.5),
    (0.13, 0.42),
    (0.27, 0.55),
    (0.38, 0.45),
    (0.52, 0.52),
    (0.63, 0.4),
    (0.76, 0.56),
    (0.88, 0.46),
  ];

  /// Where the sparkles shine, relative to the square's centre and size.
  static const _sparkles = [
    Offset(-0.42, -0.3),
    Offset(0.44, -0.12),
    Offset(0.3, 0.42),
  ];

  static const double _orbFraction = 0.14;
  static const double _flashFraction = 0.95;
  static const double _ringStroke = 6;
  static const double _sparkleFraction = 0.16;

  /// How far [t] is through the stretch from [begin] to [end], eased.
  static double _span(double t, double begin, double end) =>
      AppMotion.standard.transform(((t - begin) / (end - begin)).clamp(0, 1));

  /// Up from 0 to 1 by [peak] of the stretch, then back to 0 at its end.
  static double _pulse(double t, double begin, double end, double peak) {
    final x = ((t - begin) / (end - begin)).clamp(0.0, 1.0);
    return x < peak ? x / peak : 1 - (x - peak) / (1 - peak);
  }

  @override
  Widget build(BuildContext context) {
    final t = progress.value;
    final color = context.palette.text;
    final glow = RadialGradient(
      colors: [
        color,
        color,
        color.withValues(alpha: 0.5),
        color.withValues(alpha: 0),
      ],
      stops: const [0, 0.4, 0.7, 1],
    );

    final orbOut = _span(t, 0.08, 0.45);
    final orbOpacity = _pulse(t, 0.08, 0.6, 0.2);
    final flash = _pulse(t, 0.1, 0.55, 0.4);
    final ring = _span(t, 0.35, 0.95);
    final ringOpacity = 1 - ring;
    final sparkle = _pulse(t, 0.4, 1, 0.4);

    return IgnorePointer(
      key: const Key('pokeballReveal_light'),
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Opacity(
            opacity: flash,
            child: Transform.scale(
              scale: 0.3 + 0.9 * _span(t, 0.1, 0.4),
              child: _Disc(diameter: size * _flashFraction, gradient: glow),
            ),
          ),
          if (ringOpacity > 0 && t >= 0.35)
            Opacity(
              opacity: ringOpacity,
              child: Transform.scale(
                scale: 0.6 + 0.55 * ring,
                child: SizedBox.square(
                  dimension: size,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: color, width: _ringStroke),
                    ),
                  ),
                ),
              ),
            ),
          Opacity(
            opacity: orbOpacity,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                for (final (turn, reach) in _orbs)
                  Transform.translate(
                    offset: Offset.fromDirection(
                      2 * math.pi * turn,
                      size * reach * orbOut,
                    ),
                    child: Transform.scale(
                      scale: 0.5 + 0.5 * orbOut,
                      child: _Disc(
                        diameter: size * _orbFraction,
                        gradient: glow,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (final at in _sparkles)
            Transform.translate(
              offset: at * size,
              child: Opacity(
                opacity: sparkle,
                child: Transform.scale(
                  scale: sparkle,
                  child: CustomPaint(
                    size: Size.square(size * _sparkleFraction),
                    painter: _SparklePainter(color),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Disc extends StatelessWidget {
  const new({required this.diameter, required this.gradient});
  final double diameter;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: diameter,
    child: DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, gradient: gradient),
    ),
  );
}

/// A four-pointed star.
class _SparklePainter extends CustomPainter {
  const new(this.color);
  final Color color;

  /// Half-width of the star's waist, relative to its size.
  static const double _waist = 0.08;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final w = r * _waist * 2;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + w, c.dy - w, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + w, c.dy + w, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - w, c.dy + w, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - w, c.dy - w, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SparklePainter oldDelegate) => oldDelegate.color != color;
}
