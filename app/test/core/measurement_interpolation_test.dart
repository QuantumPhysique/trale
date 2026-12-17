import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/interpolation.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/smoothing.dart';

import '../helpers/widget_test_helper.dart';

/// Sixty days of a slow loss with day-to-day noise, one reading a day and a
/// few days skipped, up to today.
List<Measurement> noisyDiary() {
  final Random random = Random(7);
  final DateTime now = DateTime.now();
  return <Measurement>[
    for (int daysAgo = 0; daysAgo < 60; daysAgo++)
      if (daysAgo % 9 != 4)
        Measurement(
          weight: 80 + 0.03 * daysAgo + 0.4 * (random.nextDouble() - 0.5),
          date: now.subtract(Duration(days: daysAgo)),
        ),
  ];
}

/// Thirty mornings on the line 80 kg - 0.05 kg/day, from 2026-01-01.
List<Measurement> line() => <Measurement>[
  for (int day = 0; day < 30; day++)
    Measurement(weight: 80 - 0.05 * day, date: DateTime(2026, 1, 1 + day, 8)),
];

/// A standard normal draw from [random].
double gaussian(Random random) =>
    sqrt(-2 * log(1 - random.nextDouble())) * cos(2 * pi * random.nextDouble());

/// A year of mornings at 80 kg with water of [water] times the weight,
/// relaxing over a day, a scale error of 0.05 kg and rounding to 0.1 kg, from
/// 2026-01-01.
List<Measurement> waterDiary(double water) {
  final Random random = Random(5);
  final double keep = exp(-1);
  double level = water * 80 * gaussian(random);
  final List<Measurement> measurements = <Measurement>[];
  for (int day = 0; day < 365; day++) {
    final double reading = 80 + level + 0.05 * gaussian(random);
    measurements.add(
      Measurement(
        weight: (reading * 10).round() / 10,
        date: DateTime(2026, 1, 1 + day, 8),
      ),
    );
    level =
        keep * level + water * 80 * sqrt(1 - keep * keep) * gaussian(random);
  }
  return measurements;
}

/// The physiological model's interpolation of [measurements] at [strength].
Future<MeasurementInterpolation> interpolate(
  List<Measurement> measurements, [
  InterpolStrength strength = InterpolStrength.medium,
]) async {
  await setUpWidgetTestDependencies(measurements: measurements);
  Preferences().interpolStrength = strength;
  Preferences().physiologicalModel = true;
  MeasurementInterpolation.resetInstance();
  return MeasurementInterpolation();
}

/// Sum of the squared second differences of the displayed curve.
double roughness(MeasurementInterpolation ip) {
  final List<double> w = ip.weights.toList();
  double sum = 0;
  for (int i = 1; i < w.length - 1; i++) {
    sum += pow(w[i + 1] - 2 * w[i] + w[i - 1], 2);
  }
  return sum;
}

