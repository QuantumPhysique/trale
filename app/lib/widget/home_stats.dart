import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/duration_extension.dart';
import 'package:trale/core/home_layout.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/widget/stats_widgets.dart';

/// Most lines of the label of an inline card above the chart: German needs
/// four for the way back into the target range.
const int _labelMaxLines = 4;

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
      HomeStat.calorieBalance => l10n.calorieDeficit.inCaps,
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

  /// Label and value the cards of the stat show.
  StatText text(BuildContext context, MeasurementStats stats) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(
      context,
      listen: false,
    );
    final String unit = notifier.unit.name;
    final bool interpolated = notifier.statsUseInterpolation;

    StatText weightOn(String name, ({double? weight, DateTime? date}) at) {
      final String date = at.date == null
          ? '--'
          : notifier.dateFormat(context).format(at.date!);
      return (
        label: '$name ($unit)\n$date',
        value: weightToString(context, at.weight),
      );
    }

    switch (this) {
      case HomeStat.timeToTarget:
        return timeToTargetText(context, stats);
      case HomeStat.diffFromTarget:
        return (
          label: '${l10n.diffFromTarget} ($unit)',
          value: weightToString(context, stats.currentDifference),
        );
      case HomeStat.targetProgress:
        final double? progress = stats.targetProgress;
        return (
          label: l10n.targetProgress,
          value: progress == null ? '--' : '${(100 * progress).round()} %',
        );
      case HomeStat.monthlyTrend:
        return (
          label: '${l10n.trend} / ${l10n.month} ($unit)',
          value: weightToString(context, stats.monthlyTrend),
        );
      case HomeStat.weeklyTrend:
        return (
          label: '${l10n.trend} / ${l10n.week} (%bw)',
          value:
              stats.weeklyTrendPercent?.toStringAsFixed(trendPercentDecimals) ??
              '--',
        );
      case HomeStat.calorieBalance:
        return (
          label: '${l10n.calorieDeficit}\n(kcal/day)',
          value: '${stats.dailyDeficit}',
        );
      case HomeStat.totalChange:
        return (
          label: '${l10n.totalChange}\n($unit)',
          value: weightToString(context, stats.totalChange),
        );
      case HomeStat.dailyFluctuation:
        final double? fluctuation = stats.std;
        return (
          label: '${l10n.dailyFluctuation}\n($unit)',
          value: fluctuation == null
              ? '--'
              : '±${weightToString(context, fluctuation)}',
        );
      case HomeStat.minWeight:
        return weightOn(
          l10n.min,
          interpolated ? stats.minInterpolatedWeightDate : stats.minWeightDate,
        );
      case HomeStat.maxWeight:
        return weightOn(
          l10n.max,
          interpolated ? stats.maxInterpolatedWeightDate : stats.maxWeightDate,
        );
      case HomeStat.meanWeight:
        return (
          label: '${l10n.mean} ($unit)',
          value: weightToString(
            context,
            interpolated ? stats.meanInterpolatedWeight : stats.meanWeight,
          ),
        );
      case HomeStat.medianWeight:
        return (
          label: '${l10n.median} ($unit)',
          value: weightToString(
            context,
            interpolated ? stats.medianInterpolatedWeight : stats.medianWeight,
          ),
        );
      case HomeStat.bmi:
        final double? bmi = stats.currentBMI(context);
        return (
          label: bmi == null
              ? l10n.bmi
              : '${l10n.bmi}\n${bmiCategory(bmi, l10n).category}',
          value: doubleToString(bmi),
        );
      case HomeStat.currentStreak:
        return (
          label: '${l10n.currentStreak}\n(/ ${l10n.days})',
          value: stats.globalCurrentStreak.streakToStringDays(
            context,
            addLabel: false,
          ),
        );
      case HomeStat.maxStreak:
        return (
          label: l10n.maxStreak,
          value: stats.globalMaxStreak.streakToStringDays(context),
        );
      case HomeStat.longestGap:
        return (
          label: l10n.longestGap,
          value: stats.globalLongestGap.streakToStringDays(context),
        );
      case HomeStat.measurementCount:
        return (
          label: '# ${l10n.measurements.toLowerCase()}',
          value: '${stats.globalNMeasurements}',
        );
      case HomeStat.measurementFrequency:
        return (
          label: '${l10n.measurementFrequency}\n(/ ${l10n.week})',
          value:
              stats.globalFrequency?.toStringAsFixed(
                measurementFrequencyDecimals,
              ) ??
              '--',
        );
      case HomeStat.timeSinceFirst:
        final List<String> parts = stats.globalDeltaTime
            .durationToString(context)
            .split(' ');
        return (
          label:
              '${l10n.timeSinceFirstMeasurement}\n'
              '(${parts.skip(1).join(' ')})',
          value: parts.first,
        );
      case HomeStat.allTimeMinWeight:
        return weightOn(
          l10n.min,
          interpolated
              ? stats.globalMinInterpolatedWeightDate
              : stats.globalMinWeightDate,
        );
      case HomeStat.allTimeMaxWeight:
        return weightOn(
          l10n.max,
          interpolated
              ? stats.globalMaxInterpolatedWeightDate
              : stats.globalMaxWeightDate,
        );
    }
  }
}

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
      final StatText text = (shortStats[card.slot] ?? shortDefaults[card.slot])
          .text(context, stats);
      return card.shape == HomeCardShape.third
          ? QPBentoCard.hero(
              span: card.shape.columnSpan,
              label: text.label,
              value: text.value,
              textColor: textColor,
              backgroundColor: backgroundColor,
              delayInMilliseconds: delayInMilliseconds,
              onTap: tap,
            )
          : QPBentoCard.textInline(
              columnSpan: card.shape.columnSpan,
              rowSpan: card.shape.rowSpan,
              label: text.label,
              value: text.value,
              reversed: card.valueFirst,
              labelMaxLines: _labelMaxLines,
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
