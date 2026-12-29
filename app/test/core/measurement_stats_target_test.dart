import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trale/core/interpolation.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/stats_range.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/weight_goal.dart';

import '../helpers/widget_test_helper.dart';

void main() {
  tearDown(resetWidgetTestDependencies);

  group('MeasurementStats.daysInTargetRange', () {
    test('counts back only to the day the trend entered the range', () async {
      await setUpWidgetTestDependencies(
        measurements: dailyMeasurements(
          (int daysAgo) => daysAgo < 10 ? 75 : 80,
        ),
      );
      // Unsmoothed, so that the trend steps into the range on a known day.
      Preferences().interpolStrength = InterpolStrength.none;
      MeasurementInterpolation.resetInstance();

      expect(
        MeasurementStats().daysInTargetRange(WeightGoal.maintain.range(75)),
        10,
      );
    });

    test('is zero while the trend is outside the range', () async {
      await setUpWidgetTestDependencies(
        measurements: dailyMeasurements((int daysAgo) => 80),
      );

      expect(
        MeasurementStats().daysInTargetRange(WeightGoal.maintain.range(75)),
        0,
      );
    });
  });

  test('a single measurement can already be on target', () async {
    await setUpWidgetTestDependencies(
      measurements: dailyMeasurements((int daysAgo) => 75, days: 1),
    );

    final TargetRange range = WeightGoal.maintain.range(75);

    expect(
      MeasurementStats().timeToTargetRange(range),
      const Duration(days: -1),
    );
    expect(MeasurementStats().daysInTargetRange(range), 1);
  });

  test('the maintain goal ignores a stored target date', () async {
    final TraleNotifier notifier = await setUpWidgetTestDependencies(
      measurements: dailyMeasurements((int daysAgo) => 80 + 0.1 * daysAgo),
    );
    final DateTime now = DateTime.now();
    notifier.targetWeightEnabled = true;
    notifier.userTargetWeight = 70;
    notifier.userTargetWeightSetDate = now.subtract(const Duration(days: 20));
    notifier.userTargetWeightDate = now.add(const Duration(days: 60));

    // The lose goal follows the line from the set date to the target date.
    expect(MeasurementStats().referenceAtDay(now), isNot(closeTo(70, 0.01)));

    notifier.weightGoal = WeightGoal.maintain;

    expect(MeasurementStats().referenceAtDay(now), closeTo(70, 0.01));
  });

  test('the total change is the trend today minus at the start', () async {
    await setUpWidgetTestDependencies(
      measurements: dailyMeasurements((int daysAgo) => 80 - 0.1 * daysAgo),
    );
    Preferences().interpolStrength = InterpolStrength.none;
    MeasurementInterpolation.resetInstance();

    // A gain of 0.1 kg a day over 29 days.
    expect(MeasurementStats().totalChange, closeTo(2.9, 0.01));
  });

  test('the target progress is the share of the way, never below 0', () async {
    final TraleNotifier notifier = await setUpWidgetTestDependencies(
      measurements: dailyMeasurements((int daysAgo) => daysAgo < 10 ? 75 : 80),
    );
    Preferences().interpolStrength = InterpolStrength.none;
    MeasurementInterpolation.resetInstance();
    notifier.targetWeightEnabled = true;
    notifier.userTargetWeight = 70;
    notifier.userTargetWeightSetDate = DateTime.now().subtract(
      const Duration(days: 20),
    );

    expect(MeasurementStats().targetProgress, closeTo(0.5, 0.01));

    notifier.userTargetWeight = 90;

    expect(MeasurementStats().targetProgress, 0);
  });

  test('a goal set before weighing in starts at the last weight', () async {
    final DateTime now = DateTime.now();
    final TraleNotifier notifier = await setUpWidgetTestDependencies(
      measurements: <Measurement>[
        for (int daysAgo = 1; daysAgo < 30; daysAgo++)
          Measurement(
            weight: 80,
            date: DateTime(now.year, now.month, now.day - daysAgo, 8),
          ),
      ],
    );
    notifier.targetWeightEnabled = true;
    notifier.userTargetWeight = 70;
    notifier.userTargetWeightSetDate = now;

    expect(notifier.userTargetWeightSetWeight, closeTo(80, 0.01));
    expect(MeasurementStats().targetProgress, closeTo(0, 0.01));
  });

  test('the longest gap counts the days between two measurements', () async {
    final DateTime now = DateTime.now();
    await setUpWidgetTestDependencies(
      measurements: <Measurement>[
        for (final int daysAgo in <int>[0, 1, 2, 8, 9, 20])
          Measurement(weight: 80, date: now.subtract(Duration(days: daysAgo))),
      ],
    );

    expect(MeasurementStats().globalLongestGap, const Duration(days: 10));
  });

  test('the maintain goal counts the last days in its range', () async {
    final TraleNotifier notifier = await setUpWidgetTestDependencies(
      measurements: dailyMeasurements((int daysAgo) => daysAgo < 12 ? 75 : 80),
    );
    Preferences().interpolStrength = InterpolStrength.none;
    MeasurementInterpolation.resetInstance();
    notifier
      ..weightGoal = WeightGoal.maintain
      ..targetWeightEnabled = true
      ..userTargetWeight = 75;

    expect(MeasurementStats().targetProgress, closeTo(12 / 30, 0.01));
  });

  test('there is no trend before the diary spans a week', () async {
    for (final (int days, int left) in <(int, int)>[
      (0, 7),
      (1, 6),
      (5, 2),
      (7, 0),
    ]) {
      await setUpWidgetTestDependencies(
        measurements: dailyMeasurements(
          (int daysAgo) => 80 + 0.2 * daysAgo,
          days: days,
        ),
      );
      final MeasurementStats stats = MeasurementStats();

      expect(stats.daysUntilTrend, left);
      expect(stats.monthlyTrend, left == 0 ? lessThan(0) : isNull);
      expect(stats.weightInOneWeek, left == 0 ? isNotNull : isNull);
    }
  });

  test('the weekday pattern shows the weekday above the trend', () async {
    final DateTime now = DateTime.now();
    await setUpWidgetTestDependencies(
      measurements: dailyMeasurements(
        (int daysAgo) =>
            now.subtract(Duration(days: daysAgo)).weekday == DateTime.monday
            ? 81
            : 80,
        days: 84,
      ),
    );

    final List<double?> deviation = MeasurementStats().weekdayDeviation;

    expect(deviation.first, greaterThan(0.5));
    for (final double? other in deviation.skip(1)) {
      expect(other, lessThan(0));
    }
  });

  test('the range stats start with the first measurement', () async {
    await setUpWidgetTestDependencies(
      measurements: dailyMeasurements((int daysAgo) => 80 + 0.1 * daysAgo),
    );
    final DateTime first = MeasurementDatabase().firstDate;

    for (final StatsRange range in <StatsRange>[
      StatsRange.all,
      StatsRange.lastYear,
    ]) {
      Preferences().statsRange = range;
      MeasurementStats().reinit();

      final DateTime? highest =
          MeasurementStats().maxInterpolatedWeightDate.date;
      expect(DateUtils.isSameDay(highest, first), isTrue, reason: range.name);
      expect(MeasurementStats().totalChange, lessThan(0), reason: range.name);
    }
  });

  test('the range stats end today, not with the forecast', () async {
    await setUpWidgetTestDependencies(
      measurements: dailyMeasurements((int daysAgo) => 70 + 0.1 * daysAgo),
    );

    final DateTime now = DateTime.now();
    final DateTime? minDate = MeasurementStats().minInterpolatedWeightDate.date;

    // The trend's days sit at noon, so the bound is the end of today.
    expect(
      minDate!.isAfter(DateTime(now.year, now.month, now.day + 1)),
      isFalse,
    );
  });

  test(
    'a range that ended earlier leaves the current stats on today',
    () async {
      await setUpWidgetTestDependencies(
        measurements: dailyMeasurements((int daysAgo) => 70 + 0.1 * daysAgo),
      );
      final MeasurementStats stats = MeasurementStats();
      final double today = stats.weightToday!;
      final DateTime now = DateTime.now();
      Preferences().statsRange = StatsRange.custom;
      Preferences().statsRangeFrom = now.subtract(const Duration(days: 20));
      Preferences().statsRangeTo = now.subtract(const Duration(days: 10));
      stats.reinit();

      expect(stats.weightToday, today);
      expect(stats.totalChange, closeTo(-1, 0.1));
    },
  );

  test('the frequency counts the days, not the hours', () async {
    final DateTime now = DateTime.now();
    await setUpWidgetTestDependencies(
      measurements: <Measurement>[
        for (int daysAgo = 0; daysAgo < 4; daysAgo++)
          Measurement(
            weight: 70,
            // The first one late in the evening, less than 4 days ago.
            date: DateTime(now.year, now.month, now.day - daysAgo, 23, 59),
          ),
      ],
    );

    expect(MeasurementStats().globalFrequency, closeTo(7, 0.01));
  });

  test('the streak lasts until a day passes without a measurement', () async {
    final DateTime now = DateTime.now();
    Future<int> streakEnding(int daysAgo) async {
      await setUpWidgetTestDependencies(
        measurements: <Measurement>[
          for (int day = daysAgo; day < daysAgo + 5; day++)
            Measurement(
              weight: 70,
              date: DateTime(now.year, now.month, now.day - day, 8),
            ),
        ],
      );
      return MeasurementStats().globalCurrentStreak.inDays;
    }

    expect(await streakEnding(0), 5);
    expect(await streakEnding(1), 5);
    expect(await streakEnding(2), 0);
  });

  test('an empty diary has stats without a value', () async {
    await setUpWidgetTestDependencies(measurements: <Measurement>[]);
    final MeasurementStats stats = MeasurementStats();

    expect(stats.totalChange, isNull);
    expect(stats.std, isNull);
    expect(stats.minInterpolatedWeightDate.weight, isNull);
    expect(stats.meanInterpolatedWeight, isNull);
    expect(stats.globalFrequency, isNull);
    expect(stats.globalDeltaTime, Duration.zero);
    expect(stats.globalMaxStreak, Duration.zero);
    expect(stats.globalLongestGap, Duration.zero);
  });
}
