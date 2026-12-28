import 'package:flutter/material.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Vector bottle illustration (no image assets needed). Size via [height].
class WaterBottleArt extends StatelessWidget {
  final double height;
  final Color color;

  const WaterBottleArt({super.key, this.height = 56, this.color = ColorsPath.primary});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: height * 0.5,
      child: CustomPaint(painter: _BottlePainter(color)),
    );
  }
}

/// Vector 20 L can illustration.
class WaterCanArt extends StatelessWidget {
  final double height;

  const WaterCanArt({super.key, this.height = 64});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: height * 0.82,
      child: const CustomPaint(painter: _CanPainter()),
    );
  }
}

class _BottlePainter extends CustomPainter {
  final Color color;
  const _BottlePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Cap
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.33, 0, w * 0.34, h * 0.1),
        Radius.circular(w * 0.06),
      ),
      Paint()..color = color,
    );

    // Body outline
    final body = Path()
      ..moveTo(w * 0.33, h * 0.1)
      ..lineTo(w * 0.67, h * 0.1)
      ..lineTo(w * 0.8, h * 0.25)
      ..lineTo(w * 0.8, h * 0.94)
      ..quadraticBezierTo(w * 0.8, h, w * 0.72, h)
      ..lineTo(w * 0.28, h)
      ..quadraticBezierTo(w * 0.2, h, w * 0.2, h * 0.94)
      ..lineTo(w * 0.2, h * 0.25)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFFDBEAFE));

    // Water
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.4, w, h * 0.6),
      Paint()..color = color.withValues(alpha: 0.5),
    );
    // Label
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.48, w, h * 0.16),
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BottlePainter oldDelegate) => oldDelegate.color != color;
}

class _CanPainter extends CustomPainter {
  const _CanPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final blue = Paint()..color = const Color(0xFF3B82F6);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.37, 0, w * 0.26, h * 0.12),
        Radius.circular(w * 0.05),
      ),
      Paint()..color = const Color(0xFF0B5ED7),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.06, h * 0.12, w * 0.88, h * 0.88),
        Radius.circular(w * 0.2),
      ),
      blue,
    );
    final rib = Paint()..color = const Color(0xFF93C5FD);
    canvas.drawRect(Rect.fromLTWH(w * 0.06, h * 0.36, w * 0.88, h * 0.04), rib);
    canvas.drawRect(Rect.fromLTWH(w * 0.06, h * 0.62, w * 0.88, h * 0.04), rib);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.18, h * 0.2, w * 0.1, h * 0.7),
        Radius.circular(w * 0.05),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Light map illustration with a route – used for tracking / address preview
/// until a real map SDK is integrated.
class MapPlaceholder extends StatelessWidget {
  final double height;
  final bool showRider;
  final double progress;

  const MapPlaceholder({
    super.key,
    this.height = 220,
    this.showRider = true,
    this.progress = 0.5,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _MapPainter(showRider: showRider, progress: progress)),
    );
  }
}

class _MapPainter extends CustomPainter {
  final bool showRider;
  final double progress;

  const _MapPainter({required this.showRider, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFE7EEF7));

    final block = Paint()..color = const Color(0xFFDCE6F3);
    for (final r in [
      Rect.fromLTWH(w * 0.03, h * 0.04, w * 0.22, h * 0.3),
      Rect.fromLTWH(w * 0.31, h * 0.04, w * 0.31, h * 0.3),
      Rect.fromLTWH(w * 0.68, h * 0.04, w * 0.3, h * 0.3),
      Rect.fromLTWH(w * 0.03, h * 0.43, w * 0.15, h * 0.3),
      Rect.fromLTWH(w * 0.23, h * 0.43, w * 0.39, h * 0.3),
      Rect.fromLTWH(w * 0.68, h * 0.43, w * 0.3, h * 0.3),
      Rect.fromLTWH(w * 0.03, h * 0.82, w * 0.3, h * 0.3),
      Rect.fromLTWH(w * 0.38, h * 0.82, w * 0.24, h * 0.3),
      Rect.fromLTWH(w * 0.68, h * 0.82, w * 0.3, h * 0.3),
    ]) {
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(10)), block);
    }

    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 14;
    canvas.drawLine(Offset(0, h * 0.385), Offset(w, h * 0.385), road);
    canvas.drawLine(Offset(0, h * 0.775), Offset(w, h * 0.775), road);
    canvas.drawLine(Offset(w * 0.28, 0), Offset(w * 0.28, h), road);
    canvas.drawLine(Offset(w * 0.65, 0), Offset(w * 0.65, h), road);

    final start = Offset(w * 0.15, h * 0.9);
    final end = Offset(w * 0.85, h * 0.385);
    final route = Path()
      ..moveTo(start.dx, start.dy)
      ..lineTo(start.dx, h * 0.775)
      ..lineTo(w * 0.65, h * 0.775)
      ..lineTo(w * 0.65, h * 0.385)
      ..lineTo(end.dx, end.dy);
    canvas.drawPath(
      route,
      Paint()
        ..color = ColorsPath.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    void pin(Offset c, Color color) {
      canvas.drawCircle(c, 12, Paint()..color = Colors.white);
      canvas.drawCircle(c, 8, Paint()..color = color);
    }

    pin(start, ColorsPath.primary);
    pin(end, ColorsPath.textPrimary);

    if (showRider) {
      final metric = route.computeMetrics().first;
      final tangent = metric.getTangentForOffset(metric.length * progress.clamp(0.0, 1.0));
      if (tangent != null) {
        canvas.drawCircle(tangent.position, 15, Paint()..color = Colors.white);
        canvas.drawCircle(tangent.position, 11, Paint()..color = ColorsPath.statusGreen);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.showRider != showRider;
}
