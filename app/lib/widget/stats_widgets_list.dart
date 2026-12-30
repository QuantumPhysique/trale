import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/home_layout.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/widget/home_stats.dart';
import 'package:trale/widget/stats_widgets.dart';

/// Range-based statistics widgets laid out as a bento grid.
class StatsWidgetsList extends StatefulWidget {
  /// Constructor.
  const StatsWidgetsList({super.key});

  @override
  State<StatsWidgetsList> createState() => _StatsWidgetsListState();
}

class _StatsWidgetsListState extends State<StatsWidgetsList> {
  RoundedPolygon _iconShape = nextHeroShape();

  void _cycleIconShape() =>
      setState(() => _iconShape = nextHeroShape(_iconShape));

  @override
  Widget build(BuildContext context) {
    final MeasurementStats stats = MeasurementStats();
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final int delay = QPTheme.of(
      context,
    )!.transitionDuration.normal.inMilliseconds;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: QPLayout.padding),
      child: QPBentoGrid(
        children: <QPBentoCard>[
          changeRatesCard(context: context, stats: stats),
          diffFromTargetCard(context: context, stats: stats),
          HomeStat.calorieBalance.card(
            context,
            stats,
            columnSpan: 8,
            rowSpan: 2,
          ),
          HomeStat.timeToTarget.card(
            context,
            stats,
            columnSpan: 8,
            rowSpan: 3,
            progress: HomeStat.timeToTarget.progress(context, stats),
            textColor: colorScheme.onPrimaryContainer,
            backgroundColor: colorScheme.primaryContainer,
          ),
          weightForecastCard(context: context, stats: stats),
          minWeightCard(context: context, stats: stats),
          iconHeroCard(
            context: context,
            shape: _iconShape,
            onTap: _cycleIconShape,
            delayInMilliseconds: delay ~/ 2,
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
          weeklyTrendCard(context: context, stats: stats),
          weeklyTrendPercentCard(context: context, stats: stats),
          targetProgressCard(context: context, stats: stats),
          bmiCard(context: context, stats: stats),
        ],
      ),
    );
  }
}

/// All-time (global) statistics widgets.
class GlobalStatsWidgetsList extends StatelessWidget {
  /// Constructor.
  const GlobalStatsWidgetsList({super.key});

  @override
  Widget build(BuildContext context) {
    final MeasurementStats stats = MeasurementStats();
    final int delay = QPTheme.of(
      context,
    )!.transitionDuration.normal.inMilliseconds;

    return QPBentoGrid(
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
    );
  }
}
