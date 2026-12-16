part of '../stats_widgets.dart';

/// Full-width change-rates card (week / month / year columns).
QPBentoCard changeRatesCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
  Color? textColor,
  Color? backgroundColor,
  VoidCallback? onTap,
}) {
  final String unit = Provider.of<TraleNotifier>(
    context,
    listen: false,
  ).unit.name;
  final AppLocalizations l10n = context.l10n;
  return QPBentoCard(
    columnSpan: 12,
    rowSpan: 2,
    delayInMilliseconds: delayInMilliseconds,
    backgroundColor: backgroundColor,
    onTap: onTap,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Expanded(
          flex: 2,
          child: Align(
            alignment: Alignment.center,
            child: AutoSizeText(
              '${l10n.change} ($unit)',
              style: Theme.of(context).textTheme.emphasized.bodyLarge!
                  .onSurface(context)
                  .copyWith(fontWeight: FontWeight.w900, color: textColor),
              maxLines: 2,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: AutoSizeText(
              '7 ${l10n.days}\n'
              '${weightToString(context, stats.deltaWeightLastWeek)}',
              style: Theme.of(context).textTheme.bodyMedium!
                  .onSurface(context)
                  .copyWith(height: 1.0, color: textColor),
              maxLines: 2,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: AutoSizeText(
              '30 ${l10n.days}\n'
              '${weightToString(context, stats.deltaWeightLastMonth)}',
              style: Theme.of(context).textTheme.bodyMedium!
                  .onSurface(context)
                  .copyWith(height: 1.0, color: textColor),
              maxLines: 2,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: AutoSizeText(
              '365 ${l10n.days}\n'
              '${weightToString(context, stats.deltaWeightLastYear)}',
              style: Theme.of(context).textTheme.bodyMedium!
                  .onSurface(context)
                  .copyWith(height: 1.0, color: textColor),
              maxLines: 2,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    ),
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
  final String unit = Provider.of<TraleNotifier>(
    context,
    listen: false,
  ).unit.name;
  final AppLocalizations l10n = context.l10n;
  return QPBentoCard(
    columnSpan: 12,
    rowSpan: 2,
    delayInMilliseconds: delayInMilliseconds,
    backgroundColor: backgroundColor,
    onTap: onTap,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Expanded(
          flex: 2,
          child: Align(
            alignment: Alignment.center,
            child: AutoSizeText(
              '${l10n.weightForecast} ($unit)',
              style: Theme.of(context).textTheme.emphasized.bodyLarge!
                  .onSurface(context)
                  .copyWith(fontWeight: FontWeight.w900, color: textColor),
              maxLines: 2,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: AutoSizeText(
              '/ ${l10n.today}\n${weightToString(context, stats.weightToday)}',
              style: Theme.of(context).textTheme.bodyMedium!
                  .onSurface(context)
                  .copyWith(height: 1.0, color: textColor),
              maxLines: 2,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: AutoSizeText(
              '/ ${l10n.week}\n${weightToString(context, stats.weightInOneWeek)}',
              style: Theme.of(context).textTheme.bodyMedium!
                  .onSurface(context)
                  .copyWith(height: 1.0, color: textColor),
              maxLines: 2,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: AutoSizeText(
              '/ ${l10n.month}\n${weightToString(context, stats.weightInOneMonth)}',
              style: Theme.of(context).textTheme.bodyMedium!
                  .onSurface(context)
                  .copyWith(height: 1.0, color: textColor),
              maxLines: 2,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    ),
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
