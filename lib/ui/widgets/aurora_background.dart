import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Impeller-safe, zero-flicker native Flutter Aurora curtain hanging from the
/// top of the viewport (`colorStops: [#10b981, #3b82f6, #ffffff]`).
///
/// Uses pure single-pass `ui.Gradient.radial` ribbons with `BlendMode.srcOver`
/// and `CustomPainter(repaint: ...)` (no `saveLayer`, no `BlendMode.dstIn`,
/// no `MaskFilter.blur`, and no per-frame `setState`), preventing Android
/// Impeller Vulkan offscreen-texture flickering while keeping GPU cost minimal.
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
    with TickerProviderStateMixin {
  late final AnimationController _loopController;
  late final AnimationController _introController;
  late final Listenable _repaint;

  @override
  void initState() {
    super.initState();
    final periodMs = (20000 / widget.speed.clamp(0.2, 3.0)).round();
    _loopController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: periodMs),
    )..repeat();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
      value: widget.intro ? 0.0 : 1.0,
    );
    if (widget.intro) {
      _introController.forward();
    }

    _repaint = Listenable.merge([_loopController, _introController]);
  }

  @override
  void didUpdateWidget(covariant AuroraBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.speed != widget.speed) {
      final periodMs = (20000 / widget.speed.clamp(0.2, 3.0)).round();
      _loopController.duration = Duration(milliseconds: periodMs);
      if (_loopController.isAnimating) {
        _loopController.repeat();
      }
    }
  }

  @override
  void dispose() {
    _loopController.dispose();
    _introController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce && _loopController.isAnimating) {
      _loopController.stop();
      _introController.value = 1.0;
    } else if (!reduce && !_loopController.isAnimating) {
      _loopController.repeat();
    }

    final effectiveOpacity =
        widget.lightMode ? widget.opacity * 0.44 : widget.opacity;

    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _AuroraPainter(
            repaint: _repaint,
            loopAnimation: _loopController,
            introAnimation: _introController,
            reduceMotion: reduce,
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
  final Animation<double> loopAnimation;
  final Animation<double> introAnimation;
  final bool reduceMotion;
  final List<Color> colorStops;
  final double amplitude;
  final double blend;
  final double heightFraction;
  final double glow;
  final double opacity;
  final bool lightMode;

  _AuroraPainter({
    required super.repaint,
    required this.loopAnimation,
    required this.introAnimation,
    required this.reduceMotion,
    required this.colorStops,
    required this.amplitude,
    required this.blend,
    required this.heightFraction,
    required this.glow,
    required this.opacity,
    required this.lightMode,
  });

  Color _sampleStop(double t) {
    final stops = colorStops.length >= 2
        ? colorStops
        : const [Color(0xFF10B981), Color(0xFF3B82F6), Color(0xFFFFFFFF)];
    final clamped = t.clamp(0.0, 1.0);
    final scaled = clamped * (stops.length - 1);
    final i = scaled.floor().clamp(0, stops.length - 2);
    final f = scaled - i;
    final eased = f * f * (3 - 2 * f);
    final c = Color.lerp(stops[i], stops[i + 1], eased)!;
    return lightMode ? Color.lerp(c, const Color(0xFF3B82F6), 0.16)! : c;
  }

  void _drawEllipticalGlow(
    Canvas canvas, {
    required Offset center,
    required double radiusX,
    required double radiusY,
    required Color color,
    required double peakAlpha,
  }) {
    if (peakAlpha <= 0.002 || radiusX <= 1 || radiusY <= 1) return;
    final a = peakAlpha.clamp(0.0, 1.0);
    final paint = Paint()
      ..shader = ui.Gradient.radial(
        Offset.zero,
        1.0,
        [
          color.withValues(alpha: a),
          color.withValues(alpha: a * 0.56),
          color.withValues(alpha: a * 0.16),
          color.withValues(alpha: 0.0),
        ],
        const [0.0, 0.34, 0.70, 1.0],
      );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(radiusX, radiusY);
    canvas.drawCircle(Offset.zero, 1.0, paint);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final revealRaw = reduceMotion ? 1.0 : introAnimation.value;
    final reveal = 1.0 - math.pow(1.0 - revealRaw, 3).toDouble();
    if (reveal <= 0.001) return;

    // Integer-multiple periodic phase -> zero seam on repeat wrap
    final theta = reduceMotion ? 0.6 : loopAnimation.value * math.pi * 2;
    final curtainH = size.height * heightFraction * (0.45 + 0.55 * reveal);
    final softness = 0.85 + blend * 0.35 + glow * 0.25;
    final swayScale = 0.09 * amplitude.clamp(0.2, 2.0);

    // 1. Soft atmospheric base canopy across the top edge (3 anchor blooms)
    _drawEllipticalGlow(
      canvas,
      center: Offset(
        size.width * (0.14 + math.sin(theta) * swayScale * 0.6),
        -curtainH * 0.06,
      ),
      radiusX: size.width * 0.72 * softness,
      radiusY: curtainH * 0.95 * softness,
      color: _sampleStop(0.05),
      peakAlpha: opacity * reveal * 0.34,
    );

    _drawEllipticalGlow(
      canvas,
      center: Offset(
        size.width * (0.54 + math.cos(theta) * swayScale * 0.7),
        -curtainH * 0.04,
      ),
      radiusX: size.width * 0.76 * softness,
      radiusY: curtainH * 1.02 * softness,
      color: _sampleStop(0.50),
      peakAlpha: opacity * reveal * 0.36,
    );

    _drawEllipticalGlow(
      canvas,
      center: Offset(
        size.width * (0.90 + math.sin(theta + 1.8) * swayScale * 0.5),
        -curtainH * 0.10,
      ),
      radiusX: size.width * 0.62 * softness,
      radiusY: curtainH * 0.82 * softness,
      color: _sampleStop(0.92),
      peakAlpha: opacity * reveal * (lightMode ? 0.22 : 0.24),
    );

    // 2. Flowing foreground aurora ribbons (smoothly swaying & breathing)
    const ribbonSpecs = [
      (baseX: 0.18, colorT: 0.12, freqX: 1, freqY: 2, phase: 0.0, rx: 0.44, ry: 0.88, alpha: 0.32),
      (baseX: 0.46, colorT: 0.42, freqX: 2, freqY: 1, phase: 1.4, rx: 0.48, ry: 0.96, alpha: 0.34),
      (baseX: 0.72, colorT: 0.68, freqX: 1, freqY: 2, phase: 2.9, rx: 0.42, ry: 0.84, alpha: 0.28),
      (baseX: 0.88, colorT: 0.96, freqX: 2, freqY: 1, phase: 4.1, rx: 0.36, ry: 0.68, alpha: 0.20),
    ];

    for (final rb in ribbonSpecs) {
      final dx = math.sin(theta * rb.freqX + rb.phase) * swayScale;
      final breathe = 0.88 + 0.14 * math.cos(theta * rb.freqY + rb.phase * 0.7);
      final dropY = curtainH * (0.04 + 0.06 * math.sin(theta + rb.phase));

      _drawEllipticalGlow(
        canvas,
        center: Offset(size.width * (rb.baseX + dx), dropY),
        radiusX: size.width * rb.rx * (0.9 + blend * 0.22),
        radiusY: curtainH * rb.ry * breathe * (0.9 + glow * 0.18),
        color: _sampleStop(rb.colorT),
        peakAlpha: opacity * reveal * rb.alpha,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) =>
      oldDelegate.reduceMotion != reduceMotion ||
      oldDelegate.lightMode != lightMode ||
      oldDelegate.opacity != opacity ||
      oldDelegate.heightFraction != heightFraction ||
      oldDelegate.amplitude != amplitude ||
      oldDelegate.blend != blend ||
      oldDelegate.glow != glow ||
      oldDelegate.colorStops != colorStops;
}
