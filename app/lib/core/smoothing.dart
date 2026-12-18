import 'dart:math' as math;

import 'package:state_space/state_space.dart'
    show
        Component,
        DampedLinearTrend,
        FitResult,
        LogNormalPrior,
        Matern,
        NoiseScale,
        Observation,
        SearchStart,
        StructuralModel,
        fit;
import 'package:trale/core/constants.dart';

/// The components the curve is drawn from: the tissue trend and the
/// week-scale changes, without water and the scale error.
const Set<int> curveComponents = <int>{0, 1};

/// The part of the smoothing learned from one diary's readings.
class SmoothingState {
  /// Creates a [SmoothingState].
  const SmoothingState({
    required this.weekAmplitude,
    required this.waterAmplitude,
    required this.scaleErrorKg,
  });

  /// The prior centres, with the scale error at the display step [stepKg].
  const SmoothingState.prior(double stepKg)
    : weekAmplitude = amplitudePriorCentre,
      waterAmplitude = amplitudePriorCentre,
      scaleErrorKg = stepKg;

  /// Standard deviation of the week-scale changes, as a fraction of body
  /// weight.
  final double weekAmplitude;

  /// Standard deviation of water and gut content, as a fraction of body
  /// weight.
  final double waterAmplitude;

  /// Standard deviation in kg of a reading's error besides its rounding.
  final double scaleErrorKg;
}

/// Variance in kg² of one reading around the weight: the scale error and the
/// rounding to the display step [stepKg].
double readingVarianceKg(double scaleErrorKg, double stepKg) =>
    scaleErrorKg * scaleErrorKg + stepKg * stepKg / 12;

/// A span of days in which the tissue trend follows a change.
class ChangeWindow {
  /// Creates a [ChangeWindow].
  const ChangeWindow({required this.from, required this.to});

  /// First day of the window.
  final double from;

  /// Day the window ends, infinite while it lasts.
  final double to;

  @override
  bool operator ==(Object other) =>
      other is ChangeWindow && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);

  @override
  String toString() => 'ChangeWindow($from, $to)';
}

/// The medium model's rate on a measured day, as it was known that day.
class KnownRate {
  /// Creates a [KnownRate].
  const KnownRate({
    required this.date,
    required this.weight,
    required this.rate,
  });

  /// The measured day.
  final DateTime date;

  /// The day's mean weight in kg when its rate was read.
  final double weight;

  /// The rate as a log ratio per day.
  final double rate;
}

/// A lose or gain goal, as the automatic strength reads it.
class GoalStart {
  /// Creates a [GoalStart].
  const GoalStart({required this.day, required this.change});

  /// Day the goal was last changed.
  final double day;

  /// How far the target lay in the goal's direction from the weight that
  /// day, as a log ratio; negative when the weight was already past it.
  final double change;
}

/// The model of the log weight: a tissue trend whose slope has the sd
/// [slopeSd], or [windowSlopeSd] inside [windows]; week-scale changes;
/// water; and each reading's own error in kg.
StructuralModel smoothingModel({
  required SmoothingState state,
  required double slopeSd,
  required double stepKg,
  List<ChangeWindow> windows = const <ChangeWindow>[],
  double? windowSlopeSd,
}) {
  return StructuralModel(
    <Component>[
      DampedLinearTrend(
        processVariance: 2 * slopeSd * slopeSd / tissueSlopeMemoryInDays,
        timeScale: tissueSlopeMemoryInDays,
      ),
      Matern.threeHalves(
        variance: state.weekAmplitude * state.weekAmplitude,
        lengthScale: weekScaleLengthInDays,
      ),
      Matern.oneHalf(
        variance: state.waterAmplitude * state.waterAmplitude,
        lengthScale: waterLengthInDays,
      ),
    ],
    measurementVariance: readingVarianceKg(state.scaleErrorKg, stepKg),
    noiseScales: <NoiseScale>[
      for (final ChangeWindow window in windows)
        NoiseScale(
          component: 0,
          from: window.from,
          to: window.to,
          factor: math.pow(windowSlopeSd! / slopeSd, 2).toDouble(),
        ),
    ],
  );
}

