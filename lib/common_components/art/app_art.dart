import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// SipUp's own 3D pictures (rendered for this app, free to use everywhere).
class Art {
  Art._();

  static const _dir = 'assets/images/art';
  static const hero = '$_dir/hero.webp';
  static const can = '$_dir/can_20l.webp';
  static const scooter = '$_dir/scooter.webp';
  static const shop = '$_dir/shop.webp';
  static const pin = '$_dir/pin.webp';
  static const drop = '$_dir/drop.webp';
  static const bottles = ['$_dir/bottle_blue.webp', '$_dir/bottle_teal.webp', '$_dir/bottle_indigo.webp'];

  /// Always the same colour for the same brand.
  static int variantOf(String brand) => brand.toLowerCase().codeUnits.fold(0, (a, b) => a + b) % bottles.length;

  /// Decode the first pictures early so they never pop in late.
  static void precache(BuildContext context) {
    for (final path in [hero, can, scooter, ...bottles]) {
      precacheImage(AssetImage(path), context);
    }
  }
}

/// One of the [Art] pictures, [height] in final pixels.
class ArtImage extends StatelessWidget {
  final String path;
  final double? height;
  final double? width;
  final Alignment alignment;

  const ArtImage(this.path, {super.key, this.height, this.width, this.alignment = Alignment.center});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Image.asset(
          path,
          height: height,
          width: width,
          fit: BoxFit.contain,
          alignment: alignment,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
        ),
      );
}

bool _still(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Slow up-and-down movement for a hero picture.
class Floating extends StatefulWidget {
  final Widget child;
  final double distance;
  final Duration period;

  const Floating({super.key, required this.child, this.distance = 7, this.period = const Duration(milliseconds: 2600)});

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_still(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, (Curves.easeInOut.transform(_c.value) - 0.5) * widget.distance),
          child: child,
        ),
        child: widget.child,
      );
}

/// Blue water background with rising bubbles and, if [waves], moving waves at
/// the bottom (the last wave has the page colour, so it melts into the page).
class WaterBackdrop extends StatefulWidget {
  final Widget? child;
  final bool waves;
  final List<Color> colors;

  const WaterBackdrop({
    super.key,
    this.child,
    this.waves = true,
    this.colors = const [Color(0xFF0B4FD0), ColorsPath.primaryBlue, ColorsPath.aquaBlue],
  });

  @override
  State<WaterBackdrop> createState() => _WaterBackdropState();
}

class _WaterBackdropState extends State<WaterBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 9));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_still(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: widget.colors),
      ),
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _WaterPainter(_c, waves: widget.waves),
          child: widget.child ?? const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _WaterPainter extends CustomPainter {
  final Animation<double> t;
  final bool waves;

  _WaterPainter(this.t, {required this.waves}) : super(repaint: t);

  // x, size, speed (whole number: the loop has no jump), start.
  static const _bubbles = [
    (0.08, 5.0, 1, 0.10), (0.19, 9.0, 1, 0.55), (0.31, 4.0, 2, 0.30), (0.44, 7.0, 1, 0.80),
    (0.57, 4.5, 2, 0.05), (0.68, 10.0, 1, 0.35), (0.79, 5.5, 2, 0.65), (0.92, 7.5, 1, 0.20),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    // One pixel more at the bottom: no blue hairline when the height is not a whole pixel.
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, size.height + (waves ? 1 : 0)));
    final glow = Paint()..color = Colors.white.withValues(alpha: 0.07);
    canvas.drawCircle(Offset(size.width * 0.92, size.height * 0.05), size.width * 0.34, glow);
    canvas.drawCircle(Offset(size.width * 0.02, size.height * 0.75), size.width * 0.24, glow);

    for (final (x, r, speed, start) in _bubbles) {
      final p = (t.value * speed + start) % 1;
      final center = Offset(size.width * x + math.sin(p * math.pi * 4) * 5, size.height * (1.05 - p * 1.15));
      final fade = math.sin(p * math.pi).clamp(0.0, 1.0);
      canvas.drawCircle(center, r, Paint()..color = Colors.white.withValues(alpha: 0.13 * fade));
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.30 * fade),
      );
    }
    if (waves) {
      _wave(canvas, size, 30, 8, 0.0, Colors.white.withValues(alpha: 0.18));
      _wave(canvas, size, 21, 7, 2.1, Colors.white.withValues(alpha: 0.30));
      _wave(canvas, size, 12, 5, 4.2, ColorsPath.background);
    }
    canvas.restore();
  }

  void _wave(Canvas canvas, Size size, double fromBottom, double height, double phase, Color color) {
    final path = Path()..moveTo(0, size.height + 1);
    for (double x = 0; x <= size.width + 4; x += 4) {
      path.lineTo(x, size.height - fromBottom + math.sin(x / size.width * 2 * math.pi + phase + t.value * 2 * math.pi) * height);
    }
    path
      ..lineTo(size.width + 4, size.height + 1)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _WaterPainter old) => old.waves != waves;
}

/// Coloured pieces falling once over a success screen.
class Confetti extends StatefulWidget {
  const Confetti({super.key});

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!_still(context)) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(child: CustomPaint(painter: _ConfettiPainter(_c), child: const SizedBox.expand()));
}

class _ConfettiPainter extends CustomPainter {
  final Animation<double> t;
  _ConfettiPainter(this.t) : super(repaint: t);

  static const _colors = [ColorsPath.primaryBlue, ColorsPath.aquaBlue, ColorsPath.statusGreen, ColorsPath.warning, ColorsPath.violet];

  @override
  void paint(Canvas canvas, Size size) {
    if (t.value == 0 || t.value == 1) return;
    final random = math.Random(7);
    for (var i = 0; i < 46; i++) {
      final x = random.nextDouble() * size.width;
      final delay = random.nextDouble() * 0.35;
      final sway = random.nextDouble() * 26;
      final spin = random.nextDouble() * 8 + 3;
      final p = ((t.value - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (p == 0) continue;
      canvas.save();
      canvas.translate(x + math.sin(p * 9 + i) * sway, -20 + p * size.height * 0.85);
      canvas.rotate(p * spin);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -3, 8, 6), const Radius.circular(1.5)),
        Paint()..color = _colors[i % _colors.length].withValues(alpha: p > 0.75 ? (1 - p) * 4 : 1),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => false;
}

/// Scooter driving on a dashed road (order on the way, partner online).
class RidingScooter extends StatefulWidget {
  final double height;
  final bool moving;

  const RidingScooter({super.key, this.height = 92, this.moving = true});

  @override
  State<RidingScooter> createState() => _RidingScooterState();
}

class _RidingScooterState extends State<RidingScooter> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  void _sync() {
    if (widget.moving && !_still(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant RidingScooter old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height + 8,
      width: widget.height * 1.5,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, child) => CustomPaint(
          painter: _RoadPainter(_c.value),
          child: Transform.translate(offset: Offset(0, math.sin(_c.value * 4 * math.pi) * 1.2), child: child),
        ),
        child: Align(alignment: Alignment.topCenter, child: ArtImage(Art.scooter, height: widget.height)),
      ),
    );
  }
}

class _RoadPainter extends CustomPainter {
  final double t;
  const _RoadPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var x = -24.0 - t * 24; x < size.width; x += 24) {
      canvas.drawLine(Offset(x + 24, size.height - 2), Offset(x + 36, size.height - 2), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RoadPainter old) => old.t != t;
}
