part of '../linechart.dart';

/// Shapes the measurements can take: the rounded Material shapes whose
/// rotational symmetry is at most sixfold, so that their spin stays visible,
/// and whose outline is plain enough to read at the size of a dot.
final List<RoundedPolygon> _expressiveShapes = <RoundedPolygon>[
  MaterialShapes.square,
  MaterialShapes.slanted,
  MaterialShapes.arch,
  MaterialShapes.semiCircle,
  MaterialShapes.oval,
  MaterialShapes.pill,
  MaterialShapes.triangle,
  MaterialShapes.arrow,
  MaterialShapes.fan,
  MaterialShapes.diamond,
  MaterialShapes.clamShell,
  MaterialShapes.pentagon,
  MaterialShapes.gem,
  MaterialShapes.cookie4Sided,
  MaterialShapes.cookie6Sided,
  MaterialShapes.clover4Leaf,
  MaterialShapes.ghostish,
  MaterialShapes.bun,
];

/// Widest view in milliseconds whose measurements are drawn as spinning
/// shapes, that of the six-month zoom; zoomed out further, the dots are too
/// small to show a shape and only swell as the wave passes.
const double _maxExpressiveRangeInMs = 180.0 * dayInMs;

/// Shortest time in seconds between two frames of the expressive shapes.
const double _shapeFrameSeconds = 1 / 30;

/// Slowest spin of a measurement's shape, in rotations per minute.
const double _minRotationsPerMinute = 2;

/// Fastest spin of a measurement's shape, in rotations per minute.
const double _maxRotationsPerMinute = 10;

/// Shortest time in seconds the measurements keep a shape.
const double _minLifetimeSeconds = 5;

/// Longest time in seconds the measurements keep a shape.
const double _maxLifetimeSeconds = 10;

/// Time in seconds the wave of morphs takes to cross the chart from right to
/// left.
const double _waveSweepSeconds = 1.5;

/// Longest random lag in seconds of a measurement's morph behind the wave.
const double _waveJitterSeconds = 0.3;

/// Time in seconds the wave takes to pass one measurement: its morph, or its
/// swell while zoomed out.
const double _morphSeconds = 0.4;

/// Number of steps a morph is drawn in, each outline shared by all
/// measurements.
const int _morphSteps = 24;

/// Extra angle a shape spins during its morph, as Material's morphing
/// indicators speed up while they change shape.
const double _morphExtraAngle = pi;

/// Size of a measurement halfway through the wave passing it, relative to its
/// resting size.
const double _wavePeakScale = 1.35;

/// Width of the outline drawn around each shape, as around the plain dots.
const double _dotStrokeWidth = 0.2;

/// Points sampled along an outline to find its area and centroid.
const int _outlineSamples = 64;

/// Square the shapes are drawn in, then moved and scaled onto their dot.
const Rect _unitSquare = Rect.fromLTWH(0, 0, 1, 1);

MaterialShapeBorder _randomShape(Random random, [MaterialShapeBorder? other]) {
  final MaterialShapeBorder shape = MaterialShapeBorder(
    shape: _expressiveShapes[random.nextInt(_expressiveShapes.length)],
  );
  return shape == other ? _randomShape(random, other) : shape;
}

double _randomLifetime(Random random) =>
    _minLifetimeSeconds +
    random.nextDouble() * (_maxLifetimeSeconds - _minLifetimeSeconds);

/// Size of a measurement [progress] through the wave passing it, relative to
/// its resting size.
double _waveScale(double progress) =>
    1 + (_wavePeakScale - 1) * sin(pi * progress);

/// A shape's outline in [_unitSquare], with the centre it spins around and
/// the scale that gives it the area of a plain dot.
class _Outline {
  factory _Outline(ShapeBorder shape) {
    final Path path = shape.getOuterPath(_unitSquare);
    double cross = 0;
    double x = 0;
    double y = 0;
    for (final PathMetric metric in path.computeMetrics()) {
      Offset previous = metric.getTangentForOffset(0)!.position;
      for (int i = 1; i <= _outlineSamples; i++) {
        final Offset point = metric
            .getTangentForOffset(metric.length * i / _outlineSamples)!
            .position;
        final double c = previous.dx * point.dy - point.dx * previous.dy;
        cross += c;
        x += (previous.dx + point.dx) * c;
        y += (previous.dy + point.dy) * c;
        previous = point;
      }
    }
    // The shoelace formula: the area is half of [cross], the centroid the
    // sums over three times [cross]; the dot's circle has an area of pi / 4.
    return _Outline._(
      path,
      Offset(x, y) / (3 * cross),
      sqrt(pi / (2 * cross.abs())),
    );
  }

  _Outline._(this.path, this.centroid, this.scale);

  /// Outline in [_unitSquare].
  final Path path;

  /// Centroid of the outline; lopsided shapes spun around the centre of
  /// their bounding box would wobble.
  final Offset centroid;

  /// Scale that gives the outline the area of a dot's circle.
  final double scale;
}

/// The shape all measurements share and when the wave morphing them into the
/// next one starts.
class _ExpressiveCycle {
  _ExpressiveCycle(this._random)
    : shape = _randomShape(_random),
      morphTime = _randomLifetime(_random) {
    next = _randomShape(_random, shape);
  }

