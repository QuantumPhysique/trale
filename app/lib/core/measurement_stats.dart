import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:ml_linalg/linalg.dart';
import 'package:ml_linalg/vector.dart';
import 'package:provider/provider.dart';

import 'package:trale/core/constants.dart' as constants;
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/stats_range.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/weight_goal.dart';

/// class providing an API to handle interpolation of measurements
class MeasurementStats {
  /// singleton constructor
  factory MeasurementStats() => _instance;

  /// single instance creation
  MeasurementStats._internal() : _testDb = null, _testIp = null;

  /// Constructor for testing with injected dependencies.
  @visibleForTesting
  MeasurementStats.forTesting({
    MeasurementDatabaseBaseclass? db,
    MeasurementInterpolation? ip,
  }) : _testDb = db,
       _testIp = ip;

  final MeasurementDatabaseBaseclass? _testDb;
  final MeasurementInterpolation? _testIp;

  /// singleton instance
  static MeasurementStats _instance = MeasurementStats._internal();

  /// Replace the singleton instance for testing.
  @visibleForTesting
  static set testInstance(MeasurementStats instance) => _instance = instance;

  /// Reset the singleton instance after testing.
  @visibleForTesting
  static void resetInstance() {
    _instance = MeasurementStats._internal();
  }

  /// get measurementbase
  MeasurementDatabaseBaseclass get db => _testDb ?? MeasurementDatabase();

  /// get interpolation
  MeasurementInterpolation get ip => _testIp ?? MeasurementInterpolation();

  /// get stats range setting
  StatsRange get _statsRange => Preferences().statsRange;

  /// get dates for stats range
  ({DateTime? from, DateTime? to}) get _dates => _statsRange.dates;

  /// cached measurements in stats range
  Vector? _measurements;

  /// get measurements in stats range
  Vector get measurements =>
      _measurements ??= ip.measured(from: fromDate, to: toDate).measurements;

  /// cached diff in stats range
  Vector? _diff;

  /// get measurements in stats range
  Vector get diff =>
      _diff ??= ip.measuredDiff(from: fromDate, to: toDate).difference;

  /// cached weights in stats range
  Vector? _weights;

  /// get weights in stats range
  Vector get weights =>
      _weights ??= ip.weightsInRange(from: fromDate, to: toDate);

  /// get toDate, default to now if null
  DateTime get toDate => _dates.to ?? DateTime.now();

  /// Start of the stats range, at the earliest the first measurement: before
  /// it the interpolation only leads in.
  DateTime get fromDate {
    final DateTime first = db.isEmpty ? DateTime.now() : db.firstDate;
    final DateTime? from = _dates.from;
    return from == null || from.isBefore(first) ? first : from;
  }

  /// get number of measurements in stats range
  int get nMeasurements => measurements.length;

  /// Content-based hash combining date range and interpolation state.
  @override
  int get hashCode => Object.hash(toDate, fromDate, ip.hashCode);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MeasurementStats && hashCode == other.hashCode;

  /// re initialize database
  void reinit() {
    _globalStreakList = null;
    _deltaWeightLastWeek = null;
    _deltaWeightLastMonth = null;
    _deltaWeightLastYear = null;
    _measurements = null;
    _weights = null;
    _diff = null;

    init();
  }

  /// initialize database
  void init() {}

  /// return difference of smoothed weights over last [nDays]
  double? deltaWeightLastNDays(int nDays) {
    final DateTime today = DateTime.now();
    final double? weight = ip.interpolationForDay(today);
    final double? weightLastN = ip.interpolationForDay(
      today.subtract(Duration(days: nDays)),
    );
    if (weight == null || weightLastN == null) {
      return null;
    }
    return weight - weightLastN;
  }

  /// get max weight
  double? get maxWeight => measurements.max();

  /// get max interpolated weight in stats range
  double? get maxInterpolatedWeight => weights.max();

  /// get min weight
  double? get minWeight => measurements.min();

  /// get min interpolated weight in stats range
  double? get minInterpolatedWeight => weights.min();

  /// get max measured weight with date in stats range
  ({double? weight, DateTime? date}) get maxWeightDate {
    if (nMeasurements == 0) {
      return (weight: null, date: null);
    }
    final ({Vector times, Vector measurements}) data = ip.measured(
      from: fromDate,
      to: toDate,
    );
    final int maxIndex = data.measurements.argmax();
    return (
      weight: data.measurements[maxIndex],
      date: DateTime.fromMillisecondsSinceEpoch(data.times[maxIndex].round()),
    );
  }

