part of '../linechart.dart';

/// Four-leaf clover marking a day whose measurement has a note.
class _NoteDotPainter extends FlDotPainter {
  _NoteDotPainter({required this.dotRadius, required this.color});

  static final MaterialShapeBorder _shape = MaterialShapeBorder(
    shape: MaterialShapes.sunny,
  );

  final double dotRadius;
  final Color color;

  // The notches between the leaves make the clover look smaller than a dot.
  double get _radius => 1.2 * dotRadius;

  @override
  void draw(Canvas canvas, FlSpot spot, Offset offsetInCanvas) {
    canvas.drawPath(
      _shape.getOuterPath(
        Rect.fromCircle(center: offsetInCanvas, radius: _radius),
      ),
      Paint()..color = color,
    );
  }

  @override
  Size getSize(FlSpot spot) => Size.square(2 * _radius);

  @override
  Color get mainColor => color;

  @override
  FlDotPainter lerp(FlDotPainter a, FlDotPainter b, double t) => b;

  @override
  List<Object?> get props => <Object?>[dotRadius, color];
}
