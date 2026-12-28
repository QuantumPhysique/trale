import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';

Map<int, double> _msMap = <int, double>{
  0: 80.5,
  1: 79.8,
  // 2: 80.6,
  3: 80.2,
  4: 81.2,
  5: 80.9,
  // 6: 80.7,
  7: 80.3,
  8: 79.7,
  9: 80.2,
  10: 80.7,
  11: 80.7,
  12: 80.8,
  13: 79.9,
  14: 81.3,
  15: 80.5,
  16: 81.3,
  17: 80.4,
  18: 81.0,
  19: 81.3,
  20: 81.6,
  21: 81.8,
  22: 81.7,
  23: 81.5,
  24: 82.4,
  25: 81.7,
  26: 82.5,
  27: 81.4,
  28: 81.9,
  29: 81.2,
  30: 81.7,
  31: 81.5,
  32: 82.3,
  33: 81.3,
  // 34: 82.2,
  35: 81.7,
  36: 82.6,
  37: 81.9,
  38: 82.6,
  // 39: 82.6,
  40: 81.6,
  41: 82.5,
  42: 81.7,
  43: 82.5,
  44: 81.3,
  45: 80.8,
  46: 81.0,
  47: 81.4,
  48: 80.8,
  49: 80.8,
  50: 81.3,
  51: 80.6,
  52: 80.8,
  53: 82.3,
  54: 81.3,
  55: 80.7,
  56: 81.3,
  // 57: 80.5,
  // 58: 80.7,
  59: 82.4,
};

List<Measurement> _ms = <Measurement>[
  for (int i in _msMap.keys)
    Measurement(
      weight: _msMap[i]!,
      date: DateTime.now().subtract(Duration(days: i)),
    ),
];

/// Database backed by preview (sample) measurements.
class PreviewDatabase extends MeasurementDatabaseBaseclass {
  /// Creates the preview database.
  PreviewDatabase();

  final List<Measurement> _measurements = _ms;

  /// get sorted measurements
  @override
  List<Measurement> get measurements =>
      _measurements..sort((Measurement a, Measurement b) => b.compareTo(a));
}

/// Interpolation backed by [PreviewDatabase] for UI previews.
class PreviewInterpolation extends MeasurementInterpolationBaseclass {
  /// Creates a preview interpolation instance.
  PreviewInterpolation();

  /// get measurements
  @override
  PreviewDatabase get db => PreviewDatabase();
}