  /// get min measured weight with date in stats range
  ({double? weight, DateTime? date}) get minWeightDate {
    if (nMeasurements == 0) {
      return (weight: null, date: null);
    }
    final ({Vector times, Vector measurements}) data = ip.measured(
      from: fromDate,
      to: toDate,
    );
    final int minIndex = data.measurements.argmin();
    return (
      weight: data.measurements[minIndex],
      date: DateTime.fromMillisecondsSinceEpoch(data.times[minIndex].round()),
    );
  }

  /// get max interpolated weight with date in stats range
  ({double? weight, DateTime? date}) get maxInterpolatedWeightDate {
    if (nMeasurements == 0) {
      return (weight: null, date: null);
    }
    final Vector dates = ip.timesInRange(from: fromDate, to: toDate);
    final int maxIndex = weights.argmax();
    return (
      weight: weights[maxIndex],
      date: DateTime.fromMillisecondsSinceEpoch(dates[maxIndex].round()),
    );
  }

  /// get min interpolated weight with date in stats range
  ({double? weight, DateTime? date}) get minInterpolatedWeightDate {
    if (nMeasurements == 0) {
      return (weight: null, date: null);
    }
    final Vector dates = ip.timesInRange(from: fromDate, to: toDate);
    final int minIndex = weights.argmin();
    return (
      weight: weights[minIndex],
      date: DateTime.fromMillisecondsSinceEpoch(dates[minIndex].round()),
    );
  }

  /// get mean weight
  double? get meanWeight => measurements.isEmpty ? null : measurements.mean();

  /// get mean interpolated weight in stats range
  double? get meanInterpolatedWeight => weights.isEmpty ? null : weights.mean();

  /// get median weight
  double? get medianWeight =>
      measurements.isEmpty ? null : measurements.median();

  /// get median weight
  double? get medianInterpolatedWeight =>
      weights.isEmpty ? null : weights.median();

  /// get current BMI
  double? currentBMI(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(
      context,
      listen: false,
    );
    if (notifier.userHeight == null) {
      return null;
    }
    final double? weight = weightToday;
    if (weight == null) {
      return null;
    }
    return weight / (notifier.userHeight! * notifier.userHeight! * 0.0001);
  }

  /// Trend weight at the start of the stats range [kg].
  double? get weightAtStart => ip.interpolationForDay(fromDate);

  /// Change of the trend over the stats range [kg]; negative for a loss.
  double? get totalChange {
    final double? start = weightAtStart;
    final double? end = ip.interpolationForDay(toDate);
    if (start == null || end == null) {
      return null;
    }
    return end - start;
  }

  /// the start of the first measurement until now
  /// get time of records
  Duration get deltaTime => toDate.difference(fromDate);

  /// get frequency of taking measurements (in stats range) [/week]
  double? get frequency => 7 * nMeasurements / (deltaTime.inDays + 1);

  ////////////////////////////////////////////////////////////////////
  // Global stats (always computed over the full measurement range) //
  ////////////////////////////////////////////////////////////////////

  /// get total number of measurements (all time)
  int get globalNMeasurements => db.nMeasurements;

  /// the start of the first measurement until now (all time)
  Duration get globalDeltaTime =>
      db.isEmpty ? Duration.zero : DateTime.now().difference(db.firstDate);

  Vector? _globalStreakList;

  /// get list of all streaks (all time)
  Vector get globalStreakList => _globalStreakList ??= _estimateStreakList();

  /// Days in a row with a measurement, up to today, or to yesterday while
  /// today's is still to come.
  Duration get globalCurrentStreak {
    final DateTime now = DateTime.now();
    final DateTime yesterday = DateTime(now.year, now.month, now.day - 1);
    return ip.hasMeasurementOnDay(now) || ip.hasMeasurementOnDay(yesterday)
        ? Duration(days: globalStreakList.last.round())
        : Duration.zero;
  }

  /// get max streak (all time)
  Duration get globalMaxStreak =>
      Duration(days: globalStreakList.max().round());

