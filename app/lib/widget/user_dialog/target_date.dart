part of '../user_dialog.dart';

/// Opens the dialog to set the date of the target weight, or the weekly rate
/// that leads there.
Future<bool> showTargetWeightDateDialog({required BuildContext context}) async {
  final double? target = Provider.of<TraleNotifier>(
    context,
    listen: false,
  ).userTargetWeight;
  if (target == null || MeasurementDatabase().isEmpty) {
    return false;
  }
  return await showDialog<bool>(
        barrierDismissible: false,
        context: context,
        builder: (_) => _TargetDateDialog(target: target),
      ) ??
      false;
}

/// Rate suggested for a new target date, in kg per week.
const double _suggestedRate = 0.5;

/// Longest time to a target date.
const Duration _maxTimeToTarget = Duration(days: 5 * 365);

class _TargetDateDialog extends StatefulWidget {
  const _TargetDateDialog({required this.target});

  /// Target weight [kg].
  final double target;

  @override
  State<_TargetDateDialog> createState() => _TargetDateDialogState();
}

class _TargetDateDialogState extends State<_TargetDateDialog> {
  late final TraleNotifier _notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final MeasurementDatabase _db = MeasurementDatabase();
  final MeasurementInterpolation _ip = MeasurementInterpolation();

  late DateTime? _targetDate;
  late DateTime _startDate;
  late double _startWeight;

  /// Weekly change in the user's unit, without a sign.
  late double _rate;
  late final TextEditingController _rateController;

  bool _isEnabled = true;

  /// Change of [_rate] with one tap.
  double get _step => 1 / _notifier.unit.ticksPerStep;

  @override
  void initState() {
    super.initState();
    _targetDate = _notifier.userTargetWeightDate;
    // A new plan starts now, however long ago the target was set.
    _startDate = _targetDate == null
        ? _db.lastDate
        : _notifier.userTargetWeightSetDate ?? _db.lastDate;
    _startWeight = _ip.measurementForDay(_startDate)!;
    _rate = _targetDate == null
        ? _onGrid(_suggestedRate / _notifier.unit.scaling)
        : _rateUntil(_targetDate!);
    _targetDate ??= _dateAt(_rate);
    _rateController = TextEditingController(
      text: _rate.toStringAsFixed(weeklyRateDecimals),
    );
  }

  @override
  void dispose() {
    _rateController.dispose();
    super.dispose();
  }

  /// [rate] on the grid of [_step], and at least one step.
  double _onGrid(double rate) => max(1, (rate / _step).round()) * _step;

  /// Day on which the target is reached at [rate].
  DateTime? _dateAt(double rate) {
    final double weeks =
        (widget.target - _startWeight).abs() / (rate * _notifier.unit.scaling);
    final int days = (weeks * DateTime.daysPerWeek).round();
    return days == 0 ? null : _startDate.add(Duration(days: days));
  }

  /// Rate that reaches the target on [date].
  double _rateUntil(DateTime date) {
    final int days = date.difference(_startDate).inDays;
    if (days <= 0) {
      return _step;
    }
    final double rate =
        (widget.target - _startWeight).abs() /
        _notifier.unit.scaling /
        (days / DateTime.daysPerWeek);
    return double.parse(rate.toStringAsFixed(weeklyRateDecimals));
  }

  void _setRate(double rate) => setState(() {
    _rate = rate;
    _targetDate = _dateAt(rate);
  });

  void _stepBy(int steps) {
    _setRate(_onGrid(_rate + steps * _step));
    _rateController.text = _rate.toStringAsFixed(weeklyRateDecimals);
  }

  void _followTargetDate() {
    if (_targetDate case final DateTime date) {
      _rate = _rateUntil(date);
      _rateController.text = _rate.toStringAsFixed(weeklyRateDecimals);
    }
  }

  Future<void> _pickTargetDate() async {
    final DateTime now = DateTime.now();
    final DateTime last = now.add(_maxTimeToTarget);
    final DateTime shown = _targetDate ?? now;
    final DateTime? date = await showDatePicker(
      context: context,
      // The date may be overdue, or years away at a slow rate.
      initialDate: shown.isBefore(now)
          ? now
          : shown.isAfter(last)
          ? last
          : shown,
      firstDate: now,
      lastDate: last,
    );
    if (date != null) {
      setState(() {
        _targetDate = date;
        _followTargetDate();
      });
    }
  }

