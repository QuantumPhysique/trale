part of '../user_dialog.dart';

/// Target weight settings group with enable/disable toggle.
///
/// When disabled, only the toggle is shown. When enabled, the group expands
/// to show the target weight, or the target range of the maintain goal, and
/// for the other goals the target date.
class TargetWeightGroup extends StatelessWidget {
  /// Creates a [TargetWeightGroup].
  const TargetWeightGroup({
    super.key,
    required this.notifier,
    required this.onRefresh,
    this.title,
  });

  /// The notifier providing user settings.
  final TraleNotifier notifier;

  /// Callback invoked when a field changes.
  final VoidCallback onRefresh;

  /// Optional title displayed above the group.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final Color tileColor = Theme.of(context).colorScheme.surfaceBright;
    final bool enabled = notifier.targetWeightEnabled;
    final bool maintaining = notifier.weightGoal == WeightGoal.maintain;
    final MeasurementDatabase db = MeasurementDatabase();

    final bool canEnable = !db.isEmpty;

    return QPWidgetGroup(
      title: title,
      children: <Widget>[
        // ── Enable / disable toggle ─────────────────────────────────
        QPGroupedListTile(
          color: tileColor,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: QPLayout.padding,
          ),
          leading: PPIcon(PhosphorIconsDuotone.target, context),
          title: Text(
            context.l10n.targetWeightEnabled,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          subtitle: Text(
            context.l10n.targetWeightEnabledSubtitle,
            style: Theme.of(context).textTheme.labelSmall,
          ),
          enabled: canEnable,
          trailing: Switch(
            value: enabled,
            onChanged: canEnable
                ? (bool value) {
                    notifier.targetWeightEnabled = value;
                    MeasurementDatabase().fireStream();
                    onRefresh();
                  }
                : null,
          ),
        ),

        // ── Expanded target weight settings (only when enabled) ─────
        if (enabled) ...<Widget>[
          // Target weight value
          _GroupedFormFieldTile(
            color: tileColor,
            icon: PhosphorIconsDuotone.scales,
            fieldKey: ValueKey<String>(
              '${notifier.userTargetWeight} ${notifier.weightGoal.name}',
            ),
            readOnly: true,
            initialValue: notifier.userTargetWeight == null
                ? context.l10n.addTargetWeight
                : maintaining
                ? notifier.unit.maintainTargetToString(
                    notifier.userTargetWeight!,
                    notifier.unitPrecision,
                  )
                : notifier.unit.weightToString(
                    notifier.userTargetWeight!,
                    notifier.unitPrecision,
                  ),
            labelText: maintaining
                ? context.l10n.targetRange
                : context.l10n.targetWeight,
            onTap: () async {
              await showTargetWeightDialog(
                context: context,
                // A new target starts at the trend the goals are judged by,
                // so that a maintain goal starts inside its range.
                weight:
                    notifier.userTargetWeight ??
                    (db.isEmpty
                        ? Preferences().defaultUserWeight
                        : MeasurementInterpolation().interpolationForDay(
                            db.lastDate,
                          )!),
              );
              notifier.notify;
              onRefresh();
            },
          ),
          // Target date
          if (notifier.userTargetWeight != null && !maintaining)
            _GroupedFormFieldTile(
              color: tileColor,
              icon: PhosphorIconsDuotone.calendarCheck,
              fieldKey: ValueKey<DateTime?>(notifier.userTargetWeightDate),
              readOnly: true,
              initialValue: notifier.userTargetWeightDate != null
                  ? notifier
                        .dateFormat(context)
                        .format(notifier.userTargetWeightDate!)
                  : context.l10n.addTargetWeightDate,
              labelText: context.l10n.targetWeightDate,
              onTap: () async {
                await showTargetWeightDateDialog(context: context);
                notifier.notify;
                onRefresh();
              },
            ),
        ],
      ],
    );
  }
}