  /// Longest run of days without a measurement between two measurements
  /// (all time).
  Duration get globalLongestGap {
    int longest = 0;
    int gap = 0;
    bool measured = false;
    for (final double isMS in ip.isMeasurement) {
      if (isMS.round() == 1) {
        longest = max(longest, gap);
        measured = true;
        gap = 0;
      } else if (measured) {
        gap++;
      }
    }
    return Duration(days: longest);
  }

  /// get frequency of taking measurements (all time) [/week]
  double? get globalFrequency {
    if (db.isEmpty) {
      return null;
    }
    final Duration span = DateUtils.dateOnly(
      DateTime.now(),
    ).difference(DateUtils.dateOnly(db.firstDate));
    // Rounded, as a day is an hour shorter or longer when the clocks change.
    final int days = (span.inHours / Duration.hoursPerDay).round() + 1;
    return DateTime.daysPerWeek * globalNMeasurements / days;
  }

  /// get global max weight with date
  ({double? weight, DateTime? date}) get globalMaxWeightDate {
    if (db.nMeasurements == 0) {
      return (weight: null, date: null);
    }
    Measurement currentMax = db.measurements.first;
    for (final Measurement m in db.measurements) {
      if (m.weight > currentMax.weight) {
        currentMax = m;
      }
    }
    return (weight: currentMax.weight, date: currentMax.date);
  }

  /// get global min weight with date
  ({double? weight, DateTime? date}) get globalMinWeightDate {
    if (db.nMeasurements == 0) {
      return (weight: null, date: null);
    }
    Measurement currentMin = db.measurements.first;
    for (final Measurement m in db.measurements) {
      if (m.weight <= currentMin.weight) {
        currentMin = m;
      }
    }
    return (weight: currentMin.weight, date: currentMin.date);
  }

  /// get global interpolated max weight with date
  ({double? weight, DateTime? date}) get globalMaxInterpolatedWeightDate {
    if (db.nMeasurements == 0) {
      return (weight: null, date: null);
    }
    final Vector weights = ip.weightsInRange(
      from: db.firstDate,
      to: DateTime.now(),
    );
    final Vector dates = ip.timesInRange(
      from: db.firstDate,
      to: DateTime.now(),
    );
    // get where weights is max
    final int maxIndex = weights.argmax();
    return (
      weight: weights[maxIndex],
      date: DateTime.fromMillisecondsSinceEpoch(dates[maxIndex].round()),
    );
  }

  /// get global interpolated min weight with date
  ({double? weight, DateTime? date}) get globalMinInterpolatedWeightDate {
    if (db.nMeasurements == 0) {
      return (weight: null, date: null);
    }
    final Vector weights = ip.weightsInRange(
      from: db.firstDate,
      to: DateTime.now(),
    );
    final Vector dates = ip.timesInRange(
      from: db.firstDate,
      to: DateTime.now(),
    );
    // get where weights is min
    final int minIndex = weights.argmin();
    return (
      weight: weights[minIndex],
      date: DateTime.fromMillisecondsSinceEpoch(dates[minIndex].round()),
    );
  }

  // ---- Shared helpers ----

  /// Estimate streak list for a given date range.
  Vector _estimateStreakList() {
    int streak = 0;
    final List<int> streakList = <int>[0]; // catch for no measurements
    for (final double isMS in ip.isMeasurement) {
      if (isMS.round() == 1) {
        streak++;
      } else if (streak > 0) {
        streakList.add(streak);
        streak = 0;
      }
    }
    return Vector.fromList(streakList);
  }

  double? _deltaWeightLastYear;

  /// get weight change [kg] within last month from last measurement
  double? get deltaWeightLastYear =>
      _deltaWeightLastYear ??= deltaWeightLastNDays(365);

  double? _deltaWeightLastMonth;

  /// get weight change [kg] within last month from last measurement
  double? get deltaWeightLastMonth =>
      _deltaWeightLastMonth ??= deltaWeightLastNDays(30);

  double? _deltaWeightLastWeek;

  /// get weight change [kg] within last week from last measurement
  double? get deltaWeightLastWeek =>
      _deltaWeightLastWeek ??= deltaWeightLastNDays(7);

  /// get time until the trend enters [range]
  Duration? timeToTargetRange(TargetRange? range) {
    if (range == null) {
      return null;
    }

    final double? weight = weightToday;
    // if no interpolation value for today, no prediction
    if (weight == null) {
      return null;
    }
    return range.timeToEnter(weight: weight, slope: hasTrend ? rate : 0);
  }

