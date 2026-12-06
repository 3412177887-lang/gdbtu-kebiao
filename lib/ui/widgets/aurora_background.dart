import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Native Flutter port of React Bits `<Aurora />` hanging from the top of the
/// viewport (`colorStops: [#10b981, #3b82f6, #ffffff]`, flowing wave curtains
/// with luminous glow spill and light/dark adaptation).
class AuroraBackground extends StatefulWidget {
  final List<Color> colorStops;
  final double amplitude;
  final double blend;
  final double heightFraction;
  final double speed;
  final double glow;
  final double opacity;
  final bool lightMode;
  final bool intro;

  const AuroraBackground({
    super.key,
    this.colorStops = const [
      Color(0xFF10B981),
      Color(0xFF3B82F6),
      Color(0xFFFFFFFF),
    ],
    this.amplitude = 1.0,
    this.blend = 0.5,
    this.heightFraction = 0.45,
    this.speed = 1.0,
    this.glow = 0.6,
    this.opacity = 0.9,
    this.lightMode = false,
    this.intro = true,
  });

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _time = 0;
  double _reveal = 0;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _reveal = widget.intro ? 0.0 : 1.0;
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dtRaw = _last == Duration.zero
        ? 1 / 60
        : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final dt = dtRaw.clamp(0.001, 0.05);

    _time += dt * widget.speed;
    if (_reveal < 1.0) {
      _reveal = (_reveal + dt / 1.6).clamp(0.0, 1.0);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final revealEased =
        reduce ? 1.0 : (1.0 - math.pow(1.0 - _reveal, 3).toDouble());
    final effectiveOpacity =
        widget.lightMode ? widget.opacity * 0.5 : widget.opacity;

    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _AuroraPainter(
            time: reduce ? 1.2 : _time,
            reveal: revealEased,
            colorStops: widget.colorStops,
            amplitude: widget.amplitude,
            blend: widget.blend,
            heightFraction: widget.heightFraction,
            glow: widget.glow,
            opacity: effectiveOpacity,
            lightMode: widget.lightMode,
          ),
        ),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  final double time;
  final double reveal;
  final List<Color> colorStops;
  final double amplitude;
  final double blend;
  final double heightFraction;
  final double glow;
  final double opacity;
  final bool lightMode;

  _AuroraPainter({
    required this.time,
    required this.reveal,
    required this.colorStops,
    required this.amplitude,
    required this.blend,
    required this.heightFraction,
    required this.glow,
    required this.opacity,
    required this.lightMode,
  });

  double _waveNoise(double x, double t, double seed) {
    final w1 = math.sin(x * 2.0 + t * 0.85 + seed);
    final w2 = math.sin(x * 3.5 - t * 0.62 + seed * 1.7 + w1 * 0.6) * 0.52;
    final w3 = math.cos(x * 5.8 + t * 0.95 - seed * 0.9) * 0.22;
    return (w1 + w2 + w3) / 1.74;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || reveal <= 0.001) return;

    final baseHeight = size.height * heightFraction;
    final effectiveH = baseHeight * (0.4 + 0.6 * reveal);
    final stops = colorStops.length >= 2
        ? colorStops
        : const [Color(0xFF10B981), Color(0xFF3B82F6), Color(0xFFFFFFFF)];

    // 1. Soft atmospheric top wash so the upper edge glows immediately
    final topWashRect = Rect.fromLTWH(0, 0, size.width, effectiveH * 1.15);
    final washColors = stops
        .map((c) => c.withValues(alpha: (opacity * 0.28 * reveal).clamp(0.0, 1.0)))
        .toList();
    canvas.saveLayer(topWashRect, Paint());
    canvas.drawRect(
      topWashRect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(size.width, 0),
          washColors,
          List.generate(washColors.length, (i) => i / (washColors.length - 1)),
        ),
    );
    canvas.drawRect(
      topWashRect,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, effectiveH * 1.15),
          [Colors.white, Colors.white.withValues(alpha: 0.4), Colors.transparent],
          const [0.0, 0.45, 1.0],
        ),
    );
    canvas.restore();

    // 2. Two flowing aurora wave curtains (rear glow + front vibrant ribbon)
    for (var layer = 1; layer >= 0; layer--) {
      final isFront = layer == 0;
      final pace = time * (isFront ? 1.0 : 0.72);
      final seed = layer * 4.3;
      final layerHeight = effectiveH * (isFront ? 0.86 : 1.04);
      final waveAmp =
          size.height * 0.068 * amplitude * (isFront ? 1.0 : 0.9);

      final path = Path()..moveTo(-28, -28);
      const steps = 40;
      for (var i = 0; i <= steps; i++) {
        final u = i / steps;
        final x = -28 + (size.width + 56) * u;
        final n = _waveNoise(u * 2.5, pace, seed);
        final y = layerHeight + n * waveAmp;
        path.lineTo(x, y);
      }
      path.lineTo(size.width + 28, -28);
      path.close();

      final shift = 0.09 * math.sin(pace * 0.55 + layer * 1.9);
      final gradLeft = -size.width * 0.1 + size.width * shift;
      final gradRight = gradLeft + size.width * 1.2;

      final layerAlpha =
          (opacity * reveal * (isFront ? 0.72 : 0.42)).clamp(0.0, 1.0);
      final modulatedColors = stops.map((c) {
        final toned = lightMode
            ? Color.lerp(c, const Color(0xFF3B82F6), 0.18)!
            : c;
        return toned.withValues(alpha: layerAlpha);
      }).toList();

      final blurSigma =
          (14.0 + blend * 16.0 + glow * 14.0) * (isFront ? 1.0 : 1.45);
      final bounds = Rect.fromLTWH(
        0,
        0,
        size.width,
        math.min(size.height, layerHeight + waveAmp + blurSigma * 2.2),
      );

      canvas.saveLayer(bounds, Paint());
      final auroraPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(gradLeft, 0),
          Offset(gradRight, 0),
          modulatedColors,
          List.generate(
            modulatedColors.length,
            (i) => i / (modulatedColors.length - 1),
          ),
        )
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, blurSigma);
      canvas.drawPath(path, auroraPaint);

      // Vertical feather fade into the dark/light canvas below
      canvas.drawRect(
        bounds,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, bounds.height),
            [
              Colors.white,
              Colors.white.withValues(alpha: 0.85),
              Colors.white.withValues(alpha: 0.25),
              Colors.transparent,
            ],
            const [0.0, 0.42, 0.78, 1.0],
          ),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) =>
      oldDelegate.time != time ||
      oldDelegate.reveal != reveal ||
      oldDelegate.lightMode != lightMode;
}