void main() {
  tearDown(resetWidgetTestDependencies);

  test('a straight line is followed', () async {
    final MeasurementInterpolation ip = await interpolate(line());

    // The slope's pull towards zero bends the ends by about 0.03 kg.
    for (int day = 0; day < 30; day++) {
      expect(
        ip.interpolationForDay(DateTime(2026, 1, 1 + day)),
        closeTo(80 - 0.05 * day, 0.04),
      );
    }
  });

  test('the projection continues the rate in a straight line', () async {
    final MeasurementInterpolation ip = await interpolate(line());
    final DateTime last = DateTime(2026, 1, 30);
    final double rate = ip.slopeAtDay(last);

    for (int day = 1; day <= 7; day++) {
      final DateTime later = last.add(Duration(days: day));
      expect(ip.slopeAtDay(later), rate);
      expect(
        ip.interpolationForDay(later),
        closeTo(ip.interpolationForDay(last)! + rate * day, 1e-9),
      );
    }
  });

  test('a stronger strength gives a smoother curve', () async {
    final List<double> roughnesses = <double>[
      for (final InterpolStrength strength in <InterpolStrength>[
        InterpolStrength.soft,
        InterpolStrength.medium,
        InterpolStrength.strong,
      ])
        roughness(await interpolate(noisyDiary(), strength)),
    ];

    expect(roughnesses[0], greaterThan(roughnesses[1]));
    expect(roughnesses[1], greaterThan(roughnesses[2]));
  });

  test(
    'a year of readings learns its water and no week-scale changes',
    () async {
      final MeasurementInterpolation ip = await interpolate(waterDiary(0.006));
      await ip.reinitAsync();
      final SmoothingState learned = Preferences().smoothingState!;

      expect(learned.waterAmplitude / 0.006, inInclusiveRange(0.8, 1.2));
      expect(learned.weekAmplitude, lessThan(amplitudePriorCentre));
    },
  );

  test('the rate reads a weekly diary from the tissue level', () async {
    double rate() {
      final MeasurementInterpolation ip = MeasurementInterpolation();
      expect(MeasurementStats().rate, ip.slopeAtDay(DateTime.now()));
      return MeasurementStats().rate / -0.05;
    }

    await interpolate(
      dailyMeasurements((int daysAgo) => 75 + 0.05 * daysAgo, days: 100),
    );
    // At the last reading the tissue slope's fade pulls it to about 77 %.
    expect(rate(), inInclusiveRange(0.7, 0.85));

    await interpolate(<Measurement>[
      for (int daysAgo = 0; daysAgo < 100; daysAgo += 7)
        Measurement(
          weight: 75 + 0.05 * daysAgo,
          date: DateTime.now().subtract(Duration(days: daysAgo)),
        ),
    ]);
    // The level's change over two weeks escapes most of that pull.
    expect(rate(), greaterThan(0.85));
  });

  test('the automatic strength follows a change and a goal', () {
    // Daily rates of 0.8 % a week from day 30 to day 59, calm otherwise.
    final List<double> days = <double>[for (int d = 0; d < 120; d++) d + 0.0];
    final List<double> rates = <double>[
      for (final double d in days) d >= 30 && d < 60 ? -0.008 / 7 : 0,
    ];

    // Read on day 33, dated a week back; over after a calm week from day 60.
    expect(changeWindows(days: days, rates: rates), <ChangeWindow>[
      const ChangeWindow(from: 23, to: 60),
    ]);

    // A goal opens two weeks on its day, joined with a change it overlaps.
    expect(
      changeWindows(
        days: days,
        rates: rates,
        goal: const GoalStart(day: 50, change: 0.02),
      ),
      <ChangeWindow>[const ChangeWindow(from: 23, to: 64)],
    );
    expect(
      changeWindows(
        days: days,
        rates: rates,
        goal: const GoalStart(day: 80, change: 0.02),
      ),
      <ChangeWindow>[
        const ChangeWindow(from: 23, to: 60),
        const ChangeWindow(from: 80, to: 94),
      ],
    );

    // None for a target less than 0.5 % away, one already passed, or a goal
    // over before the first day.
    for (final GoalStart goal in const <GoalStart>[
      GoalStart(day: 80, change: 0.002),
      GoalStart(day: 80, change: -0.02),
      GoalStart(day: -20, change: 0.02),
    ]) {
      expect(
        changeWindows(days: days, rates: rates, goal: goal),
        <ChangeWindow>[const ChangeWindow(from: 23, to: 60)],
      );
    }
  });

  test('the automatic strength keeps the rates it read', () async {
    // Calm for ten weeks, then 1.3 % a week for the last three.
    final MeasurementInterpolation ip = await interpolate(
      dailyMeasurements(
        (int daysAgo) => 80 - 0.15 * max(0, 21 - daysAgo),
        days: 90,
      ),
    );
    Preferences().autoStrength = true;
    await ip.reinitAsync();
    final ChangePhase read = ip.changePhase!;
    expect(read.following, isTrue);

    // A state under which the change would not be read again leaves it.
    Preferences().smoothingState = const SmoothingState(
      weekAmplitude: 0.02,
      waterAmplitude: 0.02,
      scaleErrorKg: 2,
    );
    await ip.reinitAsync();
    expect(ip.changePhase, read);

    Preferences().knownRates = const <KnownRate>[];
    await ip.reinitAsync();
    expect(ip.changePhase, isNot(read));
  });

  test('the grid keeps a last day read earlier in the day', () async {
    final DateTime last = DateTime(2026, 3, 21, 8);
    final MeasurementInterpolation ip = await interpolate(<Measurement>[
      Measurement(weight: 80, date: DateTime(2026, 3, 1, 20)),
      Measurement(weight: 79, date: last),
    ]);

    expect(ip.nDays, 21);
    expect(
      ip.interpolationForDay(last.add(const Duration(days: 7))),
      isNotNull,
    );
  });
}
