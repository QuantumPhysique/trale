part of '../linechart.dart';

/// Shapes a measurement can take: the rounded Material shapes, without the
/// pixelated ones.
final List<RoundedPolygon> _expressiveShapes = <RoundedPolygon>[
  for (final RoundedPolygon shape in MaterialShapes.all)
    if (shape != MaterialShapes.pixelCircle &&
        shape != MaterialShapes.pixelTriangle)
      shape,
];

/// Slowest spin of a shape, in rotations per minute.
const double _minRotationsPerMinute = 2;

/// Fastest spin of a shape, in rotations per minute.
const double _maxRotationsPerMinute = 10;

/// Shortest time in seconds a shape lives before it morphs into the next.
const double _minLifetimeSeconds = 5;

/// Longest time in seconds a shape lives before it morphs into the next.
const double _maxLifetimeSeconds = 20;

/// Duration of a morph in seconds.
const double _morphSeconds = 0.65;

/// Extra angle a shape spins during its morph, as Material's morphing
/// indicators speed up while they change shape.
const double _morphExtraAngle = pi;

/// Size of a shape halfway through its morph, relative to its resting size.
const double _morphPeakScale = 1.15;

/// Square the shapes are drawn in, then moved and scaled onto their dot.
const Rect _unitSquare = Rect.fromLTWH(0, 0, 1, 1);

final Map<MaterialShapeBorder, Path> _shapePaths =
    <MaterialShapeBorder, Path>{};

MaterialShapeBorder _randomShape(Random random, [MaterialShapeBorder? other]) {
  final MaterialShapeBorder shape = MaterialShapeBorder(
    shape: _expressiveShapes[random.nextInt(_expressiveShapes.length)],
  );
  return shape == other ? _randomShape(random, other) : shape;
}

/// Angular velocity in radians per second, clockwise on screen.
double _randomVelocity(Random random) =>
    (_minRotationsPerMinute +
        random.nextDouble() *
            (_maxRotationsPerMinute - _minRotationsPerMinute)) *
    2 *
    pi /
    60;

double _randomLifetime(Random random) =>
    _minLifetimeSeconds +
    random.nextDouble() * (_maxLifetimeSeconds - _minLifetimeSeconds);

/// What a shape looks like at one moment: its outline in [_unitSquare], its
/// angle and its scale.
typedef _ExpressiveFrame = ({Path path, double angle, double scale});

/// The shape of one measurement: it spins at its own speed and morphs into
/// the next random shape once its lifetime is over.
class _ExpressiveDot {
  _ExpressiveDot(this._random, double now)
    : _shape = _randomShape(_random),
      _velocity = _randomVelocity(_random),
      _angle = _random.nextDouble() * 2 * pi,
      _angleTime = now {
    _next = _randomShape(_random, _shape);
    // A random point of the first life, so that the shapes do not morph in
    // step.
    _morphStart = now + _random.nextDouble() * _randomLifetime(_random);
  }

  final Random _random;
  MaterialShapeBorder _shape;
  late MaterialShapeBorder _next;
  double _velocity;
  double _angle;
  double _angleTime;
  late double _morphStart;

  // Halfway along the morph to [_next], built once per morph: lerping on from
  // it reuses its morph, where lerping the two shapes would look the morph up
  // in a cache too small for all the shapes morphing at once.
  ShapeBorder? _midway;

  ShapeBorder _morphAt(double progress) {
    final ShapeBorder midway = _midway ??= ShapeBorder.lerp(
      _shape,
      _next,
      0.5,
    )!;
    return progress < 0.5
        ? ShapeBorder.lerp(midway, _shape, 1 - 2 * progress)!
        : ShapeBorder.lerp(midway, _next, 2 * progress - 1)!;
  }

  /// The shape at [time] in seconds, starting its next life if this one is
  /// over.
  _ExpressiveFrame frameAt(double time) {
    final double morphEnd = _morphStart + _morphSeconds;
    if (time >= morphEnd) {
      _angle += _velocity * (morphEnd - _angleTime) + _morphExtraAngle;
      _angleTime = morphEnd;
      _shape = _next;
      _next = _randomShape(_random, _shape);
      _midway = null;
      _velocity = _randomVelocity(_random);
      _morphStart = max(time, morphEnd) + _randomLifetime(_random);
    }
    final double angle = _angle + _velocity * (time - _angleTime);
    if (time < _morphStart) {
      return (
        path: _shapePaths.putIfAbsent(
          _shape,
          () => _shape.getOuterPath(_unitSquare),
        ),
        angle: angle,
        scale: 1,
      );
    }
    final double progress = (time - _morphStart) / _morphSeconds;
    final double eased = Curves.easeInOutCubic.transform(progress);
    return (
      path: _morphAt(eased).getOuterPath(_unitSquare),
      angle: angle + _morphExtraAngle * eased,
      scale: 1 + (_morphPeakScale - 1) * sin(pi * progress),
    );
  }
}

/// Draws a measurement as its expressive shape in the size of a dot.
class _ExpressiveDotPainter extends FlDotPainter {
  _ExpressiveDotPainter({
    required this.dotRadius,
    required this.color,
    required this.frame,
  });

  final double dotRadius;
  final Color color;
  final _ExpressiveFrame frame;

  double get _size => 2 * dotRadius * frame.scale;

  @override
  void draw(Canvas canvas, FlSpot spot, Offset offsetInCanvas) {
    canvas
      ..save()
      ..translate(offsetInCanvas.dx, offsetInCanvas.dy)
      ..rotate(frame.angle)
      ..scale(_size)
      ..translate(-_unitSquare.center.dx, -_unitSquare.center.dy)
      ..drawPath(frame.path, Paint()..color = color)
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
    frame.path,
    frame.angle,
    frame.scale,
  ];
}
