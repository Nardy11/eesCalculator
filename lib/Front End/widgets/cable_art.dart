import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// A cutaway cable: insulation in the logo's blues, peeled back from a turning
/// conductor with a spark running along it.
///
/// It keeps moving, and stands still when the device asks for reduced motion.
class CableArt extends StatefulWidget {
  const CableArt({
    super.key,
    this.metal,
    this.thickness = 1,
    this.angle = 0,
    this.verticalPosition = .5,
    this.cut = .3,
    this.speed = 2,
    this.shine = false,
  });

  /// Colours the strands. Without a metal, copper is drawn.
  final CableMetal? metal;

  /// Scales the cable; 1 is 34 px from centre to edge.
  final double thickness;

  /// Radians.
  final double angle;

  /// 0 is the top of the available space, 1 the bottom.
  final double verticalPosition;

  /// Where the insulation starts: 0 is the middle, 1 the right edge.
  final double cut;

  /// How many strands turn past in one loop. A whole number, so that the loop
  /// has no visible jump.
  final int speed;

  /// Adds a band of light and small glints to the metal, instead of the spark.
  final bool shine;

  @override
  State<CableArt> createState() => _CableArtState();
}

class _CableArtState extends State<CableArt>
    with SingleTickerProviderStateMixin {
  late final _controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 9));
  final _strands = _StrandImage();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = .18;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _strands.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: _CablePainter(
              animation: _controller,
              strands: _strands,
              pixelRatio: MediaQuery.devicePixelRatioOf(context),
              strand: widget.metal == CableMetal.aluminium
                  ? EesColors.aluminium
                  : EesColors.copper,
              radius: 34 * widget.thickness,
              angle: widget.angle,
              verticalPosition: widget.verticalPosition,
              cut: widget.cut,
              speed: widget.speed,
              shine: widget.shine,
            ),
          ),
        ),
      );
}

/// The twisted strands, drawn once. Turning a twisted cable looks the same as
/// sliding it sideways, so each frame only has to move this picture.
class _StrandImage {
  static const count = 7;

  ui.Image? _image;
  Object? _key;

  ui.Image get(double width, double radius, Color strand, double scale) {
    final key = (width, radius, strand, scale);
    if (_key == key) return _image!;
    _image?.dispose();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(scale)
      ..translate(0, radius * 1.1);
    _draw(canvas, width, radius, strand);
    final picture = recorder.endRecording();
    _image = picture.toImageSync(
        (width * scale).ceil(), (radius * 2.2 * scale).ceil());
    picture.dispose();
    _key = key;
    return _image!;
  }

  void dispose() => _image?.dispose();

  static double waveLength(double radius) => radius * 9;
  static double spacing(double radius) => waveLength(radius) / count;

