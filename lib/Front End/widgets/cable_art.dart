import 'dart:math' as math;

import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// A cutaway cable: insulation in the logo's blues, peeled back from a twisted
/// conductor with a spark running along it.
///
/// With [loop] the conductor keeps turning (login page). Otherwise the spark
/// runs along it once and the drawing stays still. Nothing moves when the
/// device asks for reduced motion.
class CableArt extends StatefulWidget {
  const CableArt({
    super.key,
    this.metal,
    this.loop = false,
    this.thickness = 1,
    this.angle = 0,
    this.verticalPosition = .5,
    this.cut = .3,
  });

  /// Colours the strands. Without a metal, copper is drawn.
  final CableMetal? metal;
  final bool loop;

  /// Scales the cable; 1 is 34 px from centre to edge.
  final double thickness;

  /// Radians.
  final double angle;

  /// 0 is the top of the available space, 1 the bottom.
  final double verticalPosition;

  /// Where the insulation starts: 0 is the middle, 1 the right edge.
  final double cut;

  @override
  State<CableArt> createState() => _CableArtState();
}

class _CableArtState extends State<CableArt>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.loop ? 9000 : 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = widget.loop ? .35 : 1;
    } else if (widget.loop) {
      if (!_controller.isAnimating) _controller.repeat();
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: _CablePainter(
              animation: _controller,
              turning: widget.loop,
              strand: widget.metal == CableMetal.aluminium
                  ? EesColors.aluminium
                  : EesColors.copper,
              radius: 34 * widget.thickness,
              angle: widget.angle,
              verticalPosition: widget.verticalPosition,
              cut: widget.cut,
            ),
          ),
        ),
      );
}

class _CablePainter extends CustomPainter {
  _CablePainter({
    required this.animation,
    required this.turning,
    required this.strand,
    required this.radius,
    required this.angle,
    required this.verticalPosition,
    required this.cut,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final bool turning;
  final Color strand;
  final double radius;
  final double angle;
  final double verticalPosition;
  final double cut;

  static const _strands = 7;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2, size.height * verticalPosition)
      ..rotate(angle);

    final half = (size.width / math.cos(angle).abs() +
                size.height * math.sin(angle).abs()) /
            2 +
        radius;
    _conductor(canvas, -half, half);
    _insulation(canvas, half);
    _spark(canvas, half);
    canvas.restore();
  }

