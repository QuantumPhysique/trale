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
                style: Theme.of(context).textTheme.emphasized.bodyLarge!
                    .onSurface(context)
                    .copyWith(fontWeight: FontWeight.w900),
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
                style: Theme.of(context).textTheme.emphasized.bodyMedium!
                    .onSurface(context)
                    .copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 200,
                      height: 0.7,
                    ),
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

/// Text card: estimated daily calorie deficit.
QPBentoCard calorieDeficitCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) => QPBentoCard.textInline(
  columnSpan: 8,
  rowSpan: 2,
  label: '${context.l10n.calorieDeficit}\n(kcal/day)',
  value: '${stats.dailyDeficit}',
  delayInMilliseconds: delayInMilliseconds,
);

/// Text card: difference from target weight.
QPBentoCard diffFromTargetCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final String unit = Provider.of<TraleNotifier>(
    context,
    listen: false,
  ).unit.name;
  return QPBentoCard.textEmphasized(
    columnSpan: 4,
    rowSpan: 5,
    label: '${context.l10n.diffFromTarget} ($unit)',
    value: weightToString(context, stats.currentDifference),
    textColor: Theme.of(context).colorScheme.onTertiaryContainer,
    backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
    delayInMilliseconds: delayInMilliseconds,
  );
}

/// Full-width card: progress towards the target weight, as a bar between its
/// label and its value.
QPBentoCard targetProgressCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
  Color? textColor,
  Color? backgroundColor,
  VoidCallback? onTap,
}) {
  final double? progress = stats.targetProgress;
  final TextStyle style = Theme.of(context).textTheme.emphasized.bodyLarge!
      .onSurface(context)
      .copyWith(fontWeight: FontWeight.w900, color: textColor);
  return QPBentoCard(
    columnSpan: 12,
    rowSpan: 2,
    delayInMilliseconds: delayInMilliseconds,
    backgroundColor: backgroundColor,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: QPLayout.padding),
      child: Row(
        children: <Widget>[
          Text(context.l10n.targetProgress, style: style),
          const SizedBox(width: QPLayout.padding),
          Expanded(
            child: FractionallySizedBox(
              heightFactor: 0.5,
              child: LinearProgressIndicator(
                value: progress ?? 0,
                borderRadius: BorderRadius.circular(QPLayout.borderRadius),
              ),
            ),
          ),
          const SizedBox(width: QPLayout.padding),
          Text(
            progress == null ? '--' : '${(100 * progress).round()} %',
            style: style,
          ),
        ],
      ),
    ),
  );
}