  Future<void> _pickStartDate() async {
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: _db.firstDate,
      lastDate: _db.lastDate,
      selectableDayPredicate: _ip.hasMeasurementOnDay,
    );
    if (date != null) {
      setState(() {
        _startDate = date;
        _startWeight = _ip.measurementForDay(date)!;
        _followTargetDate();
      });
    }
  }

  void _save() {
    _notifier.userTargetWeightDate = _isEnabled ? _targetDate : null;
    if (_isEnabled && _targetDate != null) {
      _notifier.userTargetWeightSetDate = _startDate;
    }
    MeasurementDatabase().fireStream();
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color tileColor = theme.colorScheme.surfaceBright;
    String dateToString(DateTime? date) =>
        date == null ? '–' : _notifier.dateFormat(context).format(date);
    final String unit = '${_notifier.unit.name}${context.l10n.perWeek}';
    final double? trend = MeasurementStats().weeklyTrend;

    return QPDialog(
      title: context.l10n.targetWeightDate,
      contentPadding: weightDialogContentPadding,
      actions: actions(context, _save),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            QPWidgetGroup(
              children: <Widget>[
                QPGroupedSwitchListTile(
                  color: tileColor,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: QPLayout.padding,
                  ),
                  title: Text(
                    context.l10n.targetWeightDateSubtitle,
                    style: theme.textTheme.bodyMedium,
                  ),
                  value: _isEnabled,
                  onChanged: (bool? value) =>
                      setState(() => _isEnabled = value!),
                ),
              ],
            ),
            if (_isEnabled) ...<Widget>[
              QPWidgetGroup(
                children: <Widget>[
                  _RateField(
                    controller: _rateController,
                    unit: unit,
                    onChanged: _setRate,
                    onStep: _stepBy,
                  ),
                  _TargetTile(
                    icon: PhosphorIconsDuotone.calendarCheck,
                    title: context.l10n.targetWeightDate,
                    value: dateToString(_targetDate),
                    onTap: _pickTargetDate,
                  ),
                  _TargetTile(
                    icon: PhosphorIconsDuotone.calendar,
                    title: context.l10n.startDate,
                    value: dateToString(_startDate),
                    onTap: _pickStartDate,
                  ),
                ],
              ),
              if (trend != null)
                QPWidgetGroup(
                  children: <Widget>[
                    QPGroupedListTile(
                      color: tileColor,
                      dense: true,
                      title: Text(
                        context.l10n.currentTrend,
                        style: theme.textTheme.bodyLarge,
                      ),
                      trailing: Text(
                        '${statRate(context, trend)} $unit',
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              // It is about losing fat rather than muscles.
              if (_notifier.weightGoal == WeightGoal.lose)
                Padding(
                  padding: const EdgeInsets.all(QPLayout.smallPadding),
                  child: Text(
                    context.l10n.targetWeightRateAdvice,
                    style: theme.textTheme.bodySmall!.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The weekly rate, to type or to change with the buttons beside it.
class _RateField extends StatelessWidget {
  const _RateField({
    required this.controller,
    required this.unit,
    required this.onChanged,
    required this.onStep,
  });

  /// Holds the shown rate.
  final TextEditingController controller;

  /// Unit of the rate.
  final String unit;

  /// Called with a typed rate.
  final ValueChanged<double> onChanged;

  /// Called with the steps of a tapped button.
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = theme.colorScheme.onSecondary;
    return QPGroupedWidget(
      color: theme.colorScheme.secondary,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: QPLayout.smallPadding),
        child: Row(
          children: <Widget>[
            IconButton(
              onPressed: () => onStep(-1),
              color: color,
              tooltip: context.l10n.decreaseRate,
              icon: const Icon(PhosphorIconsRegular.minus),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}'),
                      ),
                    ],
                    textAlign: TextAlign.center,
                    cursorColor: color,
                    style: theme.textTheme.sporty.displaySmall!.copyWith(
                      color: color,
                    ),
                    decoration: const InputDecoration(
                      filled: false,
                      isCollapsed: true,
                      border: InputBorder.none,
                    ),
                    onChanged: (String value) {
                      final double? rate = double.tryParse(value);
                      if (rate != null && rate > 0) {
                        onChanged(rate);
                      }
                    },
                  ),
                  Text(
                    unit,
                    style: theme.textTheme.bodyMedium!.copyWith(color: color),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => onStep(1),
              color: color,
              tooltip: context.l10n.increaseRate,
              icon: const Icon(PhosphorIconsRegular.plus),
            ),
          ],
        ),
      ),
    );
  }
}