/// Shows a dialog to set the target date via synced rate, target date,
/// and start date fields.
///
/// The rate is controlled with -/+ icon buttons and an editable text field.
/// Changing any of the three fields recalculates the others.
Future<bool> showTargetWeightDateDialog({required BuildContext context}) async {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final MeasurementDatabase db = MeasurementDatabase();
  final double? targetWeight = notifier.userTargetWeight;
  if (targetWeight == null || db.isEmpty) {
    return false;
  }

  final double unitScaling = notifier.unit.scaling;
  // 0.1 for kg/lb, 0.05 for st
  final double step = 1.0 / notifier.unit.ticksPerStep;
  const int decimals = 2;

  // ── Initialise from notifier or latest measurement ──────────────
  final MeasurementInterpolation ip = MeasurementInterpolation();
  final Measurement latestMeasurement = db.latestMeasurement;
  DateTime? targetDate = notifier.userTargetWeightDate;
  // A new plan starts now, however long ago the target was set.
  DateTime initDate = targetDate == null
      ? latestMeasurement.date
      : notifier.userTargetWeightSetDate ?? latestMeasurement.date;
  double initWeight =
      ip.measurementForDay(initDate) ?? latestMeasurement.weight;

  // ── Helpers ─────────────────────────────────────────────────────
  double snapToStep(double v) {
    double snapped = (v / step).round() * step;
    if (snapped < step) {
      snapped = step;
    }
    return snapped;
  }

  DateTime? calcTargetDate(double absRateDisplay) {
    final double absRateKg = absRateDisplay * unitScaling;
    if (absRateKg < 0.01) {
      return null;
    }
    final double weightDiff = (targetWeight - initWeight).abs();
    final double weeks = weightDiff / absRateKg;
    final int days = (weeks * 7).round();
    if (days <= 0) {
      return null;
    }
    return initDate.add(Duration(days: days));
  }

  double calcRateFromDates(DateTime target) {
    final int totalDays = target.difference(initDate).inDays;
    if (totalDays <= 0) {
      return step;
    }
    final double totalWeeks = totalDays / 7.0;
    final double raw =
        (targetWeight - initWeight).abs() / totalWeeks / unitScaling;
    // Round to 2 decimal places instead of snapping to step grid.
    return double.parse(raw.toStringAsFixed(decimals));
  }

  // ── Initial rate (positive, in display units) ───────────────────
  double rateDisplayAbs;
  if (targetDate != null) {
    rateDisplayAbs = calcRateFromDates(targetDate);
  } else {
    rateDisplayAbs = snapToStep(0.5 / unitScaling);
  }
  targetDate ??= calcTargetDate(rateDisplayAbs);

  bool targetDateEnabled = true;

  final TextEditingController rateController = TextEditingController(
    text: rateDisplayAbs.toStringAsFixed(decimals),
  );

  // ── Build dialog content ────────────────────────────────────────
  final Widget content = StatefulBuilder(
    builder: (BuildContext context, StateSetter setState) {
      final Color tileColor = Theme.of(context).colorScheme.surfaceBright;

      final String targetDateStr = targetDate != null
          ? notifier.dateFormat(context).format(targetDate!)
          : '--';
      final String initDateStr = notifier.dateFormat(context).format(initDate);

      void syncFromRate() {
        targetDate = calcTargetDate(rateDisplayAbs);
      }

      void syncFromTargetDate() {
        if (targetDate != null) {
          rateDisplayAbs = calcRateFromDates(targetDate!);
          rateController.text = rateDisplayAbs.toStringAsFixed(decimals);
        }
      }

      void syncFromInitDate() {
        if (targetDate != null) {
          rateDisplayAbs = calcRateFromDates(targetDate!);
          rateController.text = rateDisplayAbs.toStringAsFixed(decimals);
        }
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // ── Advice text ─────────────────────────────────────────
          QPWidgetGroup(
            children: <Widget>[
              QPGroupedWidget(
                color: tileColor,
                child: Padding(
                  padding: const EdgeInsets.all(QPLayout.padding),
                  child: Text(
                    context.l10n.targetWeightRateAdvice,
                    style: Theme.of(context).textTheme.bodyMedium!.apply(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.justify,
                  ),
                ),
              ),
              QPGroupedListTile(
                color: tileColor,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: QPLayout.padding,
                ),
                leading: PPIcon(PhosphorIconsDuotone.calendarCheck, context),
                title: Text(
                  context.l10n.targetWeightDate,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                subtitle: Text(
                  context.l10n.targetWeightDateSubtitle,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                trailing: Switch(
                  value: targetDateEnabled,
                  onChanged: (bool value) {
                    setState(() {
                      targetDateEnabled = value;
                    });
                  },
                ),
              ),
            ],
          ),
          if (targetDateEnabled) ...<Widget>[
            const SizedBox(height: QPLayout.padding),
            QPWidgetGroup(
              children: <Widget>[
                QPGroupedWidget(
                  color: Theme.of(context).colorScheme.secondary,
                  child: Container(
                    alignment: Alignment.bottomCenter,
                    padding: const EdgeInsets.only(
                      top: (QPLayout.padding + QPLayout.smallPadding) / 2,
                      bottom: QPLayout.smallPadding,
                    ),
                    child: Text(
                      '${context.l10n.targetWeightRate} '
                      '(${notifier.unit.name}'
                      '${context.l10n.perWeek})',
                      style: Theme.of(context).textTheme.sporty.headlineSmall
                          ?.apply(
                            color: Theme.of(context).colorScheme.onSecondary,
                          ),
                    ),
                  ),
                ),
                QPGroupedWidget(
                  color: tileColor,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: QPLayout.padding,
                      horizontal: QPLayout.padding,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: QPLayout.padding,
                      children: <Widget>[
                        IconButton.filledTonal(
                          onPressed: () {
                            setState(() {
                              rateDisplayAbs = snapToStep(
                                ((rateDisplayAbs / step).floor() - 1) * step,
                              );
                              rateController.text = rateDisplayAbs
                                  .toStringAsFixed(decimals);
                              syncFromRate();
                            });
                          },
                          icon: PPIcon(PhosphorIconsBold.minus, context),
                        ),
                        IntrinsicWidth(
                          child: TextField(
                            controller: rateController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d{0,2}'),
                              ),
                            ],
                            textAlign: TextAlign.center,
                            style: Theme.of(
                              context,
                            ).textTheme.monospace.titleLarge,
                            decoration: const InputDecoration(
                              // filled: true,
                              // fillColor: Theme.of(
                              //   context,
                              // ).colorScheme.secondaryContainer,
                              // border: OutlineInputBorder(
                              //   borderRadius: BorderRadius.circular(
                              //     QPTheme.of(context)!.borderRadius,
                              //   ),
                              //   borderSide: BorderSide.none,
                              // ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: QPLayout.smallPadding,
                                vertical: QPLayout.smallPadding,
                              ),
                            ),
                            onChanged: (String value) {
                              final double? parsed = double.tryParse(value);
                              if (parsed != null && parsed > 0) {
                                setState(() {
                                  rateDisplayAbs = parsed;
                                  syncFromRate();
                                });
                              }
                            },
                          ),
                        ),
                        IconButton.filledTonal(
                          onPressed: () {
                            setState(() {
                              rateDisplayAbs = snapToStep(
                                ((rateDisplayAbs / step).ceil() + 1) * step,
                              );
                              rateController.text = rateDisplayAbs
                                  .toStringAsFixed(decimals);
                              syncFromRate();
                            });
                          },
                          icon: PPIcon(PhosphorIconsBold.plus, context),
                        ),
                      ],
                    ),
                  ),
                ),
                QPGroupedListTile(
                  color: tileColor,
                  leading: PPIcon(PhosphorIconsDuotone.calendarCheck, context),
                  title: Text(context.l10n.targetWeightDate),
                  trailing: Text(
                    targetDateStr,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  onTap: () async {
                    final DateTime now = DateTime.now();
                    final DateTime last = now.add(
                      const Duration(days: 365 * 5),
                    );
                    final DateTime date =
                        targetDate ?? now.add(const Duration(days: 90));
                    final DateTime? selected = await showDatePicker(
                      context: context,
                      // The date may be overdue, or years away at a slow rate.
                      initialDate: date.isBefore(now)
                          ? now
                          : date.isAfter(last)
                          ? last
                          : date,
                      firstDate: now,
                      lastDate: last,
                    );
                    if (selected != null) {
                      setState(() {
                        targetDate = selected;
                        syncFromTargetDate();
                      });
                    }
                  },
                ),
                QPGroupedListTile(
                  color: tileColor,
                  leading: PPIcon(PhosphorIconsDuotone.calendar, context),
                  title: Text(context.l10n.startDate),
                  trailing: Text(
                    initDateStr,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  onTap: () async {
                    final DateTime? selected = await showDatePicker(
                      context: context,
                      initialDate: initDate,
                      firstDate: db.firstDate,
                      lastDate: db.lastDate,
                      selectableDayPredicate: ip.hasMeasurementOnDay,
                    );
                    if (selected != null) {
                      final double? w = ip.measurementForDay(selected);
                      if (w != null) {
                        setState(() {
                          initDate = selected;
                          initWeight = w;
                          syncFromInitDate();
                        });
                      }
                    }
                  },
                ),
              ],
            ),
          ],
        ],
      );
    },
  );

  final bool accepted =
      await showDialog<bool>(
        barrierDismissible: false,
        context: context,
        builder: (BuildContext context) {
          return QPDialog(
            title: context.l10n.targetWeightDate,
            content: SingleChildScrollView(child: content),
            actions: <Widget>[
              QPDialogAction(
                onPressed: () => Navigator.pop(context, false),
                icon: PhosphorIconsRegular.x,
                label: context.l10n.abort,
              ),
              QPDialogAction(
                onPressed: () {
                  if (targetDateEnabled && targetDate != null) {
                    notifier.userTargetWeightDate = targetDate;
                    notifier.userTargetWeightSetDate = initDate;
                  } else {
                    notifier.userTargetWeightDate = null;
                    notifier.userTargetWeightSetDate = null;
                  }
                  MeasurementDatabase().fireStream();
                  Navigator.pop(context, true);
                },
                icon: PhosphorIconsFill.floppyDiskBack,
                label: context.l10n.save,
                isPrimary: true,
              ),
            ],
          );
        },
      ) ??
      false;
  rateController.dispose();
  return accepted;
}