/// The windows in which the trend follows a change: from the medium model's
/// [rates] on the measured [days], each as it was known that day, and from
/// a [goal].
///
/// A change is read once the rate has stayed at [changeOnRate] or more for
/// [changeOnDays], dated [changeBackDays] back, and is over once it has
/// stayed below [changeOffRate] for [changeOffDays], from the start of that
/// calm. A goal opens a window of [goalChangeDays] on its day, unless its
/// target lies less than [goalSmallestChange] away in its direction or the
/// window ends by the first of [days].
List<ChangeWindow> changeWindows({
  required List<double> days,
  required List<double> rates,
  GoalStart? goal,
}) {
  final List<ChangeWindow> windows = <ChangeWindow>[];
  double? openAt;
  double? streakAt;
  for (int k = changeFirstMeasurements - 1; k < days.length; k++) {
    final double day = days[k];
    final double rate = rates[k].abs();
    if (openAt == null) {
      if (rate < changeOnRate) {
        streakAt = null;
        continue;
      }
      streakAt ??= day;
      if (day - streakAt < changeOnDays) {
        continue;
      }
      double from = math.max(days.first, streakAt - changeBackDays);
      if (windows.isNotEmpty && from <= windows.last.to) {
        from = windows.removeLast().from;
      }
      openAt = from;
      streakAt = null;
    } else {
      if (rate >= changeOffRate) {
        streakAt = null;
        continue;
      }
      streakAt ??= day;
      if (day - streakAt < changeOffDays) {
        continue;
      }
      windows.add(ChangeWindow(from: openAt, to: streakAt));
      openAt = null;
      streakAt = null;
    }
  }
  if (openAt != null) {
    windows.add(ChangeWindow(from: openAt, to: double.infinity));
  }
  if (goal == null ||
      goal.day + goalChangeDays <= days.first ||
      goal.change < goalSmallestChange) {
    return windows;
  }
  return _joined(<ChangeWindow>[
    ...windows,
    ChangeWindow(from: goal.day, to: goal.day + goalChangeDays),
  ]);
}

/// [windows] joined where they overlap or meet.
List<ChangeWindow> _joined(List<ChangeWindow> windows) {
  final List<ChangeWindow> sorted = <ChangeWindow>[...windows]
    ..sort((ChangeWindow a, ChangeWindow b) => a.from.compareTo(b.from));
  final List<ChangeWindow> joined = <ChangeWindow>[];
  for (final ChangeWindow window in sorted) {
    if (joined.isNotEmpty && window.from <= joined.last.to) {
      final ChangeWindow last = joined.removeLast();
      joined.add(
        ChangeWindow(from: last.from, to: math.max(last.to, window.to)),
      );
    } else {
      joined.add(window);
    }
  }
  return joined;
}

/// Whether the amplitudes and the scale error are due for a refit, with
/// [days] with measurements now and [fittedDays] at the last refit.
bool isRefitDue(int days, int fittedDays) =>
    days >= firstRefitDays &&
    (days <= refitEveryDayUpTo
        ? days != fittedDays
        : (days - fittedDays).abs() >= refitIntervalDays);

/// The amplitudes and the scale error at their posterior mode on
/// [observations], refined from [state].
///
/// The priors are centred on [amplitudePriorCentre] and the display step
/// [stepKg].
SmoothingState refitSmoothing({
  required List<Observation> observations,
  required SmoothingState state,
  required double slopeSd,
  required double stepKg,
  List<ChangeWindow> windows = const <ChangeWindow>[],
  double? windowSlopeSd,
}) {
  final double width = 2 * math.log(priorWidthFactor);
  final LogNormalPrior amplitude = LogNormalPrior(
    median: amplitudePriorCentre * amplitudePriorCentre,
    logSd: width,
  );
  final double rounding = readingVarianceKg(0, stepKg);
  // The parameters are the trend's variance and time scale (0, 1), then each
  // Matérn component's variance and length scale (2, 3 and 4, 5).
  final FitResult fitted = fit(
    smoothingModel(
      state: state,
      slopeSd: slopeSd,
      stepKg: stepKg,
      windows: windows,
      windowSlopeSd: windowSlopeSd,
    ),
    observations,
    heldParameters: const <int>{0, 1, 3, 5},
    priors: <int, LogNormalPrior>{2: amplitude, 4: amplitude},
    measurementVariancePrior: LogNormalPrior(
      median: readingVarianceKg(stepKg, stepKg),
      logSd: width,
    ),
    minimumMeasurementVariance: rounding,
    start: SearchStart.previousParameters,
  );
  final List<double> theta = fitted.model.parameters;
  return SmoothingState(
    weekAmplitude: math.sqrt(math.exp(theta[2])),
    waterAmplitude: math.sqrt(math.exp(theta[4])),
    scaleErrorKg: math.sqrt(math.max(0, fitted.measurementVariance - rounding)),
  );
}

/// The logarithm of each day's mean weight at [days], the mean of [counts]
/// readings.
///
/// A reading's variance on the log scale is its variance in kg over its
/// square, so the model's measurement variance stays in kg².
List<Observation> logObservations(
  List<double> days,
  List<double> weights,
  List<int> counts,
) => <Observation>[
  for (int k = 0; k < days.length; k++)
    Observation(
      days[k],
      math.log(weights[k]),
      relativeVariance: 1 / (counts[k] * weights[k] * weights[k]),
    ),
];
