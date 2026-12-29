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

/// Text scale from which the half-width cards are a row higher.
const double _largeTextScale = 1.15;

/// Extend [HomeStat] with its name and what its cards show.
extension HomeStatCard on HomeStat {
  /// Name of the stat in the list to choose it from.
  String title(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return switch (this) {
      HomeStat.timeToTarget => l10n.timeToTarget,
      HomeStat.diffFromTarget => l10n.diffFromTarget,
      HomeStat.targetProgress => l10n.targetProgress.inCaps,
      HomeStat.monthlyTrend => '${l10n.trend.inCaps} / ${l10n.month}',
      HomeStat.weeklyTrend => '${l10n.trend.inCaps} / ${l10n.week} (%bw)',
      HomeStat.calorieBalance => l10n.calorieBalance,
      HomeStat.totalChange => l10n.totalChange.inCaps,
      HomeStat.dailyFluctuation => l10n.dailyFluctuation.inCaps,
      HomeStat.minWeight || HomeStat.allTimeMinWeight => l10n.min.inCaps,
      HomeStat.maxWeight || HomeStat.allTimeMaxWeight => l10n.max.inCaps,
      HomeStat.meanWeight => l10n.mean.inCaps,
      HomeStat.medianWeight => l10n.median.inCaps,
      HomeStat.bmi => l10n.bmi,
      HomeStat.currentStreak => l10n.currentStreak.inCaps,
      HomeStat.maxStreak => l10n.maxStreak.inCaps,
      HomeStat.longestGap => l10n.longestGap.inCaps,
      HomeStat.measurementCount => l10n.measurements,
      HomeStat.measurementFrequency => l10n.measurementFrequency.inCaps,
      HomeStat.timeSinceFirst => l10n.timeSinceFirstMeasurement.inCaps,
    };
  }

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
        unit: date == null
            ? unit
            : '$unit · ${_recordDate(context, notifier, date)}',
        value: statWeight(context, at.weight),
      );
    }

    StatText days(String name, Duration time) => (
      name: name,
      unit: l10n.dayUnit(count: time.inDays),
      value: '${time.inDays}',
    );

    switch (this) {
      case HomeStat.timeToTarget:
        return timeToTargetText(context, stats);
      case HomeStat.diffFromTarget:
        return diffFromTargetText(context, stats);
      case HomeStat.targetProgress:
        return targetProgressText(context, stats);
      case HomeStat.monthlyTrend:
        return (
          name: l10n.trend.inCaps,
          unit: '$unit / ${l10n.month}',
          value: statChange(context, stats.monthlyTrend),
        );
      case HomeStat.weeklyTrend:
        final double? percent = stats.weeklyTrendPercent;
        return (
          name: l10n.trend.inCaps,
          unit: '% / ${l10n.week}',
          value: percent == null
              ? noStatValue
              : withSign(percent.toStringAsFixed(trendPercentDecimals)),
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
              : '±${statWeight(context, fluctuation)}',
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
        return (
          name: l10n.measurements,
          unit: '',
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

/// Day of a record in this year, or else its month and year.
String _recordDate(
  BuildContext context,
  TraleNotifier notifier,
  DateTime date,
) => date.year == DateTime.now().year
    ? notifier.dayFormat(context).format(date)
    : DateFormat.yMMM(context.l10n.localeName).format(date);

/// Extend [HomeLongStat] with its name and its card.
extension HomeLongStatCard on HomeLongStat {
  /// Name of the stat in the list to choose it from.
  String title(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return switch (this) {
      HomeLongStat.changeRates =>
        '${l10n.change.inCaps} (7 / 30 / 365 ${l10n.days})',
      HomeLongStat.forecast => l10n.weightForecast.inCaps,
      HomeLongStat.targetProgress => l10n.targetProgress.inCaps,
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

    final bool largeText =
        MediaQuery.textScalerOf(context).scale(1) > _largeTextScale;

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
      final StatText text = stat.text(context, stats);
      return QPBentoCard.stat(
        columnSpan: card.shape.columnSpan,
        rowSpan:
            card.shape.rowSpan +
            (card.shape == HomeCardShape.half && largeText ? 1 : 0),
        name: text.name,
        unit: text.unit,
        value: text.value,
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
