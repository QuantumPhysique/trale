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
  final MaterialLocalizations material = MaterialLocalizations.of(context);
  final String unit = Provider.of<TraleNotifier>(
    context,
    listen: false,
  ).unit.name;
  final List<double?> deviation = stats.weekdayDeviation;
  // Material counts the weekdays from Sunday, the stats from Monday.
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
    rowSpan: 6,
    delayInMilliseconds: delayInMilliseconds,
    child: Padding(
      padding: const EdgeInsets.all(QPLayout.padding),
      child: Column(
        children: <Widget>[
          AutoSizeText(
            '${context.l10n.weekdayPattern} ($unit)',
            style: Theme.of(context).textTheme.emphasized.bodyLarge!
                .onSurface(context)
                .copyWith(fontWeight: FontWeight.w900),
            maxLines: 1,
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
                      value:
                          deviation[(day + DateTime.daysPerWeek - 1) %
                              DateTime.daysPerWeek],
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
          child: Text(
            '${above ? '+' : ''}'
            '${(value / unit.scaling).toStringAsFixed(_weekdayValueDecimals)}',
            style: Theme.of(context).textTheme.labelSmall!.copyWith(
              color: colorScheme.onSurfaceVariant,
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
