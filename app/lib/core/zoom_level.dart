import 'dart:math';

import 'package:ml_linalg/linalg.dart';

import 'package:trale/core/constants.dart';
import 'package:trale/core/measurement_interpolation.dart';

/// zoom level for line chart in [month]
enum ZoomLevel {
  /// one month.
  one,

  /// Two months.
  two,

  /// Six months.
  six,

  /// One year.
  year,

  /// Two years.
  twoYear,

  /// Four years.
  fourYear,

  /// All time.
  all,
}

/// extend zoom levels
extension ZoomLevelExtension on ZoomLevel {
  /// Length of the window in months, null for all time.
  int? get months => <ZoomLevel, int?>{
    ZoomLevel.one: 1,
    ZoomLevel.two: 2,
    ZoomLevel.six: 6,
    ZoomLevel.year: 12,
    ZoomLevel.twoYear: 24,
    ZoomLevel.fourYear: 48,
    ZoomLevel.all: null,
  }[this];

  /// Whether the diary is longer than the window.
  bool get isAvailable =>
      months == null ||
      (_times.isNotEmpty &&
          _times.last - months! * 30.0 * dayInMs > _firstMeasurement);

  /// The level shown: this one, or all time in a diary shorter than it.
  ZoomLevel get shown => isAvailable ? this : ZoomLevel.all;

  /// The next wider level, or the narrowest after [ZoomLevel.all].
  ZoomLevel get next =>
      ZoomLevel.values[(shown.index + 1) % ZoomLevel.values.length].shown;

  /// get maxX value in [ms]
  double get maxX {
    if (_times.isEmpty) {
      return _now.millisecondsSinceEpoch.toDouble();
    }
    final double last = MeasurementInterpolation().measured().times.last;
    final double range = switch (shown.months) {
      final int months => months * 30.0 * dayInMs,
      null => last - _firstMeasurement,
    };
    return max(_times.last, last + _leadOut * range);
  }

  /// get minX vale in [ms]
  double get minX {
    if (shown.months case final int months) {
      return maxX - months * 30.0 * dayInMs;
    }
    return _firstMeasurement - _leadIn * (maxX - _firstMeasurement);
  }

  /// get string expression
  String get name => toString().split('.').last;
}

/// The narrowest level at least a day wider than [range] in [ms], null without
/// one.
ZoomLevel? zoomLevelWiderThan(double range) => _availableLevels
    .where((ZoomLevel level) => level.maxX - level.minX > range + dayInMs)
    .firstOrNull;

/// The widest level at least a day narrower than [range] in [ms], null without
/// one.
ZoomLevel? zoomLevelNarrowerThan(double range) => _availableLevels
    .where((ZoomLevel level) => level.maxX - level.minX < range - dayInMs)
    .lastOrNull;

Iterable<ZoomLevel> get _availableLevels =>
    ZoomLevel.values.where((ZoomLevel level) => level.isAvailable);

/// Room before the first measurement, relative to the time since.
const double _leadIn = 0.02;

/// Room after the last measurement, relative to the time shown, for the point
/// at the end of the trend.
const double _leadOut = 0.03;

DateTime get _now => DateTime.now();

Vector get _times => MeasurementInterpolation().times;

/// Time of the first measurement in [ms].
double get _firstMeasurement {
  final Vector measured = MeasurementInterpolation().measured().times;
  return measured.isEmpty
      ? _now.millisecondsSinceEpoch.toDouble()
      : measured.first;
}

/// convert units to string
extension ZoomLevelParsing on int {
  /// convert number to difficulty
  ZoomLevel? toZoomLevel() =>
      this < ZoomLevel.values.length ? ZoomLevel.values[this] : null;
}