  /// get number of days up to today on which the trend stayed in [range]
  int daysInTargetRange(TargetRange range) {
    final int? idxTo = ip.indexForDay(DateTime.now());
    if (idxTo == null || db.isEmpty) {
      return 0;
    }
    final int idxFirst = ip.indexForDay(db.firstDate) ?? 0;
    int days = 0;
    while (idxTo - days >= idxFirst &&
        range.contains(ip.weights[idxTo - days])) {
      days++;
    }
    return days;
  }

  /// Return the target-weight reference value [kg] for a given day
  ///
  /// * Before [setDate]: constant at [targetWeight].
  /// * Between [setDate] and [targetDate]: linear from [setWeight] to
  ///   [targetWeight].
  /// * After [targetDate]: constant at [targetWeight].
  /// * Maintain goal: constant at [targetWeight], the centre of its range.
  double? referenceAtDay(DateTime day) {
    final TraleNotifier notifier = TraleNotifier();
    final double? targetWeight = notifier.effectiveTargetWeight;
    if (targetWeight == null) {
      return null;
    }

    final DateTime? targetDate = notifier.effectiveTargetWeightDate;
    if (targetDate == null) {
      return targetWeight;
    }

    final DateTime? setDate = notifier.userTargetWeightSetDate;
    final double? setWeight = notifier.userTargetWeightSetWeight;
    if (setDate == null || setWeight == null) {
      return targetWeight;
    }

    final DateTime d = DateTime(day.year, day.month, day.day);
    final DateTime sd = DateTime(setDate.year, setDate.month, setDate.day);
    final DateTime td = DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
    );

    // Before setDate or after targetDate -> constant at targetWeight
    if (d.compareTo(sd) <= 0 || d.compareTo(td) >= 0) {
      return targetWeight;
    }

