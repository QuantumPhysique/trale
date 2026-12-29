part of '../stats_widgets.dart';

/// Converts a weight value to a display string.
String weightToString(BuildContext context, double? d) {
  return d == null
      ? '--'
      : Provider.of<TraleNotifier>(context).unit.weightToString(
          d,
          Provider.of<TraleNotifier>(context).unitPrecision,
          showUnit: false,
        );
}

/// Converts a double value to a display string.
String doubleToString(double? d) {
  return d == null ? '--' : d.toStringAsFixed(1);
}

/// Shown for a value there is no data for.
const String noStatValue = '–';

/// Name, unit and value of a stat with a single value.
typedef StatText = ({String name, String unit, String value});

/// [number] with a minus sign as wide as its digits.
String withMinusSign(String number) => number.replaceFirst('-', '−');

/// [weight] in the user's unit, without the unit, as the stat cards show it.
String statWeight(BuildContext context, double? weight) => weight == null
    ? noStatValue
    : withMinusSign(weightToString(context, weight));

/// Target weight [target] with its unit, kept on one line.
String targetToString(TraleNotifier notifier, double target) => notifier.unit
    .weightToString(target, notifier.unitPrecision, trailingZeros: false)
    .replaceAll(' ', '\u00A0');
