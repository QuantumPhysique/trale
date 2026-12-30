part of '../stats_widgets.dart';

/// Days the full-width card shows the change over.
const List<int> _changeRateDays = <int>[7, 30, 365];

/// Full-width change-rates card (week / month / year columns).
QPBentoCard changeRatesCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
  Color? textColor,
  Color? backgroundColor,
  VoidCallback? onTap,
}) {
  final AppLocalizations l10n = context.l10n;
  return QPBentoCard.statValues(
    name: l10n.change.inCaps,
    unit: Provider.of<TraleNotifier>(context, listen: false).unit.name,
    values: <QPStatValue>[
      for (final int days in _changeRateDays)
        (
          value: statWeight(context, stats.deltaWeightLastNDays(days)),
          label: '$days ${l10n.dayUnit(count: days)}',
        ),
    ],
    delayInMilliseconds: delayInMilliseconds,
    textColor: textColor,
    backgroundColor: backgroundColor,
    onTap: onTap,
  );
}

/// Full-width weight forecast card (today / +1 week / +1 month).
QPBentoCard weightForecastCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
  Color? textColor,
  Color? backgroundColor,
  VoidCallback? onTap,
}) {
  final AppLocalizations l10n = context.l10n;
  return QPBentoCard.statValues(
    name: l10n.weightForecast.inCaps,
    unit: Provider.of<TraleNotifier>(context, listen: false).unit.name,
    values: <QPStatValue>[
      (value: statWeight(context, stats.weightToday), label: l10n.today),
      (
        value: statWeight(context, stats.weightInOneWeek),
        label: '1 ${l10n.weekUnit(count: 1)}',
      ),
      (
        value: statWeight(context, stats.weightInOneMonth),
        label: '1 ${l10n.monthUnit(count: 1)}',
      ),
    ],
    delayInMilliseconds: delayInMilliseconds,
    textColor: textColor,
    backgroundColor: backgroundColor,
    onTap: onTap,
  );
}

/// Inline card: trend per month, as on the home screen.
QPBentoCard monthlyTrendCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final AppLocalizations l10n = context.l10n;
  final String unit = Provider.of<TraleNotifier>(
    context,
    listen: false,
  ).unit.name;
  return QPBentoCard.textInline(
    columnSpan: 8,
    rowSpan: 2,
    label: '${l10n.trend} / ${l10n.month} ($unit)',
    value: weightToString(context, stats.monthlyTrend),
    delayInMilliseconds: delayInMilliseconds,
  );
}

/// Inline card: trend per week relative to body weight.
QPBentoCard weeklyTrendPercentCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final AppLocalizations l10n = context.l10n;
  final double? percent = stats.weeklyTrendPercent;
  return QPBentoCard.textInline(
    columnSpan: 8,
    rowSpan: 2,
    label: '${l10n.trend} / ${l10n.week} (%bw)',
    value: percent == null
        ? '--'
        : percent.toStringAsFixed(trendPercentDecimals),
    reversed: true,
    delayInMilliseconds: delayInMilliseconds,
  );
}
