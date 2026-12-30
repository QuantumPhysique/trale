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

/// Whether the text is so large that stat cards need more room.
bool hasLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > largeTextScale;

/// Shown for a value there is no data for.
const String noStatValue = '–';

/// Name, unit and value of a stat with a single value.
typedef StatText = ({String name, String unit, String value});

/// Keeps the sign after it in front of its number in languages written from
/// right to left too.
const String leftToRightMark = '\u200E';

/// [number] with a minus sign as wide as its digits, and zero without one.
String withMinusSign(String number) {
  final String digits = number.replaceFirst('-', '');
  return digits == number || double.parse(digits) == 0
      ? digits
      : '$leftToRightMark−$digits';
}

/// [number] as a change, with a sign for both directions.
String withSign(String number) => double.parse(number) > 0
    ? '$leftToRightMark+$number'
    : withMinusSign(number);

/// [weight] in the user's unit, without the unit, as the stat cards show it.
String statWeight(BuildContext context, double? weight) => weight == null
    ? noStatValue
    : withMinusSign(weightToString(context, weight));

/// [change] of the weight in the user's unit, with its sign.
String statChange(BuildContext context, double? change) =>
    change == null ? noStatValue : withSign(weightToString(context, change));

/// [rate] per week in the user's unit, with its sign.
String statRate(BuildContext context, double? rate) => rate == null
    ? noStatValue
    : withSign(
        (rate / Provider.of<TraleNotifier>(context).unit.scaling)
            .toStringAsFixed(weeklyRateDecimals),
      );

/// Trend of [percent] of the body weight, with its sign.
String statPercentChange(double? percent) => percent == null
    ? noStatValue
    : withSign(percent.toStringAsFixed(weeklyRateDecimals));