  final Random _random;

  /// Counts the shapes, so that a measurement sees when the next one began.
  int index = 0;

  /// Current shape of the measurements.
  MaterialShapeBorder shape;

  /// Shape the measurements morph into from [morphTime] on.
  late MaterialShapeBorder next;

  /// Time in seconds the wave of morphs to [next] starts at the right edge.
  double morphTime;

  List<_Outline?> _steps = List<_Outline?>.filled(_morphSteps + 1, null);

  double get _waveEnd =>
      morphTime + _waveSweepSeconds + _waveJitterSeconds + _morphSeconds;

  /// Whether the wave is passing over the chart at [time] in seconds.
  bool isWaving(double time) => time >= morphTime && time < _waveEnd;

  /// Moves on to [next] once the wave has morphed every measurement into it.
  void advance(double time) {
    if (time < _waveEnd) {
      return;
    }
    index++;
    shape = next;
    next = _randomShape(_random, shape);
    _steps = List<_Outline?>.filled(_morphSteps + 1, null);
    morphTime = time + _randomLifetime(_random);
  }

  /// The outline [progress] along the morph from [shape] to [next].
  _Outline outlineAt(double progress) {
    final int step = (progress * _morphSteps).round();
    return _steps[step] ??= _Outline(
      ShapeBorder.lerp(shape, next, step / _morphSteps)!,
    );
  }
}

/// What a shape looks like at one moment: its outline, angle and scale.
typedef _ExpressiveFrame = ({_Outline outline, double angle, double scale});

/// The spin of one measurement's shape and when the wave reaches it.
///
/// Zoomed out, only the wave is used.
class _ExpressiveDot {
  _ExpressiveDot(this._random, _ExpressiveCycle cycle)
    : _velocity =
          (_minRotationsPerMinute +
              _random.nextDouble() *
                  (_maxRotationsPerMinute - _minRotationsPerMinute)) *
          2 *
          pi /
          60,
      _angle = _random.nextDouble() * 2 * pi,
      _cycle = cycle.index;

  final Random _random;

  // Clockwise on screen, in radians per second.
  final double _velocity;
  double _angle;
  int _cycle;

  // Fixed once the wave starts, so that panning during it does not move the
  // measurement back and forth across the wavefront.
  double? _delay;

  /// How far the wave has passed this measurement at [time] in seconds within
  /// [cycle], from 0 to 1, with the measurement at [position] across the
  /// chart, from 0 at the left to 1 at the right edge.
  double progressAt(double time, _ExpressiveCycle cycle, double position) {
    if (_cycle != cycle.index) {
      // The cycle moves on only after every morph is over, this one included.
      _angle += _morphExtraAngle;
      _cycle = cycle.index;
      _delay = null;
    }
    if (time < cycle.morphTime) {
      return 0;
    }
    final double delay = _delay ??=
        _waveSweepSeconds * (1 - position) +
        _random.nextDouble() * _waveJitterSeconds;
    return ((time - cycle.morphTime - delay) / _morphSeconds).clamp(0, 1);
  }

  /// The shape at [time] in seconds within [cycle], for a measurement at
  /// [position] across the chart, as in [progressAt].
  _ExpressiveFrame frameAt(
    double time,
    _ExpressiveCycle cycle,
    double position,
  ) {
    final double progress = progressAt(time, cycle, position);
    final double eased = Curves.easeInOutCubic.transform(progress);
    return (
      outline: cycle.outlineAt(eased),
      angle: _angle + _velocity * time + _morphExtraAngle * eased,
      scale: _waveScale(progress),
    );
  }
}

/// Draws a measurement as its expressive shape with the area of a dot.
class _ExpressiveDotPainter extends FlDotPainter {
  _ExpressiveDotPainter({
    required this.dotRadius,
    required this.color,
    required this.strokeColor,
    required this.frame,
  });

  final double dotRadius;
  final Color color;
  final Color strokeColor;
  final _ExpressiveFrame frame;

  double get _size => 2 * dotRadius * frame.scale * frame.outline.scale;

  @override
  void draw(Canvas canvas, FlSpot spot, Offset offsetInCanvas) {
    final double size = _size;
    final Offset centroid = frame.outline.centroid;
    canvas
      ..save()
      ..translate(offsetInCanvas.dx, offsetInCanvas.dy)
      ..rotate(frame.angle)
      ..scale(size)
      ..translate(-centroid.dx, -centroid.dy)
      ..drawPath(frame.outline.path, Paint()..color = color)
      ..drawPath(
        frame.outline.path,
        Paint()
          ..color = strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = _dotStrokeWidth / size,
      )
      ..restore();
  }

  @override
  Size getSize(FlSpot spot) => Size.square(_size);

  @override
  Color get mainColor => color;

  @override
  FlDotPainter lerp(FlDotPainter a, FlDotPainter b, double t) => b;

  @override
  List<Object?> get props => <Object?>[
    dotRadius,
    color,
    strokeColor,
    frame.outline,
    frame.angle,
    frame.scale,
  ];
}
