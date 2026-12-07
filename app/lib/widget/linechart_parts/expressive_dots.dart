part of '../linechart.dart';

/// Shapes the measurements can take: the rounded Material shapes whose
/// rotational symmetry is at most sixfold, so that their spin stays visible.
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
  MaterialShapes.puffy,
  MaterialShapes.puffyDiamond,
  MaterialShapes.ghostish,
  MaterialShapes.bun,
];

/// Slowest spin of a measurement's shape, in rotations per minute.
const double _minRotationsPerMinute = 2;

/// Fastest spin of a measurement's shape, in rotations per minute.
const double _maxRotationsPerMinute = 10;

/// Shortest time in seconds the measurements keep a shape.
const double _minLifetimeSeconds = 5;

/// Longest time in seconds the measurements keep a shape.
const double _maxLifetimeSeconds = 10;

/// Longest delay in seconds of a measurement's morph, which spreads the
/// morphs of all measurements over this time.
const double _maxMorphDelaySeconds = 1;

/// Number of evenly spaced delays, from none to [_maxMorphDelaySeconds], a
/// measurement's morph can start after.
const int _morphDelaySteps = 11;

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

Path _pathOf(MaterialShapeBorder shape) =>
    _shapePaths.putIfAbsent(shape, () => shape.getOuterPath(_unitSquare));

MaterialShapeBorder _randomShape(Random random, [MaterialShapeBorder? other]) {
  final MaterialShapeBorder shape = MaterialShapeBorder(
    shape: _expressiveShapes[random.nextInt(_expressiveShapes.length)],
  );
  return shape == other ? _randomShape(random, other) : shape;
}

double _randomLifetime(Random random) =>
    _minLifetimeSeconds +
    random.nextDouble() * (_maxLifetimeSeconds - _minLifetimeSeconds);

double _randomMorphDelay(Random random) =>
    random.nextInt(_morphDelaySteps) *
    _maxMorphDelaySeconds /
    (_morphDelaySteps - 1);

/// The shape all measurements share and when they start to morph into the
/// next one.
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

  /// Shape the measurements morph into at [morphTime].
  late MaterialShapeBorder next;

  /// Time in seconds the morphs to [next] start, each after its own delay.
  double morphTime;

  // Halfway along the morph to [next], built once per shape: lerping on from
  // it reuses its morph instead of looking it up for every measurement.
  ShapeBorder? _midway;

  /// Moves on to [next] once every measurement has morphed into it.
  void advance(double time) {
    final double morphsEnd = morphTime + _maxMorphDelaySeconds + _morphSeconds;
    if (time < morphsEnd) {
      return;
    }
    index++;
    shape = next;
    next = _randomShape(_random, shape);
    _midway = null;
    morphTime = max(time, morphsEnd) + _randomLifetime(_random);
  }

  /// The shape partway along the morph from [shape] to [next].
  ShapeBorder morphAt(double progress) {
    final ShapeBorder midway = _midway ??= ShapeBorder.lerp(shape, next, 0.5)!;
    return progress < 0.5
        ? ShapeBorder.lerp(midway, shape, 1 - 2 * progress)!
        : ShapeBorder.lerp(midway, next, 2 * progress - 1)!;
  }
}

/// What a shape looks like at one moment: its outline in [_unitSquare], its
/// angle and its scale.
typedef _ExpressiveFrame = ({Path path, double angle, double scale});

/// The spin of one measurement's shape and the delay of its next morph.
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
      _cycle = cycle.index,
      _delay = _randomMorphDelay(_random);

  final Random _random;

  // Clockwise on screen, in radians per second.
  final double _velocity;
  double _angle;
  int _cycle;
  double _delay;

  /// The shape at [time] in seconds within [cycle].
  _ExpressiveFrame frameAt(double time, _ExpressiveCycle cycle) {
    if (_cycle != cycle.index) {
      // The cycle moves on only after every morph is over, this one included.
      _angle += _morphExtraAngle;
      _cycle = cycle.index;
      _delay = _randomMorphDelay(_random);
    }
    final double angle = _angle + _velocity * time;
    final double progress = ((time - cycle.morphTime - _delay) / _morphSeconds)
        .clamp(0, 1);
    if (progress == 0) {
      return (path: _pathOf(cycle.shape), angle: angle, scale: 1);
    }
    if (progress == 1) {
      return (
        path: _pathOf(cycle.next),
        angle: angle + _morphExtraAngle,
        scale: 1,
      );
    }
    final double eased = Curves.easeInOutCubic.transform(progress);
    return (
      path: cycle.morphAt(eased).getOuterPath(_unitSquare),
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
