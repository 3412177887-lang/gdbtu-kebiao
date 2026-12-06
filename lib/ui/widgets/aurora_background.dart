import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Impeller-safe, ultra-lightweight, zero-flicker Flutter Aurora curtain.
///
/// Key mobile performance guarantees (90Hz / 120Hz butter-smooth scrolling):
/// - Zero `saveLayer`, zero `BlendMode.dstIn`, zero `MaskFilter.blur`
/// - Clipped strictly to the top curtain band so lower screen pixels cost 0 GPU
/// - Only 3 overlapping radial blooms (low fragment overdraw)
/// - Throttled ~30fps background repaint via `ValueNotifier` + `RepaintBoundary`
///   so foreground scrolling & taps always get full 60/90/120Hz GPU headroom.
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
  final ValueNotifier<double> _phase = ValueNotifier<double>(0.0);
  double _reveal = 1.0;
  Duration _lastPaint = Duration.zero;
  Duration _lastTick = Duration.zero;

  static const int _minFrameUs = 33000; // ~30fps background drift

  @override
  void initState() {
    super.initState();
    _reveal = widget.intro ? 0.0 : 1.0;
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _phase.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dtUs = _lastTick == Duration.zero
        ? 16667
        : (elapsed - _lastTick).inMicroseconds;
    _lastTick = elapsed;

    // Throttle background aurora repaints to ~30fps to preserve 120Hz UI headroom
    if (_lastPaint != Duration.zero &&
        (elapsed - _lastPaint).inMicroseconds < _minFrameUs) {
      return;
    }
    _lastPaint = elapsed;

    final dt = (dtUs / 1e6).clamp(0.004, 0.08);
    if (_reveal < 1.0) {
      _reveal = (_reveal + dt / 1.2).clamp(0.0, 1.0);
    }
    _phase.value = (_phase.value + dt * 0.32 * widget.speed) % (math.pi * 2);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce && _ticker.isActive) {
      _ticker.stop();
      _reveal = 1.0;
    } else if (!reduce && !_ticker.isActive) {
      _ticker.start();
    }

    final effectiveOpacity =
        widget.lightMode ? widget.opacity * 0.44 : widget.opacity;

    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _AuroraPainter(
            phaseNotifier: _phase,
            revealGetter: () => reduce ? 1.0 : _reveal,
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
  final ValueNotifier<double> phaseNotifier;
  final double Function() revealGetter;
  final bool reduceMotion;
  final List<Color> colorStops;
  final double amplitude;
  final double blend;
  final double heightFraction;
  final double glow;
  final double opacity;
  final bool lightMode;

  _AuroraPainter({
    required this.phaseNotifier,
    required this.revealGetter,
    required this.reduceMotion,
    required this.colorStops,
    required this.amplitude,
    required this.blend,
    required this.heightFraction,
    required this.glow,
    required this.opacity,
    required this.lightMode,
  }) : super(repaint: phaseNotifier);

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
          color.withValues(alpha: a * 0.52),
          color.withValues(alpha: a * 0.14),
          color.withValues(alpha: 0.0),
        ],
        const [0.0, 0.36, 0.72, 1.0],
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

    final rRaw = revealGetter();
    final reveal = 1.0 - math.pow(1.0 - rRaw, 3).toDouble();
    if (reveal <= 0.001) return;

    final theta = reduceMotion ? 0.6 : phaseNotifier.value;
    final curtainH = size.height * heightFraction * (0.45 + 0.55 * reveal);
    final softness = 0.88 + blend * 0.28 + glow * 0.20;
    final sway = 0.09 * amplitude.clamp(0.2, 1.8);

    // Clip strictly to top curtain band so bottom ~55% of viewport has 0 GPU cost
    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(0, 0, size.width, math.min(size.height, curtainH * 1.25)),
    );

    // 3 lightweight overlapping aurora blooms (Emerald -> Sapphire -> Icy Crest)
    _drawEllipticalGlow(
      canvas,
      center: Offset(
        size.width * (0.16 + math.sin(theta) * sway),
        -curtainH * 0.04,
      ),
      radiusX: size.width * 0.66 * softness,
      radiusY: curtainH * 0.96 * softness,
      color: _sampleStop(0.08),
      peakAlpha: opacity * reveal * 0.44,
    );

    _drawEllipticalGlow(
      canvas,
      center: Offset(
        size.width * (0.56 + math.cos(theta) * sway),
        -curtainH * 0.02,
      ),
      radiusX: size.width * 0.70 * softness,
      radiusY: curtainH * 1.02 * (0.94 + 0.08 * math.sin(theta * 2)) * softness,
      color: _sampleStop(0.50),
      peakAlpha: opacity * reveal * 0.46,
    );

    _drawEllipticalGlow(
      canvas,
      center: Offset(
        size.width * (0.90 + math.sin(theta + 1.8) * sway * 0.7),
        -curtainH * 0.08,
      ),
      radiusX: size.width * 0.56 * softness,
      radiusY: curtainH * 0.78 * softness,
      color: _sampleStop(0.94),
      peakAlpha: opacity * reveal * (lightMode ? 0.24 : 0.28),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) =>
      oldDelegate.reduceMotion != reduceMotion ||
      oldDelegate.lightMode != lightMode ||
      oldDelegate.opacity != opacity ||
      oldDelegate.heightFraction != heightFraction;
}