  void _draw(Canvas canvas, double width, double radius, Color strand) {
    final wave = waveLength(radius);
    final reach = radius * .74;
    final strandWidth = radius * .62;
    final step = math.max(3.0, radius / 9);

    final dark = Color.lerp(strand, EesColors.navy, .62)!;
    final light = Color.lerp(strand, Colors.white, .4)!;
    Paint stroke(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..color = color
      ..strokeWidth = width;
    final outline = stroke(dark, strandWidth);
    final body = stroke(strand, strandWidth * .8);
    final gloss = stroke(light, strandWidth * .15);
    final glossShift = Offset(0, -strandWidth * .16);

    canvas.drawRect(
      Rect.fromLTRB(0, -reach, width, reach),
      Paint()..color = Color.lerp(strand, EesColors.navy, .8)!,
    );

    // Half a strand, from its nearest point at [start] back to the edge of the
    // cable. [side] is -1 for the half to the left of [start], 1 to the right.
    void half(double start, int side) {
      Path line(double overlap) {
        final path = Path();
        final length = wave * .36;
        for (var d = -overlap; d < length; d += step) {
          final y = reach * math.sin(2 * math.pi * d / wave) * side;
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
        ..drawPath(fill.shift(glossShift), gloss);
    }

    // The nearest points of all strands, evenly spaced. Painting each side
    // from its far end makes every strand slip behind the next one.
    final starts = [
      for (var x = -wave / 2 - spacing(radius);
          x < width + wave;
          x += spacing(radius))
        x,
    ];
    for (final start in starts.reversed) {
      half(start, -1);
    }
    for (final start in starts) {
      half(start, 1);
    }
  }
}

class _CablePainter extends CustomPainter {
  _CablePainter({
    required this.animation,
    required this.strands,
    required this.pixelRatio,
    required this.strand,
    required this.radius,
    required this.angle,
    required this.verticalPosition,
    required this.cut,
    required this.speed,
    required this.shine,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final _StrandImage strands;
  final double pixelRatio;
  final Color strand;
  final double radius;
  final double angle;
  final double verticalPosition;
  final double cut;
  final int speed;
  final bool shine;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2, size.height * verticalPosition)
      ..rotate(angle);

    final half = (size.width / math.cos(angle).abs() +
                size.height * math.sin(angle).abs()) /
            2 +
        radius;
    // The rest is under the insulation.
    final end = half * cut;
    _conductor(canvas, -half, end);
    _insulation(canvas, half);
    if (!shine) _spark(canvas, half);
    canvas.restore();
  }

  void _conductor(Canvas canvas, double from, double to) {
    final travel = _StrandImage.spacing(radius) * speed;
    final width = to - from + travel;
    // Graphics cards limit the width of an image.
    final scale = math.min(pixelRatio, 4000 / width);
    final image = strands.get(width, radius, strand, scale);
    final bounds = Rect.fromLTRB(from, -radius * 1.1, to, radius * 1.1);

    if (shine) canvas.saveLayer(bounds, Paint());
    canvas
      ..save()
      ..clipRect(bounds)
      ..drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(from - travel * animation.value, -radius * 1.1, width,
            radius * 2.2),
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..restore();

    // Rounds the bundle by darkening its upper and lower edges.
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
    if (shine) {
      _shine(canvas, bounds);
      canvas.restore();
      _glints(canvas, bounds);
    }
  }

  /// A band of light that crosses the metal three times in a loop.
  void _shine(Canvas canvas, Rect bounds) {
    final t = (animation.value * 3) % 1;
    final width = radius * 3.4;
    final x = bounds.left -
        width +
        (bounds.width + width * 2) * Curves.easeInOut.transform(t);
    final band = Rect.fromCenter(
        center: Offset(x, 0), width: width, height: bounds.height);
    canvas
      ..save()
      ..skew(-.35, 0)
      ..drawRect(
        band,
        Paint()
          ..blendMode = BlendMode.srcATop
          ..shader = LinearGradient(colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: .22),
            Colors.white.withValues(alpha: .85),
            Colors.white.withValues(alpha: .22),
            Colors.white.withValues(alpha: 0),
          ], stops: const [
            0,
            .32,
            .5,
            .68,
            1
          ]).createShader(band),
      )
      ..restore();
  }

  /// Small stars that light up just after the band has passed them.
  void _glints(Canvas canvas, Rect bounds) {
    final t = (animation.value * 3) % 1;
    for (final (place, height, size, at) in const [
      (.34, -.42, .62, .40),
      (.58, .10, .85, .56),
      (.80, -.30, .55, .70),
    ]) {
      final life = (t - at) / .24;
      if (life <= 0 || life >= 1) continue;
      final r = radius * size * math.sin(life * math.pi);
      final centre =
          Offset(bounds.left + bounds.width * place, radius * height);
      final star = Path()..moveTo(centre.dx, centre.dy - r);
      for (var i = 1; i < 8; i++) {
        final reach = i.isEven ? r : r * .13;
        final a = i * math.pi / 4 - math.pi / 2;
        star.lineTo(
            centre.dx + reach * math.cos(a), centre.dy + reach * math.sin(a));
      }
      star.close();
      canvas
        ..drawCircle(
          centre,
          r * .7,
          Paint()
            ..shader = RadialGradient(colors: [
              Colors.white.withValues(alpha: .6),
              Colors.white.withValues(alpha: 0),
            ]).createShader(Rect.fromCircle(center: centre, radius: r * .7)),
        )
        ..drawPath(star, Paint()..color = Colors.white);
    }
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
    final travel = (animation.value * 2) % 1;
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
      old.pixelRatio != pixelRatio ||
      old.radius != radius ||
      old.angle != angle ||
      old.verticalPosition != verticalPosition ||
      old.cut != cut ||
      old.speed != speed ||
      old.shine != shine;
}
