import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Native Flutter port of React Bits `<Aurora />` hanging from the top of the
/// viewport (`colorStops: [#10b981, #3b82f6, #ffffff]`, smooth multi-layer
/// flowing wave curtains with soft glow spill and light/dark adaptation).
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
    this.opacity = 0.72,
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
      _reveal = (_reveal + dt / 2.0).clamp(0.0, 1.0);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final revealEased =
        reduce ? 1.0 : (1.0 - math.pow(1.0 - _reveal, 3).toDouble());
    final effectiveOpacity =
        widget.lightMode ? widget.opacity * 0.42 : widget.opacity;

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

  /// Smooth pseudo-noise combining incommensurate harmonics for organic aurora waves.
  double _waveNoise(double x, double t, double seed) {
    final w1 = math.sin(x * 2.1 + t * 0.65 + seed);
    final w2 = math.sin(x * 3.7 - t * 0.48 + seed * 1.7 + w1 * 0.55) * 0.52;
    final w3 = math.cos(x * 6.3 + t * 0.82 - seed * 0.9) * 0.22;
    return (w1 + w2 + w3) / 1.74;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || reveal <= 0.001) return;

    final baseHeight = size.height * heightFraction;
    final effectiveH = baseHeight * (0.35 + 0.65 * reveal);

    // Draw 2 depth curtains (rear softer glow curtain + primary vibrant curtain)
    for (var layer = 1; layer >= 0; layer--) {
      final layerFactor = layer == 0 ? 1.0 : 0.45;
      final pace = time * (layer == 0 ? 1.0 : 0.72);
      final seed = layer * 4.3;
      final layerHeight = effectiveH * (layer == 0 ? 1.0 : 1.18);
      final waveAmp = size.height * 0.065 * amplitude * (layer == 0 ? 1.0 : 0.85);

      final path = Path()..moveTo(-24, -24);
      const steps = 36;
      for (var i = 0; i <= steps; i++) {
        final u = i / steps;
        final x = -24 + (size.width + 48) * u;
        final n = _waveNoise(u * 2.4, pace, seed);
        final y = layerHeight + n * waveAmp;
        path.lineTo(x, y);
      }
      path.lineTo(size.width + 24, -24);
      path.close();

      // Slowly drift the left-to-right aurora stops for living motion
      final shift = 0.08 * math.sin(pace * 0.45 + layer * 1.8);
      final gradRect = Rect.fromLTWH(
        -size.width * 0.15 + size.width * shift,
        0,
        size.width * 1.3,
        layerHeight + waveAmp,
      );

      final stops = colorStops.length >= 2
          ? colorStops
          : const [Color(0xFF10B981), Color(0xFF3B82F6), Color(0xFFFFFFFF)];

      final layerAlpha = (opacity * reveal * layerFactor).clamp(0.0, 1.0);
      final modulatedColors = stops.map((c) {
        final toned = lightMode
            ? Color.lerp(c, const Color(0xFF3B82F6), 0.18)!
            : c;
        return toned.withValues(alpha: layerAlpha);
      }).toList();

      final blurSigma =
          (24.0 + blend * 30.0 + glow * 26.0) * (layer == 0 ? 1.0 : 1.35);

      // Horizontal color shader multiplied by vertical top-to-bottom fade
      canvas.saveLayer(
        Rect.fromLTWH(0, 0, size.width, layerHeight + waveAmp + blurSigma * 2),
        Paint(),
      );

      final auroraPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(gradRect.left, 0),
          Offset(gradRect.right, 0),
          modulatedColors,
          List.generate(
            modulatedColors.length,
            (i) => i / (modulatedColors.length - 1),
          ),
        )
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, blurSigma);

      canvas.drawPath(path, auroraPaint);

      // Soft vertical fade-out mask so the bottom edge melts seamlessly into the background
      final fadeMaskPaint = Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, layerHeight + waveAmp + blurSigma * 0.8),
          [
            Colors.white.withValues(alpha: 0.95),
            Colors.white.withValues(alpha: 0.72),
            Colors.white.withValues(alpha: 0.0),
          ],
          const [0.0, 0.55, 1.0],
        );

      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, layerHeight + waveAmp + blurSigma * 2),
        fadeMaskPaint,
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
