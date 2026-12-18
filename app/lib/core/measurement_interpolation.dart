import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:ml_linalg/linalg.dart';
import 'package:state_space/state_space.dart'
    show Observation, SmoothingResult, StructuralModel;

import 'package:trale/core/constants.dart';
import 'package:trale/core/interpolation.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/smoothing.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';

part 'interpolation_base.dart';
part 'interpolation_compute.dart';
part 'interpolation_gaussian.dart';

/// class providing an API to handle interpolation of measurements
class MeasurementInterpolation extends MeasurementInterpolationBaseclass {
  /// singleton constructor
  factory MeasurementInterpolation() => _instance;

  /// single instance creation
  MeasurementInterpolation._internal();

  /// singleton instance
  static MeasurementInterpolation _instance =
      MeasurementInterpolation._internal();

  /// Replace the singleton instance for testing.
  @visibleForTesting
  static set testInstance(MeasurementInterpolation instance) =>
      _instance = instance;

  /// Reset the singleton instance after testing.
  @visibleForTesting
  static void resetInstance() {
    _instance = MeasurementInterpolation._internal();
  }

  /// get measurements
  @override
  MeasurementDatabase get db => MeasurementDatabase();

  @override
  bool get learnsSmoothing => true;

  /// The learned state, or the prior centres before the first refit.
  @override
  SmoothingState get smoothingState =>
      Preferences().smoothingState ?? super.smoothingState;

  @override
  List<KnownRate> get knownRates => Preferences().knownRates;

  /// The user's lose or gain goal from its last change, with how far its
  /// target lay in its direction from the weight then.
  @override
  GoalStart? get goalStart {
    final Preferences prefs = Preferences();
    final DateTime? changedDate = prefs.weightGoalChangedDate;
    final double? target = prefs.userTargetWeight;
    if (_n == 0 ||
        !prefs.targetWeightEnabled ||
        changedDate == null ||
        target == null ||
        prefs.weightGoal == WeightGoal.maintain) {
      return null;
    }
    final int day = _gridIndex(changedDate);
    final List<int> measured = _idxsMeasurements;
    int k = 0;
    while (k + 1 < measured.length && measured[k + 1] <= day) {
      k++;
    }
    final double change = math.log(target / _weights[measured[k]]);
    return GoalStart(
      day: day.toDouble(),
      change: prefs.weightGoal == WeightGoal.lose ? -change : change,
    );
  }
}
