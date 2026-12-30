part of '../stats_widgets.dart';

/// Width of the target weight in the shape of its card, relative to it.
const double _reachedTextWidth = 0.7;

/// Whether the trend is in the target range [timeToTarget] is counted to.
bool _isInRange(Duration? timeToTarget) => timeToTarget?.inDays == -1;

/// Whether a target weight to lose or gain towards is reached.
bool isTargetReached(BuildContext context, MeasurementStats stats) {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  return notifier.weightGoal != WeightGoal.maintain &&
      _isInRange(stats.timeToTargetRange(notifier.effectiveTargetRange));
}

/// Name, unit and value of the time until the target weight is reached, or
/// for the maintain goal of the time within the target range.
///
/// While the trend leads elsewhere, of the weight left to the target instead,
/// and in a new diary, of the days until there is a trend.
StatText timeToTargetText(BuildContext context, MeasurementStats stats) {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final AppLocalizations l10n = context.l10n;
  final TargetRange? range = notifier.effectiveTargetRange;
  final double? target = notifier.effectiveTargetWeight;
  if (range == null || target == null) {
    return (name: l10n.timeToTarget, unit: '', value: noStatValue);
  }
  final String weight = notifier.unit.targetToString(
    target,
    notifier.unitPrecision,
  );
  if (isTargetReached(context, stats)) {
    return (name: l10n.targetWeightShort, unit: weight, value: '🥳');
  }
  StatText of(String name, Duration time) {
    final ({String value, String unit}) parts = time.durationParts(context);
    return (name: name, unit: parts.unit, value: parts.value);
  }

  final Duration? timeToRange = stats.timeToTargetRange(range);
  if (_isInRange(timeToRange)) {
    return of(
      l10n.targetHeld(weight: weight),
      Duration(days: stats.daysInTargetRange(range)),
    );
  }
  if (timeToRange != null) {
    return of(l10n.targetIn(weight: weight), timeToRange);
  }
  if (!stats.hasTrend) {
    return of(l10n.forecastIn, Duration(days: stats.daysUntilTrend));
  }
  final double? today = stats.weightToday;
  return (
    name: l10n.targetAway(weight: weight),
    unit: notifier.unit.name,
    value: statWeight(context, today == null ? null : (today - target).abs()),
  );
}

/// Progress on the card of [timeToTargetText]: towards the target, or in a new
/// diary towards the first forecast.
double? timeToTargetProgress(BuildContext context, MeasurementStats stats) {
  final TargetRange? range = Provider.of<TraleNotifier>(
    context,
    listen: false,
  ).effectiveTargetRange;
  return stats.hasTrend ||
          range == null ||
          _isInRange(stats.timeToTargetRange(range))
      ? stats.targetProgress
      : 1 - stats.daysUntilTrend / minTrendDays;
}

/// Inline card: days until target weight is reached, or for the maintain goal
/// days within the target range.
QPBentoCard reachingTargetWeightCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final StatText text = timeToTargetText(context, stats);
  return QPBentoCard.stat(
    columnSpan: 8,
    rowSpan: 3,
    name: text.name,
    unit: text.unit,
    value: text.value,
    progress: timeToTargetProgress(context, stats),
    textColor: Theme.of(context).colorScheme.onPrimaryContainer,
    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
    delayInMilliseconds: delayInMilliseconds,
  );
}

