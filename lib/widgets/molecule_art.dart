import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// The single signature motif of the app: a slowly rotating double-helix
/// ribbon with a ligand orbiting it. Used on Home and Processing only —
/// everywhere else stays quiet.
class HelixArt extends StatefulWidget {
  final double height;
  final bool animate;
  const HelixArt({super.key, this.height = 220, this.animate = true});

  @override
  State<HelixArt> createState() => _HelixArtState();
}

class _HelixArtState extends State<HelixArt> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void initState() {
    super.initState();
    final reduceMotion = WidgetsBinding.instance.platformDispatcher
        .accessibilityFeatures.disableAnimations;
    if (widget.animate && !reduceMotion) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _HelixPainter(_c.value)),
      ),
    );
  }
}

class _HelixPainter extends CustomPainter {
  final double t;
  _HelixPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final amp = math.min(size.width * 0.26, 110.0);
    final phase = t * 2 * math.pi;

    final strandA = Path();
    final strandB = Path();
    const steps = 90;
    final pts = <Offset>[];
    final ptsB = <Offset>[];

    for (var i = 0; i <= steps; i++) {
      final p = i / steps;
      final y = p * size.height;
      final a = p * 3.4 * math.pi + phase;
      pts.add(Offset(cx + math.sin(a) * amp, y));
      ptsB.add(Offset(cx + math.sin(a + math.pi) * amp, y));
    }

    strandA.addPolygon(pts, false);
    strandB.addPolygon(ptsB, false);

    final backbone = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        colors: [Palette.teal, Palette.darkTeal],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final backboneB = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = Palette.lavender;

    // Rungs first so strands read on top.
    final rung = Paint()..strokeWidth = 1.6;
    for (var i = 0; i < pts.length; i += 4) {
      final depth = (pts[i].dx - ptsB[i].dx).abs() / (amp * 2);
      rung.color = Color.lerp(Palette.softPink, Palette.babyPink, depth)!
          .withValues(alpha: 0.35 + depth * 0.5);
      canvas.drawLine(pts[i], ptsB[i], rung);
    }

    canvas.drawPath(strandB, backboneB);
    canvas.drawPath(strandA, backbone);

    // Residue nodes on the front strand.
    final node = Paint()..color = Palette.white;
    final nodeRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = Palette.darkTeal;
    for (var i = 6; i < pts.length; i += 12) {
      canvas.drawCircle(pts[i], 5.2, node);
      canvas.drawCircle(pts[i], 5.2, nodeRing);
    }

    // Orbiting ligand — the one yellow highlight.
    final orbitY = size.height * (0.5 + 0.34 * math.sin(phase * 0.8));
    final orbitX = cx + math.cos(phase * 1.6) * (amp + 26);
    canvas.drawCircle(Offset(orbitX, orbitY), 13,
        Paint()..color = Palette.sunYellow.withValues(alpha: 0.28));
    canvas.drawCircle(Offset(orbitX, orbitY), 6, Paint()..color = Palette.sunYellow);
  }

  @override
  bool shouldRepaint(_HelixPainter old) => old.t != t;
}

/// Small line chart used inside mini-reports (trend, ΔG progression).
class MiniCurve extends StatelessWidget {
  final List<double> values;
  final Color color;
  final double height;
  const MiniCurve({
    super.key,
    required this.values,
    this.color = Palette.teal,
    this.height = 120,
  });

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return const SizedBox.shrink();
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _CurvePainter(values, color)),
    );
  }
}

class _CurvePainter extends CustomPainter {
  final List<double> v;
  final Color color;
  _CurvePainter(this.v, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final minV = v.reduce(math.min);
    final maxV = v.reduce(math.max);
    final span = (maxV - minV).abs() < 1e-6 ? 1.0 : maxV - minV;

    Offset at(int i) {
      final x = i / (v.length - 1) * size.width;
      final y = size.height - ((v[i] - minV) / span) * (size.height - 12) - 6;
      return Offset(x, y);
    }

    // Grid.
    final grid = Paint()
      ..color = Palette.line
      ..strokeWidth = 1;
    for (var g = 0; g <= 3; g++) {
      final y = size.height / 3 * g;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final pts = [for (var i = 0; i < v.length; i++) at(i)];

    final fill = Path()..moveTo(pts.first.dx, size.height);
    for (final p in pts) {
      fill.lineTo(p.dx, p.dy);
    }
    fill
      ..lineTo(pts.last.dx, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.02)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    for (final p in pts) {
      canvas.drawCircle(p, 3.4, Paint()..color = Palette.white);
      canvas.drawCircle(
        p,
        3.4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_CurvePainter old) => old.v != v || old.color != color;
}
