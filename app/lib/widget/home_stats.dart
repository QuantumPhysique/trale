import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/duration_extension.dart';
import 'package:trale/core/home_layout.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/widget/stats_widgets.dart';

/// Extend [HomeStat] with what its cards show.
extension HomeStatCard on HomeStat {
  /// Progress the outline of the stat's card shows, null for none.
  double? progress(BuildContext context, MeasurementStats stats) =>
      switch (this) {
        HomeStat.timeToTarget => timeToTargetProgress(context, stats),
        HomeStat.diffFromTarget ||
        HomeStat.targetProgress => stats.targetProgress,
        _ => null,
      };

  /// Name, unit and value the cards of the stat show.
  StatText text(BuildContext context, MeasurementStats stats) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(
      context,
      listen: false,
    );
    final String unit = notifier.unit.name;
    final bool interpolated = notifier.statsUseInterpolation;

    StatText weight(String name, double? weight) =>
        (name: name, unit: unit, value: statWeight(context, weight));

    StatText record(String name, ({double? weight, DateTime? date}) at) {
      final DateTime? date = at.date;
      return (
        name: name,
        unit: date == null ? unit : '$unit · ${_recordDate(context, date)}',
        value: statWeight(context, at.weight),
      );
    }

    StatText days(String name, Duration time) => (
      name: name,
      unit: l10n.dayUnit(count: time.inDays),
      value: '${time.inDays}',
    );

    switch (this) {
      case HomeStat.currentWeight:
        // The scale shows another number than the curve.
        return (
          name: l10n.weight,
          unit: stats.ip.isSmoothed ? '$unit · ${l10n.smoothed}' : unit,
          value: statWeight(context, stats.weightToday),
        );
      case HomeStat.timeToTarget:
        return timeToTargetText(context, stats);
      case HomeStat.diffFromTarget:
        return diffFromTargetText(context, stats);
      case HomeStat.targetProgress:
        return targetProgressText(context, stats);
      case HomeStat.weeklyTrend:
        return (
          name: l10n.trend.inCaps,
          unit: '$unit / ${l10n.week}',
          value: statRate(context, stats.weeklyTrend),
        );
      case HomeStat.weeklyTrendPercent:
        return (
          name: l10n.trend.inCaps,
          unit: '% / ${l10n.week}',
          value: statPercentChange(stats.weeklyTrendPercent),
        );
      case HomeStat.calorieBalance:
        return calorieBalanceText(context, stats);
      case HomeStat.totalChange:
        return (
          name: l10n.change.inCaps,
          unit: unit,
          value: statChange(context, stats.totalChange),
        );
      case HomeStat.dailyFluctuation:
        final double? fluctuation = stats.std;
        return (
          name: l10n.fluctuation,
          unit: unit,
          value: fluctuation == null
              ? noStatValue
              : '$leftToRightMark±${statWeight(context, fluctuation)}',
        );
      case HomeStat.minWeight:
        return record(
          l10n.lowestWeight,
          interpolated ? stats.minInterpolatedWeightDate : stats.minWeightDate,
        );
      case HomeStat.maxWeight:
        return record(
          l10n.highestWeight,
          interpolated ? stats.maxInterpolatedWeightDate : stats.maxWeightDate,
        );
      case HomeStat.meanWeight:
        return weight(
          l10n.mean.inCaps,
          interpolated ? stats.meanInterpolatedWeight : stats.meanWeight,
        );
      case HomeStat.medianWeight:
        return weight(
          l10n.median.inCaps,
          interpolated ? stats.medianInterpolatedWeight : stats.medianWeight,
        );
      case HomeStat.bmi:
        final double? bmi = stats.currentBMI(context);
        return (
          name: l10n.bmi,
          unit: bmi == null ? '' : bmiCategory(bmi, l10n).category,
          value: bmi == null ? noStatValue : doubleToString(bmi),
        );
      case HomeStat.currentStreak:
        return days(l10n.streak, stats.globalCurrentStreak);
      case HomeStat.maxStreak:
        return days(l10n.maxStreak.inCaps, stats.globalMaxStreak);
      case HomeStat.longestGap:
        return days(l10n.longestGap.inCaps, stats.globalLongestGap);
      case HomeStat.measurementCount:
        final ({String value, String unit}) time = stats.globalDeltaTime
            .durationParts(context);
        return (
          name: l10n.measurements,
          unit: l10n.overTime(time: '${time.value} ${time.unit}'),
          value: '${stats.globalNMeasurements}',
        );
      case HomeStat.measurementFrequency:
        final double? frequency = stats.globalFrequency;
        return (
          name: l10n.measurements,
          unit: '/ ${l10n.week}',
          value: frequency == null
              ? noStatValue
              : frequency.toStringAsFixed(measurementFrequencyDecimals),
        );
      case HomeStat.timeSinceFirst:
        final ({String value, String unit}) time = stats.globalDeltaTime
            .durationParts(context);
        return (name: l10n.tracked, unit: time.unit, value: time.value);
      case HomeStat.allTimeMinWeight:
        return record(
          l10n.allTimeLow,
          interpolated
              ? stats.globalMinInterpolatedWeightDate
              : stats.globalMinWeightDate,
        );
      case HomeStat.allTimeMaxWeight:
        return record(
          l10n.allTimeHigh,
          interpolated
              ? stats.globalMaxInterpolatedWeightDate
              : stats.globalMaxWeightDate,
        );
    }
  }
}

