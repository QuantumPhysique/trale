part of '../stats_widgets.dart';

/// Transparent card: app icon hero, placed on a given M3 shape.
QPBentoCard iconHeroCard({
  required BuildContext context,
  required RoundedPolygon shape,
  VoidCallback? onTap,
  int delayInMilliseconds = 0,
}) {
  return QPBentoCard.shaped(
    span: 4,
    backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
    delayInMilliseconds: delayInMilliseconds,
    m3eShape: shape,
    rotateDuration: const Duration(seconds: 60),
    onTap: onTap,
    child: LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) => Padding(
        padding: EdgeInsets.only(bottom: constraints.maxHeight * 0.1),
        child: const IconHeroStatScreen(),
      ),
    ),
  );
}

/// [bmi] with a decimal only where it has one.
String _bmiToString(double bmi) => bmi.toStringAsFixed(bmi % 1 == 0 ? 0 : 1);

/// Returns the BMI range string and category label for a given [bmi] value.
({String range, String category}) bmiCategory(
  double bmi,
  AppLocalizations l10n,
) {
  final String underweight = _bmiToString(bmiUnderweightMin);
  final String normal = _bmiToString(bmiNormalMin);
  final String overweight = _bmiToString(bmiOverweightMin);
  final String obese = _bmiToString(bmiObeseMin);
  if (bmi < bmiUnderweightMin) {
    return (range: '< $underweight', category: l10n.bmiSevereUnderweight);
  } else if (bmi < bmiNormalMin) {
    return (range: '$underweight – $normal', category: l10n.bmiUnderweight);
  } else if (bmi < bmiOverweightMin) {
    return (range: '$normal – $overweight', category: l10n.bmiNormal);
  } else if (bmi < bmiObeseMin) {
    return (range: '$overweight – $obese', category: l10n.bmiOverweight);
  } else {
    return (range: '> $obese', category: l10n.bmiObese);
  }
}

/// Card: current BMI with value, range, and category.
QPBentoCard bmiCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final AppLocalizations l10n = context.l10n;
  final double? bmi = stats.currentBMI(context);
  final String bmiStr = doubleToString(bmi);
  final ({String range, String category}) info = bmi != null
      ? bmiCategory(bmi, l10n)
      : (range: '--', category: '--');
  return QPBentoCard(
    columnSpan: 12,
    rowSpan: 3,
    delayInMilliseconds: delayInMilliseconds,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QPLayout.padding,
        vertical: QPLayout.smallPadding,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Align(
              alignment: Alignment.center,
              child: AutoSizeText(
                l10n.bmi,
                style: Theme.of(
                  context,
                ).textTheme.emphasized.bodyLarge!.onSurface(context),
                maxLines: 1,
                textAlign: TextAlign.center,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.center,
              child: AutoSizeText(
                bmiStr,
                style: Theme.of(context).textTheme.sporty.bodyMedium!
                    .onSurface(context)
                    .copyWith(fontSize: 200, height: 0.7),
                maxLines: 1,
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.center,
              child: AutoSizeText(
                '${info.range}\n${info.category}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall!.onSurface(context),
                maxLines: 3,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Name, unit and value of the estimated daily calorie balance.
StatText calorieBalanceText(BuildContext context, MeasurementStats stats) => (
  name: context.l10n.calorieBalanceShort,
  unit: 'kcal / ${context.l10n.dayUnit(count: 1)}',
  value: switch (stats.dailyDeficit) {
    final int balance => withSign('$balance'),
    null => noStatValue,
  },
);

/// Text card: estimated daily calorie balance.
QPBentoCard calorieBalanceCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final StatText text = calorieBalanceText(context, stats);
  return QPBentoCard.stat(
    columnSpan: 8,
    rowSpan: 2,
    name: text.name,
    unit: text.unit,
    value: text.value,
    delayInMilliseconds: delayInMilliseconds,
  );
}

/// Weight left to the target weight or the distance past it, or on the way to
/// a target date the distance from the planned weight of the day.
StatText diffFromTargetText(BuildContext context, MeasurementStats stats) {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final AppLocalizations l10n = context.l10n;
  final String unit = notifier.unit.name;
  final double? difference = stats.currentDifference;
  if (difference == null) {
    return (name: l10n.toTarget, unit: unit, value: noStatValue);
  }
  final WeightGoal goal = notifier.weightGoal;
  final double left = goal == WeightGoal.gain ? -difference : difference;
  final String name;
  if (goal == WeightGoal.maintain &&
      _isInRange(stats.timeToTargetRange(notifier.effectiveTargetRange))) {
    // Either side is fine, so the name does not judge.
    return (
      name: l10n.fromTarget,
      unit: unit,
      value: statChange(context, difference),
    );
  }
  if (stats.hasPlan) {
    name = left < 0 ? l10n.aheadOfPlan : l10n.behindPlan;
  } else if (goal != WeightGoal.maintain && left > 0) {
    name = l10n.toTarget;
  } else {
    name = difference < 0 ? l10n.belowTarget : l10n.aboveTarget;
  }
  return (name: name, unit: unit, value: statWeight(context, difference.abs()));
}

/// Text card: distance from the target weight or from the plan to it.
QPBentoCard diffFromTargetCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final StatText text = diffFromTargetText(context, stats);
  return QPBentoCard.textEmphasized(
    columnSpan: 4,
    rowSpan: 5,
    label: '${text.name} (${text.unit})',
    value: text.value,
    textColor: Theme.of(context).colorScheme.onTertiaryContainer,
    backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
    delayInMilliseconds: delayInMilliseconds,
  );
}

/// Name, unit and value of the progress towards the target weight, or for the
/// maintain goal of the time within the target range.
StatText targetProgressText(BuildContext context, MeasurementStats stats) {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final AppLocalizations l10n = context.l10n;
  final double? target = notifier.effectiveTargetWeight;
  final double? progress = stats.targetProgress;
  final bool maintain =
      target != null && notifier.weightGoal == WeightGoal.maintain;
  return (
    name: maintain ? l10n.inTargetRange : l10n.targetProgress.inCaps,
    unit: maintain
        ? l10n.lastNDays(count: targetRangeDays)
        : target == null
        ? ''
        : l10n.progressTo(
            weight: notifier.unit.targetToString(
              target,
              notifier.unitPrecision,
            ),
          ),
    value: progress == null
        ? noStatValue
        : NumberFormat.percentPattern(l10n.localeName).format(progress),
  );
}

/// Full-width card: progress towards the target weight, as a bar between its
/// name and its value.
QPBentoCard targetProgressCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
  Color? textColor,
  Color? backgroundColor,
  VoidCallback? onTap,
}) {
  final StatText text = targetProgressText(context, stats);
  return QPBentoCard.stat(
    columnSpan: 12,
    rowSpan: 2,
    name: text.name,
    unit: text.unit,
    value: text.value,
    progress: stats.targetProgress ?? 0,
    delayInMilliseconds: delayInMilliseconds,
    textColor: textColor,
    backgroundColor: backgroundColor,
    onTap: onTap,
  );
}
