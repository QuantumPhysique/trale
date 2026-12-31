part of '../stats_widgets.dart';

/// Smallest font size of the BMI category, for the long words of some
/// languages.
const double _minBmiCategorySize = 8;

/// Size of the icon on its shape, relative to the shape.
const double _heroIconSize = 0.4;

/// Shapes of [iconHeroCard].
final List<RoundedPolygon> _heroShapes = <RoundedPolygon>[
  MaterialShapes.sunny,
  MaterialShapes.cookie4Sided,
  MaterialShapes.cookie6Sided,
  MaterialShapes.cookie7Sided,
  MaterialShapes.cookie9Sided,
  MaterialShapes.cookie12Sided,
  MaterialShapes.clover4Leaf,
  MaterialShapes.gem,
];

/// A random shape for [iconHeroCard], other than the [current] one.
RoundedPolygon nextHeroShape([RoundedPolygon? current]) {
  final List<RoundedPolygon> shapes = <RoundedPolygon>[
    for (final RoundedPolygon shape in _heroShapes)
      if (shape != current) shape,
  ];
  return shapes[Random().nextInt(shapes.length)];
}

/// Card: [icon], or the logo of the app, on a slowly turning [shape].
QPBentoCard iconHeroCard({
  required BuildContext context,
  required RoundedPolygon shape,
  IconData? icon,
  VoidCallback? onTap,
  int delayInMilliseconds = 0,
}) {
  final ColorScheme colorScheme = Theme.of(context).colorScheme;
  return QPBentoCard.shaped(
    span: 4,
    backgroundColor: icon == null
        ? colorScheme.surfaceContainerHighest
        : colorScheme.tertiaryContainer,
    delayInMilliseconds: delayInMilliseconds,
    m3eShape: shape,
    rotateDuration: const Duration(seconds: 60),
    onTap: onTap,
    child: LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) =>
          switch (icon) {
            final IconData icon => Icon(
              icon,
              size: constraints.maxHeight * _heroIconSize,
              color: colorScheme.onTertiaryContainer,
            ),
            null => Padding(
              padding: EdgeInsets.symmetric(
                vertical: constraints.maxHeight * 0.05,
              ),
              child: Semantics(label: 'trale', child: const TraleMark()),
            ),
          },
    ),
  );
}

/// [bmi] with a decimal only where it has one.
String _bmiToString(double bmi) => bmi.toStringAsFixed(bmi % 1 == 0 ? 0 : 1);

/// Bounds and name of the weight category the [bmi] is in.
({String range, String category}) bmiCategory(
  double bmi,
  AppLocalizations l10n,
) {
  final String underweight = _bmiToString(bmiUnderweightMin);
  final String normal = _bmiToString(bmiNormalMin);
  final String overweight = _bmiToString(bmiOverweightMin);
  final String obese = _bmiToString(bmiObeseMin);
  return switch (bmi) {
    < bmiUnderweightMin => (
      range: '< $underweight',
      category: l10n.bmiSevereUnderweight,
    ),
    < bmiNormalMin => (
      range: '$underweight – $normal',
      category: l10n.bmiUnderweight,
    ),
    < bmiOverweightMin => (
      range: '$normal – $overweight',
      category: l10n.bmiNormal,
    ),
    < bmiObeseMin => (
      range: '$overweight – $obese',
      category: l10n.bmiOverweight,
    ),
    _ => (range: '> $obese', category: l10n.bmiObese),
  };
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

/// Card: current BMI with value, range, and category.
QPBentoCard bmiCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final TextTheme textTheme = Theme.of(context).textTheme;
  final AppLocalizations l10n = context.l10n;
  final double? bmi = stats.currentBMI(context);
  final ({String range, String category})? info = bmi == null
      ? null
      : bmiCategory(bmi, l10n);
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
        children: <Widget>[
          Expanded(
            child: AutoSizeText(
              l10n.bmi,
              style: textTheme.emphasized.bodyLarge!.onSurface(context),
              maxLines: 1,
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Center(
              child: AutoSizeText(
                bmi == null ? noStatValue : doubleToString(bmi),
                style: textTheme.sporty.bodyMedium!
                    .onSurface(context)
                    .copyWith(fontSize: 200, height: 0.7),
                maxLines: 1,
              ),
            ),
          ),
          Expanded(
            child: AutoSizeText(
              info == null ? noStatValue : '${info.range}\n${info.category}',
              style: textTheme.bodySmall!.onSurface(context),
              maxLines: 3,
              wrapWords: false,
              minFontSize: _minBmiCategorySize,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    ),
  );
}
