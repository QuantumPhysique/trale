part of '../stats_widgets.dart';

/// Decimals of the weekday values: they are a few tenths, finer than weights.
const int _weekdayValueDecimals = 2;

/// Card: mean difference of the measurements from the trend on each weekday,
/// as bars above and below a zero line.
QPBentoCard weekdayPatternCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final TextTheme textTheme = Theme.of(context).textTheme;
  final ColorScheme colorScheme = Theme.of(context).colorScheme;
  final MaterialLocalizations material = MaterialLocalizations.of(context);
  final String unit = Provider.of<TraleNotifier>(
    context,
    listen: false,
  ).unit.name;
  final List<double?> deviation = stats.weekdayDeviation;
  // Material counts the weekdays from Sunday, the stats from Monday.
  double? deviationOf(int day) =>
      deviation[(day + DateTime.daysPerWeek - 1) % DateTime.daysPerWeek];
  final List<int> days = <int>[
    for (int column = 0; column < DateTime.daysPerWeek; column++)
      (material.firstDayOfWeekIndex + column) % DateTime.daysPerWeek,
  ];
  final double largest = deviation.whereType<double>().fold(
    0,
    (double largest, double d) => max(largest, d.abs()),
  );
  return QPBentoCard(
    columnSpan: 12,
    rowSpan: hasLargeText(context) ? 8 : 6,
    delayInMilliseconds: delayInMilliseconds,
    child: Padding(
      padding: const EdgeInsets.all(QPLayout.padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text.rich(
            TextSpan(
              children: <InlineSpan>[
                TextSpan(
                  text: context.l10n.weekdayPattern.inCaps,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(
                  text: ' $unit',
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
            style: textTheme.bodyMedium,
            maxLines: 1,
          ),
          if (_weekdayExtremes(context, deviation) case final String extremes)
            Text(
              extremes,
              style: textTheme.bodySmall!.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: QPLayout.smallPadding),
          Expanded(
            child: Row(
              children: <Widget>[
                for (final int day in days)
                  Expanded(
                    child: _weekdayBar(
                      context,
                      label: material.narrowWeekdays[day],
                      value: deviationOf(day),
                      largest: largest,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// The weekdays with the highest and the lowest measurements, from their
/// [deviation] from the trend since Monday; null with too few measurements.
String? _weekdayExtremes(BuildContext context, List<double?> deviation) {
  final List<double> values = deviation.whereType<double>().toList();
  if (values.isEmpty) {
    return null;
  }
  final AppLocalizations l10n = context.l10n;
  final double highest = values.reduce(max);
  final double lowest = values.reduce(min);
  if (highest - lowest < minWeekdayDifference) {
    return l10n.weekdaysAlike;
  }
  final List<String> names = DateFormat(
    null,
    l10n.localeName,
  ).dateSymbols.STANDALONEWEEKDAYS;
  // The names start on Sunday.
  String nameOf(double value) =>
      names[(deviation.indexOf(value) + 1) % DateTime.daysPerWeek];
  return l10n.weekdayExtremes(
    heaviest: nameOf(highest),
    lightest: nameOf(lowest),
  );
}

/// Bar of one weekday: up for a [value] above the trend, down below it, with
/// the value on the other side of the axis.
Widget _weekdayBar(
  BuildContext context, {
  required String label,
  required double? value,
  required double largest,
}) {
  final ColorScheme colorScheme = Theme.of(context).colorScheme;
  final TraleUnit unit = Provider.of<TraleNotifier>(
    context,
    listen: false,
  ).unit;
  final bool above = value != null && value > 0;
  final bool below = value != null && value < 0;
  const Radius end = Radius.circular(QPLayout.borderRadius);
  final Widget? bar = !above && !below
      ? null
      : FractionallySizedBox(
          heightFactor: value.abs() / largest,
          widthFactor: 0.3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: above ? colorScheme.primary : colorScheme.tertiary,
              borderRadius: above
                  ? const BorderRadius.vertical(top: end)
                  : const BorderRadius.vertical(bottom: end),
            ),
          ),
        );
  final Widget? valueLabel = value == null
      ? null
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: QPLayout.space),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              withSign(
                (value / unit.scaling).toStringAsFixed(_weekdayValueDecimals),
              ),
              style: Theme.of(context).textTheme.labelSmall!.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        );
  return Column(
    children: <Widget>[
      Expanded(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: above ? bar : valueLabel,
        ),
      ),
      Divider(height: QPLayout.space, color: colorScheme.outlineVariant),
      Expanded(
        child: Align(
          alignment: Alignment.topCenter,
          child: below ? bar : (above ? valueLabel : null),
        ),
      ),
      const SizedBox(height: QPLayout.smallPadding),
      Text(
        label,
        style: Theme.of(context).textTheme.labelMedium!.copyWith(
          color: value == null
              ? colorScheme.onSurfaceVariant
              : colorScheme.onSurface,
        ),
      ),
    ],
  );
}