    // Between setDate and targetDate -> linear interpolation
    final int totalDays = td.difference(sd).inDays;
    final int elapsedDays = d.difference(sd).inDays;
    return setWeight + (targetWeight - setWeight) * (elapsedDays / totalDays);
  }

  /// Return the difference between the interpolated weight and the
  /// target-weight reference for a given [day].
  double? differenceAtDay(DateTime day) {
    final double? interpolation = ip.interpolationForDay(day);
    final double? reference = referenceAtDay(day);
    if (interpolation == null || reference == null) {
      return null;
    }
    return interpolation - reference;
  }

  /// Difference between the trend and the target-weight reference today.
  double? get currentDifference => differenceAtDay(DateTime.now());

  /// Whether a target date asks for another weight today than the target.
  bool get hasPlan =>
      referenceAtDay(DateTime.now()) != TraleNotifier().effectiveTargetWeight;

  /// Whether the trend leads away from the target weight.
  bool get isOffTrack {
    final TargetRange? range = TraleNotifier().effectiveTargetRange;
    return range != null && hasTrend && timeToTargetRange(range) == null;
  }

  /// The rate in kg/day the cards show and the forecasts continue, see
  /// [MeasurementInterpolationBaseclass.slopeAtDay].
  double get rate => ip.slopeAtDay(DateTime.now());

  /// Days until the diary spans the [constants.minTrendDays] a trend needs.
  int get daysUntilTrend {
    if (db.isEmpty) {
      return constants.minTrendDays;
    }
    final Duration span = DateUtils.dateOnly(
      db.lastDate,
    ).difference(DateUtils.dateOnly(db.firstDate));
    // Rounded, as a day is an hour shorter or longer when the clocks change.
    final int days = (span.inHours / Duration.hoursPerDay).round() + 1;
    return max(0, constants.minTrendDays - days);
  }

  /// Whether the diary is long enough for its [rate] to say something.
  bool get hasTrend => daysUntilTrend == 0;

  /// get daily calorie deficit based on [rate] [kcal/day]
  /// give in precision of 10 kcal/day
  int? get dailyDeficit =>
      hasTrend ? (rate * constants.kcalPerKg / 10).round() * 10 : null;

  /// Trend [kg/week], see [rate].
  double? get weeklyTrend => hasTrend ? rate * DateTime.daysPerWeek : null;

  /// [weeklyTrend] relative to [weightToday] [%/week].
  double? get weeklyTrendPercent {
    final double? weight = weightToday;
    final double? trend = weeklyTrend;
    return weight == null || trend == null ? null : 100 * trend / weight;
  }

  /// Trend [kg/month], see [rate].
  double? get monthlyTrend => hasTrend ? rate * 30 : null;

  /// Share of the way from the weight the target was set at to the target
  /// that the trend has covered, or for the maintain goal of the last
  /// [constants.targetRangeDays] days it was within the target range, from 0
  /// to 1; null without a target.
  double? get targetProgress {
    final TraleNotifier notifier = TraleNotifier();
    final double? target = notifier.effectiveTargetWeight;
    final double? start = notifier.userTargetWeightSetWeight;
    final double? weight = weightToday;
    if (notifier.weightGoal == WeightGoal.maintain && target != null) {
      return _shareInRange(notifier.weightGoal.range(target));
    }
    if (target == null || start == null || weight == null || start == target) {
      return null;
    }
    return ((start - weight) / (start - target)).clamp(0, 1);
  }

  /// Share of the last [constants.targetRangeDays] days, or of all days of a
  /// shorter diary, on which the trend was within [range].
  double _shareInRange(TargetRange range) {
    final DateTime from = toDate.subtract(
      const Duration(days: constants.targetRangeDays - 1),
    );
    final Vector weights = ip.weightsInRange(
      from: from.isBefore(db.firstDate) ? db.firstDate : from,
      to: toDate,
    );
    return weights.where(range.contains).length / weights.length;
  }

  /// Mean difference of the measurements from the trend in the stats range
  /// on each weekday [kg], from Monday to Sunday; null for a weekday with
  /// fewer than [constants.minMeasurementsPerWeekday] measurements.
  List<double?> get weekdayDeviation {
    final ({Vector times, Vector difference}) data = ip.measuredDiff(
      from: fromDate,
      to: toDate,
    );
    final List<double> sums = List<double>.filled(DateTime.daysPerWeek, 0);
    final List<int> counts = List<int>.filled(DateTime.daysPerWeek, 0);
    for (int i = 0; i < data.times.length; i++) {
      final int weekday = DateTime.fromMillisecondsSinceEpoch(
        data.times[i].round(),
      ).weekday;
      // The difference is the trend minus the measurement.
      sums[weekday - DateTime.monday] -= data.difference[i];
      counts[weekday - DateTime.monday]++;
    }
    return <double?>[
      for (int day = 0; day < DateTime.daysPerWeek; day++)
        counts[day] < constants.minMeasurementsPerWeekday
            ? null
            : sums[day] / counts[day],
    ];
  }

  /// get interpolated weight today [kg]
  double? get weightToday => ip.interpolationForDay(DateTime.now());

  /// get forecast weight in n days [kg], continued at [rate]
  double? weightInNDays(int nDays) {
    final double? today = weightToday;
    return today == null || !hasTrend ? null : today + rate * nDays;
  }

  /// get forecast weight in 1 week [kg], continued at [rate]
  double? get weightInOneWeek => weightInNDays(7);

  /// get forecast weight in 1 month [kg], continued at [rate]
  double? get weightInOneMonth => weightInNDays(30);

  /// get standard deviation from interpolation
  double? stdLastNDays(int nDays) {
    final Vector diff = ip
        .measuredDiff(
          from: toDate.subtract(Duration(days: nDays)),
          to: toDate,
        )
        .difference;
    if (diff.isEmpty) {
      return null;
    }
    return sqrt(diff.pow(2).mean());
  }

  /// get standard deviation from interpolation in last month
  double? get stdLastMonth => stdLastNDays(30);

  /// get standard deviation from interpolation in last year
  double? get stdLastYear => stdLastNDays(365);

  /// get standard deviation from interpolation in stats range
  double? get std {
    final Vector diff = this.diff;
    if (diff.isEmpty) {
      return null;
    }
    return sqrt(diff.pow(2).mean());
  }
}

/// add extension to Vector for standard deviation
extension VectorStats on Vector {
  /// get index of max value in vector
  int argmax() {
    int maxIndex = 0;
    for (int i = 1; i < length; i++) {
      if (this[i] > this[maxIndex]) {
        maxIndex = i;
      }
    }
    return maxIndex;
  }

  /// get index of min value in vector
  int argmin() {
    int minIndex = 0;
    for (int i = 1; i < length; i++) {
      if (this[i] <= this[minIndex]) {
        minIndex = i;
      }
    }
    return minIndex;
  }
}