/// Extend [HomeStat] with its card.
extension HomeStatCardBuilder on HomeStat {
  /// The card of the stat, in [backgroundColor] with [textColor] or else in
  /// the card's defaults; [progress] is its outline.
  QPBentoCard card(
    BuildContext context,
    MeasurementStats stats, {
    required int columnSpan,
    required int rowSpan,
    double? progress,
    Color? textColor,
    Color? backgroundColor,
    int delayInMilliseconds = 0,
    VoidCallback? onTap,
  }) {
    final StatText text = this.text(context, stats);
    final bool isStacked = columnSpan <= 2 * rowSpan;
    return QPBentoCard.stat(
      columnSpan: columnSpan,
      rowSpan:
          rowSpan + (isStacked && rowSpan < 4 && hasLargeText(context) ? 1 : 0),
      name: text.name,
      unit: text.unit,
      value: text.value,
      progress: progress,
      textColor: textColor,
      backgroundColor: backgroundColor,
      delayInMilliseconds: delayInMilliseconds,
      onTap: onTap,
    );
  }
}

/// Day of a record in this year, or else its month and year.
String _recordDate(BuildContext context, DateTime date) {
  final String locale = context.l10n.localeName;
  return (date.year == DateTime.now().year
          ? DateFormat.MMMd(locale)
          : DateFormat.yMMM(locale))
      .format(date);
}

/// Extend [HomeLongStat] with its texts and its card.
extension HomeLongStatCard on HomeLongStat {
  /// Name, unit and value of the stat in the list to choose it from; without
  /// a value for the ones that have more than one.
  StatText text(BuildContext context, MeasurementStats stats) {
    final AppLocalizations l10n = context.l10n;
    return switch (this) {
      HomeLongStat.changeRates => (
        name: l10n.change.inCaps,
        unit: '7 / 30 / 365 ${l10n.days}',
        value: '',
      ),
      HomeLongStat.forecast => (
        name: l10n.weightForecast.inCaps,
        unit: '',
        value: '',
      ),
      HomeLongStat.targetProgress => targetProgressText(context, stats),
    };
  }

