import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trale/core/home_layout.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/widget/home_stats.dart';

import '../helpers/widget_test_helper.dart';

void main() {
  tearDown(resetWidgetTestDependencies);

  /// Shows the hero card for a maintain goal of 75 kg ± 1%.
  Future<void> pumpMaintainCard(
    WidgetTester tester,
    double Function(int daysAgo) weightAt, {
    int days = 20,
  }) async {
    final TraleNotifier notifier = await setUpWidgetTestDependencies(
      measurements: dailyMeasurements(weightAt, days: days),
    );
    notifier.targetWeightEnabled = true;
    notifier.userTargetWeight = 75;
    notifier.weightGoal = WeightGoal.maintain;

    await tester.pumpWidget(
      buildTestApp(
        notifier: notifier,
        child: Builder(
          builder: (BuildContext context) => SizedBox(
            width: 400,
            height: 150,
            child: HomeStat.timeToTarget.card(
              context,
              MeasurementStats(),
              columnSpan: 12,
              rowSpan: 4,
            ),
          ),
        ),
      ),
    );
    await pumpUntilSettled(tester);
  }

  testWidgets('inside the range it counts the days spent there', (
    WidgetTester tester,
  ) async {
    await pumpMaintainCard(tester, (int daysAgo) => 75);

    expect(find.text('20'), findsOneWidget);
    expect(find.textContaining('Holding 75\u00A0kg'), findsOneWidget);
  });

  testWidgets('above the range and falling it counts the way back', (
    WidgetTester tester,
  ) async {
    await pumpMaintainCard(tester, (int daysAgo) => 78 + 0.1 * daysAgo);

    // The smoothed trend lags behind the ramp, so the count may be in weeks.
    expect(find.textContaining('75\u00A0kg in'), findsOneWidget);
  });
}
