// dart
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart';

/// Animated sine wave widget.
class SineWave extends StatefulWidget {
  /// Constructor.
  const SineWave({
    super.key,
    this.amplitude = 4, // 3 is pb default
    this.wavelength = 40,
    this.speed = 10,
    this.strokeWidth = 4,
    this.sampleStep = 1,
    this.bleed = QPLayout.padding,
    this.verticalPadding = 2 * QPLayout.padding,
    this.color,
  });

  /// Thin variant within its bounds, for a line of text.
  const SineWave.thin({
    super.key,
    this.amplitude = 2,
    this.wavelength = 12,
    this.speed = 10,
    this.strokeWidth = 1.5,
    this.sampleStep = 1,
    this.bleed = 0,
    this.verticalPadding = 2,
    this.color,
  });

  /// Wave amplitude.
  final double amplitude;

  /// Wavelength.
  final double wavelength;

  /// Animation speed.
  final double speed;

  /// Wave color.
  final Color? color;

  /// Stroke width.
  final double strokeWidth;

  /// Sample step size.
  final double sampleStep;

  /// How far the wave reaches past its bounds on both sides.
  final double bleed;

  /// Space above and below the wave.
  final double verticalPadding;

  @override
  State<SineWave> createState() => _SineWaveState();
}

class _SineWaveState extends State<SineWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final DateTime _start;

  @override
  void initState() {
    super.initState();
    _start = DateTime.now();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    )..addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _elapsedSeconds => MediaQuery.disableAnimationsOf(context)
      ? 0
      : DateTime.now().difference(_start).inMilliseconds / 1000.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height:
          widget.amplitude + widget.strokeWidth + 2 * widget.verticalPadding,
      child: CustomPaint(
        painter: SineWavePainter(
          amplitude: widget.amplitude,
          wavelength: widget.wavelength,
          speed: widget.speed,
          elapsed: _elapsedSeconds,
          color: widget.color ?? Theme.of(context).colorScheme.primary,
          strokeWidth: widget.strokeWidth,
          sampleStep: widget.sampleStep,
          bleed: widget.bleed,
        ),
      ),
    );
  }
}

/// Custom painter for rendering a sine wave.
class SineWavePainter extends CustomPainter {
  /// Constructor.
  SineWavePainter({
    required this.amplitude,
    required this.wavelength,
    required this.speed,
    required this.elapsed,
    required this.color,
    required this.strokeWidth,
    required this.sampleStep,
    required this.bleed,
  });

  /// Wave amplitude.
  final double amplitude;

  /// Wavelength.
  final double wavelength;

  /// Animation speed.
  final double speed;

  /// Elapsed time.
  final double elapsed;

  /// Wave color.
  final Color color;

  /// Stroke width.
  final double strokeWidth;

  /// Sample step size.
  final double sampleStep;

  /// How far the wave reaches past its bounds on both sides.
  final double bleed;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..isAntiAlias = true;

    final Path path = Path();
    final double centerY = size.height / 2;
    final double k = 2 * pi / wavelength;
    final double offset = speed * elapsed; // moves wave to the right

    bool started = false;
    for (double x = -bleed; x <= size.width + bleed; x += sampleStep) {
      final double y = centerY + amplitude * sin(k * (x - offset));
      if (!started) {
        path.moveTo(x, y);
        started = true;
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant SineWavePainter old) {
    return old.elapsed != elapsed ||
        old.amplitude != amplitude ||
        old.wavelength != wavelength ||
        old.color != color ||
        old.strokeWidth != strokeWidth;
  }
}