  /// The full-width card of the stat, in [backgroundColor] with [textColor]
  /// or else in the card's defaults.
  QPBentoCard card(
    BuildContext context,
    MeasurementStats stats, {
    int delayInMilliseconds = 0,
    Color? textColor,
    Color? backgroundColor,
    VoidCallback? onTap,
  }) => switch (this) {
    HomeLongStat.changeRates => changeRatesCard(
      context: context,
      stats: stats,
      delayInMilliseconds: delayInMilliseconds,
      textColor: textColor,
      backgroundColor: backgroundColor,
      onTap: onTap,
    ),
    HomeLongStat.forecast => weightForecastCard(
      context: context,
      stats: stats,
      delayInMilliseconds: delayInMilliseconds,
      textColor: textColor,
      backgroundColor: backgroundColor,
      onTap: onTap,
    ),
    HomeLongStat.targetProgress => targetProgressCard(
      context: context,
      stats: stats,
      delayInMilliseconds: delayInMilliseconds,
      textColor: textColor,
      backgroundColor: backgroundColor,
      onTap: onTap,
    ),
  };
}

/// The stat cards above the chart, in the layout of the settings.
class HomeStatsGrid extends StatelessWidget {
  /// Constructor.
  const HomeStatsGrid({
    this.onTap,
    this.padding = EdgeInsets.zero,
    this.placeholder = false,
    super.key,
  });

  /// Called with the card tapped; null leaves the cards without taps.
  final void Function(HomeCard card)? onTap;

  /// Space around the cards, left out when the grid shows nothing.
  final EdgeInsetsGeometry padding;

  /// Whether an invisible card, a grid cell high, leads the cards, also in
  /// [HomeLayout.none].
  final bool placeholder;

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final HomeLayout layout = notifier.homeLayout;
    final List<HomeCard> cards = layout.cards;
    if (cards.isEmpty && !placeholder) {
      return const SizedBox.shrink();
    }
    final MeasurementStats stats = MeasurementStats();
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final List<HomeStat?> shortStats = notifier.homeShortStats;
    final List<HomeStat> shortDefaults = notifier.defaultHomeShortStats;
    final List<HomeLongStat?> longStats = notifier.homeLongStats;
    final List<HomeLongStat> longDefaults = notifier.defaultHomeLongStats;
    final int delay =
        QPTheme.of(context)!.transitionDuration.normal.inMilliseconds ~/ 2;
    final double maxWidth = QPWindowSize.of(context) == QPWindowSize.compact
        ? double.infinity
        : homeStatsMaxWidth;

    QPBentoCard cardOf(int index, HomeCard card) {
      final VoidCallback? tap = onTap == null ? null : () => onTap!(card);
      final int delayInMilliseconds = index * delay;
      final bool accent = layout.isAccent(card);
      final Color? textColor = accent ? colorScheme.onPrimaryContainer : null;
      final Color? backgroundColor = accent
          ? colorScheme.primaryContainer
          : null;
      if (card.shape.isLong) {
        return (longStats[card.slot] ?? longDefaults[card.slot]).card(
          context,
          stats,
          delayInMilliseconds: delayInMilliseconds,
          textColor: textColor,
          backgroundColor: backgroundColor,
          onTap: tap,
        );
      }
      final HomeStat stat = shortStats[card.slot] ?? shortDefaults[card.slot];
      final bool third = card.shape == HomeCardShape.third;
      final double? target = notifier.effectiveTargetWeight;
      if (third &&
          stat == HomeStat.timeToTarget &&
          target != null &&
          isTargetReached(context, stats)) {
        return targetReachedCard(
          context: context,
          target: target,
          delayInMilliseconds: delayInMilliseconds,
          onTap: tap,
        );
      }
      return stat.card(
        context,
        stats,
        columnSpan: card.shape.columnSpan,
        rowSpan: card.shape.rowSpan,
        progress: third ? stat.progress(context, stats) : null,
        textColor: textColor,
        backgroundColor: backgroundColor,
        delayInMilliseconds: delayInMilliseconds,
        onTap: tap,
      );
    }

    return Padding(
      padding: padding,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: QPBentoGrid(
            children: <QPBentoCard>[
              if (placeholder)
                QPBentoCard(
                  columnSpan: HomeCardShape.full.columnSpan,
                  rowSpan: 1,
                  backgroundColor: Colors.transparent,
                  child: const SizedBox.shrink(),
                ),
              for (final (int index, HomeCard card) in cards.indexed)
                cardOf(index, card),
            ],
          ),
        ),
      ),
    );
  }
}
