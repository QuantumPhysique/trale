import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/widget/stats_widgets.dart';

/// Shapes used for the trale icon card — cycled on tap.
final List<RoundedPolygon> _iconHeroShapes = <RoundedPolygon>[
  MaterialShapes.sunny,
  MaterialShapes.cookie4Sided,
  MaterialShapes.cookie6Sided,
  MaterialShapes.cookie7Sided,
  MaterialShapes.cookie9Sided,
  MaterialShapes.cookie12Sided,
  MaterialShapes.clover4Leaf,
  MaterialShapes.gem,
];

/// Range-based statistics widgets laid out as a bento grid.
class StatsWidgetsList extends StatefulWidget {
  /// Constructor.
  const StatsWidgetsList({super.key});

  @override
  State<StatsWidgetsList> createState() => _StatsWidgetsListState();
}

class _StatsWidgetsListState extends State<StatsWidgetsList> {
  RoundedPolygon _iconShape =
      _iconHeroShapes[Random().nextInt(_iconHeroShapes.length)];

  void _cycleIconShape() {
    setState(() {
      RoundedPolygon next;
      do {
        next = _iconHeroShapes[Random().nextInt(_iconHeroShapes.length)];
      } while (next == _iconShape);
      _iconShape = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final MeasurementStats stats = MeasurementStats();
    final int delay = QPTheme.of(
      context,
    )!.transitionDuration.normal.inMilliseconds;
    const double padding = QPLayout.padding;

    return Column(
      children: <Widget>[
        const SizedBox(height: padding),
        QPBentoGrid(
          children: <QPBentoCard>[
            changeRatesCard(context: context, stats: stats),
            diffFromTargetCard(context: context, stats: stats),
            calorieDeficitCard(context: context, stats: stats),
            reachingTargetWeightCard(context: context, stats: stats),
            weightForecastCard(context: context, stats: stats),
            minWeightCard(context: context, stats: stats),
            iconHeroCard(
              context: context,
              shape: _iconShape,
              onTap: _cycleIconShape,
              delayInMilliseconds: (delay / 2).toInt(),
            ),
            maxWeightCard(
              context: context,
              stats: stats,
              delayInMilliseconds: delay,
            ),
            meanWeightCard(
              context: context,
              stats: stats,
              delayInMilliseconds: delay,
            ),
            totalChangeCard(
              context: context,
              stats: stats,
              delayInMilliseconds: delay,
            ),
            medianWeightCard(
              context: context,
              stats: stats,
              delayInMilliseconds: delay,
            ),
            weekdayPatternCard(
              context: context,
              stats: stats,
              delayInMilliseconds: delay,
            ),
            dailyFluctuationCard(context: context, stats: stats),
            monthlyTrendCard(context: context, stats: stats),
            weeklyTrendPercentCard(context: context, stats: stats),
            targetProgressCard(context: context, stats: stats),
            bmiCard(context: context, stats: stats),
          ],
        ),
        const SizedBox(height: padding),
      ],
    );
  }
}

/// All-time (global) statistics widgets with a section heading.
class GlobalStatsWidgetsList extends StatelessWidget {
  /// Constructor.
  const GlobalStatsWidgetsList({super.key});

  @override
  Widget build(BuildContext context) {
    final MeasurementStats stats = MeasurementStats();
    final int delay = QPTheme.of(
      context,
    )!.transitionDuration.normal.inMilliseconds;
    const double padding = QPLayout.padding;

    return Padding(
      padding: const EdgeInsets.only(bottom: padding),
      child: QPBentoGrid(
        children: <QPBentoCard>[
          nMeasurementsCard(
            context: context,
            stats: stats,
            delayInMilliseconds: delay,
          ),
          currentStreakCard(
            context: context,
            stats: stats,
            delayInMilliseconds: delay,
          ),
          maxStreakCard(context: context, stats: stats),
          longestGapCard(context: context, stats: stats),
          timeSinceFirstCard(context: context, stats: stats),
          globalMaxWeightDateCard(
            context: context,
            stats: stats,
            delayInMilliseconds: delay,
          ),
          globalMinWeightDateCard(
            context: context,
            stats: stats,
            delayInMilliseconds: delay,
          ),
          measurementFrequencyCard(context: context, stats: stats),
        ],
      ),
    );
  }
}