  void _conductor(Canvas canvas, double from, double to) {
    // One loop moves each strand on to the next one's place, so the repeat
    // has no visible jump.
    final turn = turning ? animation.value * 2 * math.pi / _strands * 2 : 0.0;
    final waveLength = radius * 9;
    final reach = radius * .74;
    final strandWidth = radius * .62;
    final step = math.max(3.0, radius / 9);

    final dark = Color.lerp(strand, EesColors.navy, .62)!;
    final light = Color.lerp(strand, Colors.white, .4)!;

    canvas.drawRect(
      Rect.fromLTRB(from, -reach, to, reach),
      Paint()..color = Color.lerp(strand, EesColors.navy, .8)!,
    );

    Paint stroke(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..color = color
      ..strokeWidth = width;
    final outline = stroke(dark, strandWidth);
    final body = stroke(strand, strandWidth * .8);
    final shine = stroke(light, strandWidth * .15);
    final shineShift = Offset(0, -strandWidth * .16);

    // Half a strand, from its nearest point at [start] back to the edge of the
    // cable. [side] is -1 for the half to the left of [start], 1 to the right.
    void half(double start, int side) {
      Path line(double overlap) {
        final path = Path();
        final length = waveLength * .36;
        for (var d = -overlap; d < length; d += step) {
          final y = reach * math.sin(2 * math.pi * d / waveLength) * side;
          d == -overlap
              ? path.moveTo(start + d * side, y)
              : path.lineTo(start + d * side, y);
        }
        return path;
      }

      final fill = line(1);
      canvas
        ..drawPath(line(0), outline)
        ..drawPath(fill, body)
        ..drawPath(fill.shift(shineShift), shine);
    }

    // The nearest points of all strands, evenly spaced. Painting each side
    // from its far end makes every strand slip behind the next one.
    final spacing = waveLength / _strands;
    final first = ((from - waveLength / 2) / spacing).floor() * spacing -
        turn / (2 * math.pi) * waveLength;
    final starts = [
      for (var x = first; x < to + waveLength; x += spacing) x,
    ];
    for (final start in starts.reversed) {
      half(start, -1);
    }
    for (final start in starts) {
      half(start, 1);
    }

    // Rounds the bundle by darkening its upper and lower edges.
    final bounds = Rect.fromLTRB(from, -radius * 1.1, to, radius * 1.1);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            EesColors.navy.withValues(alpha: .7),
            EesColors.navy.withValues(alpha: 0),
            EesColors.navy.withValues(alpha: 0),
            EesColors.navy.withValues(alpha: .78),
          ],
          stops: const [0, .34, .55, 1],
        ).createShader(bounds)
        ..blendMode = BlendMode.srcATop,
    );
  }

  /// Three layers in the logo's three blues, cut back in steps.
  void _insulation(Canvas canvas, double half) {
    final edge = half * cut;
    final layers = [
      (edge - radius * 1.7, radius * 1.12, EesColors.sky),
      (edge, radius * 1.36, EesColors.blue),
      (edge + radius * 1.9, radius * 1.62, EesColors.navyLight),
    ];
    for (final (start, r, color) in layers) {
      final body = Rect.fromLTRB(start, -r, half + r, r);
      final shape = RRect.fromRectAndCorners(
        body,
        topLeft: Radius.elliptical(r * .3, r),
        bottomLeft: Radius.elliptical(r * .3, r),
      );
      canvas
        ..drawRRect(
          shape,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(color, EesColors.navy, .45)!,
                Color.lerp(color, Colors.white, .22)!,
                color,
                Color.lerp(color, EesColors.navy, .7)!,
              ],
              stops: const [0, .26, .55, 1],
            ).createShader(body),
        )
        ..drawPath(
          Path()
            ..addArc(
              Rect.fromCenter(
                  center: Offset(start + r * .3, 0),
                  width: r * .6,
                  height: r * 2),
              math.pi / 2,
              math.pi,
            ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, radius * .05)
            ..color = Color.lerp(color, Colors.white, .45)!,
        );
    }
  }

  /// Current running from the bare end into the insulation.
  void _spark(Canvas canvas, double half) {
    final travel = turning ? (animation.value * 2) % 1 : animation.value;
    if (!turning && travel >= 1) return;
    final end = half * cut - radius * 1.7;
    final x = -half + (end + half) * Curves.easeInOut.transform(travel);
    final fade = math.sin(travel * math.pi).clamp(0.0, 1.0);
    final centre = Offset(x, 0);

    canvas.drawCircle(
      centre,
      radius * 2.4,
      Paint()
        ..shader = RadialGradient(colors: [
          EesColors.bolt.withValues(alpha: .55 * fade),
          EesColors.bolt.withValues(alpha: 0),
        ]).createShader(Rect.fromCircle(center: centre, radius: radius * 2.4)),
    );

    // The bolt from the logo.
    final r = radius * .95;
    final bolt = Path()
      ..moveTo(x - r * 1.9, r * .14)
      ..lineTo(x + r * .1, -r * .42)
      ..lineTo(x - r * .1, -r * .06)
      ..lineTo(x + r * 1.9, -r * .2)
      ..lineTo(x - r * .05, r * .42)
      ..lineTo(x + r * .12, r * .1)
      ..close();
    canvas.drawPath(
      bolt,
      Paint()
        ..color = Color.lerp(EesColors.bolt, Colors.white, .35)!
            .withValues(alpha: fade),
    );
  }

  @override
  bool shouldRepaint(_CablePainter old) =>
      old.strand != strand ||
      old.radius != radius ||
      old.angle != angle ||
      old.verticalPosition != verticalPosition ||
      old.cut != cut;
}