/// Card for the target weight [target] once it is reached.
QPBentoCard targetReachedCard({
  required BuildContext context,
  required double target,
  int delayInMilliseconds = 0,
  VoidCallback? onTap,
}) {
  final ColorScheme colorScheme = Theme.of(context).colorScheme;
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  return QPBentoCard.shaped(
    span: 4,
    m3eShape: MaterialShapes.cookie9Sided,
    backgroundColor: colorScheme.primary,
    delayInMilliseconds: delayInMilliseconds,
    onTap: onTap,
    child: Semantics(
      label: context.l10n.targetWeightReached,
      excludeSemantics: true,
      child: FractionallySizedBox(
        widthFactor: _reachedTextWidth,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(PhosphorIconsFill.trophy, color: colorScheme.onPrimary),
            const SizedBox(height: QPLayout.space * 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                notifier.unit.targetToString(target, notifier.unitPrecision),
                style: Theme.of(context).textTheme.sporty.headlineMedium!
                    .copyWith(color: colorScheme.onPrimary, height: 1),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Text card: number of total measurements (pill shape).
QPBentoCard nMeasurementsCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final String measurementsLabel = AppLocalizations.of(
    context,
  )!.measurements.toLowerCase();
  return QPBentoCard.text(
    columnSpan: 6,
    label: '# $measurementsLabel',
    value: '${stats.globalNMeasurements}',
    delayInMilliseconds: delayInMilliseconds,
  );
}

/// Hero card: total weight change.
QPBentoCard totalChangeCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final String unit = Provider.of<TraleNotifier>(
    context,
    listen: false,
  ).unit.name;
  return QPBentoCard.hero(
    span: 4,
    label: '${context.l10n.totalChange}\n($unit)',
    value: statChange(context, stats.totalChange),
    valueFlex: 3,
    textColor: Theme.of(context).colorScheme.onSecondaryContainer,
    backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
    delayInMilliseconds: delayInMilliseconds,
  );
}

/// Hero card: typical difference of a measurement from the trend.
QPBentoCard dailyFluctuationCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final String unit = Provider.of<TraleNotifier>(
    context,
    listen: false,
  ).unit.name;
  final double? fluctuation = stats.std;
  return QPBentoCard.hero(
    span: 4,
    label: '${context.l10n.dailyFluctuation}\n($unit)',
    value: fluctuation == null
        ? '--'
        : '±${weightToString(context, fluctuation)}',
    valueFlex: 3,
    delayInMilliseconds: delayInMilliseconds,
  );
}

/// Inline card: time since first measurement (number on left, label on right).
QPBentoCard timeSinceFirstCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final String durationStr = stats.globalDeltaTime.durationToString(context);
  final List<String> parts = durationStr.split(' ');
  final String number = parts[0];
  final String unit = parts.length > 1 ? parts.sublist(1).join(' ') : '';
  return QPBentoCard.hero(
    span: 4,
    value: number,
    label: '${context.l10n.timeSinceFirstMeasurement}\n($unit)',
    delayInMilliseconds: delayInMilliseconds,
    textColor: Theme.of(context).colorScheme.onTertiaryContainer,
    backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
  );
}

/// Emphasized 4×4 card: all-time weight maximum with the date it was recorded.
QPBentoCard globalMaxWeightDateCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final ({double? weight, DateTime? date}) record =
      notifier.statsUseInterpolation
      ? stats.globalMaxInterpolatedWeightDate
      : stats.globalMaxWeightDate;
  final String dateStr = record.date != null
      ? notifier.dateFormat(context).format(record.date!)
      : '--';
  final AppLocalizations l10n = context.l10n;
  return QPBentoCard.textInline(
    columnSpan: 8,
    rowSpan: 2,
    label: '${l10n.max} (${notifier.unit.name})\n$dateStr',
    value: weightToString(context, record.weight),
    delayInMilliseconds: delayInMilliseconds,
    reversed: true,
  );
}

/// Emphasized 4×4 card: all-time weight minimum with the date it was recorded.
QPBentoCard globalMinWeightDateCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final ({double? weight, DateTime? date}) record =
      notifier.statsUseInterpolation
      ? stats.globalMinInterpolatedWeightDate
      : stats.globalMinWeightDate;
  final String dateStr = record.date != null
      ? notifier.dateFormat(context).format(record.date!)
      : '--';
  final AppLocalizations l10n = context.l10n;
  return QPBentoCard.textInline(
    columnSpan: 8,
    rowSpan: 2,
    label: '${l10n.min} (${notifier.unit.name})\n$dateStr',
    value: weightToString(context, record.weight),
    delayInMilliseconds: delayInMilliseconds,
  );
}

/// Emphasized card: median weight.
QPBentoCard medianWeightCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final double? weight = notifier.statsUseInterpolation
      ? stats.medianInterpolatedWeight
      : stats.medianWeight;
  return QPBentoCard.textInline(
    columnSpan: 8,
    rowSpan: 2,
    label: '${context.l10n.median} (${notifier.unit.name})',
    value: weightToString(context, weight),
    reversed: true,
    delayInMilliseconds: delayInMilliseconds,
  );
}

/// Emphasized-text card: minimum recorded weight with date
/// (label, value, date).
QPBentoCard minWeightCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final ({double? weight, DateTime? date}) record =
      notifier.statsUseInterpolation
      ? stats.minInterpolatedWeightDate
      : stats.minWeightDate;
  final String dateStr = record.date != null
      ? notifier.dateFormat(context).format(record.date!)
      : '--';
  final AppLocalizations l10n = context.l10n;
  return QPBentoCard.textEmphasized(
    columnSpan: 4,
    rowSpan: 4,
    label: '${l10n.min} (${notifier.unit.name})',
    value: weightToString(context, record.weight),
    sublabel: dateStr,
    delayInMilliseconds: delayInMilliseconds,
  );
}

/// Emphasized-text card: maximum recorded weight with date
/// (value, label, date).
QPBentoCard maxWeightCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final ({double? weight, DateTime? date}) record =
      notifier.statsUseInterpolation
      ? stats.maxInterpolatedWeightDate
      : stats.maxWeightDate;
  final String dateStr = record.date != null
      ? notifier.dateFormat(context).format(record.date!)
      : '--';
  final AppLocalizations l10n = context.l10n;
  return QPBentoCard.textEmphasized(
    columnSpan: 4,
    rowSpan: 4,
    label: '${l10n.max} (${notifier.unit.name})',
    value: weightToString(context, record.weight),
    sublabel: dateStr,
    delayInMilliseconds: delayInMilliseconds,
  );
}

/// Emphasized card: mean weight.
QPBentoCard meanWeightCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final double? weight = notifier.statsUseInterpolation
      ? stats.meanInterpolatedWeight
      : stats.meanWeight;
  return QPBentoCard.textInline(
    columnSpan: 8,
    rowSpan: 2,
    label: '${context.l10n.mean} (${notifier.unit.name})',
    value: weightToString(context, weight),
    delayInMilliseconds: delayInMilliseconds,
  );
}
