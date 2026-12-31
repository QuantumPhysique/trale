part of '../stats_widgets.dart';

/// [time] in days, with the unit.
String _inDays(BuildContext context, Duration time) =>
    '${time.inDays} ${context.l10n.dayUnit(count: time.inDays)}';

/// Text card: all-time max streak.
QPBentoCard maxStreakCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) => QPBentoCard.text(
  columnSpan: 6,
  label: context.l10n.maxStreak.inCaps,
  value: _inDays(context, stats.globalMaxStreak),
  delayInMilliseconds: delayInMilliseconds,
);

/// Text card: all-time longest gap without a measurement.
QPBentoCard longestGapCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) => QPBentoCard.text(
  columnSpan: 6,
  label: context.l10n.longestGap.inCaps,
  value: _inDays(context, stats.globalLongestGap),
  delayInMilliseconds: delayInMilliseconds,
);

/// Hero card: current streak (with rotating M3E shape).
QPBentoCard currentStreakCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final AppLocalizations l10n = context.l10n;
  return QPBentoCard.hero(
    span: 6,
    label: '${l10n.currentStreak.inCaps}\n(/ ${l10n.days})',
    value: '${stats.globalCurrentStreak.inDays}',
    textColor: Theme.of(context).colorScheme.onPrimaryContainer,
    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
    delayInMilliseconds: delayInMilliseconds,
    m3eShape: MaterialShapes.cookie12Sided,
    rotateDuration: const Duration(seconds: 60),
  );
}

/// Text card: measurement frequency per week.
QPBentoCard measurementFrequencyCard({
  required BuildContext context,
  required MeasurementStats stats,
  int delayInMilliseconds = 0,
}) {
  final AppLocalizations l10n = context.l10n;
  return QPBentoCard.textInline(
    reversed: true,
    columnSpan: 12,
    label: '${l10n.measurementFrequency.inCaps}\n(/ ${l10n.week})',
    value: stats.globalFrequency!.toStringAsFixed(measurementFrequencyDecimals),
    delayInMilliseconds: delayInMilliseconds,
  );
}
