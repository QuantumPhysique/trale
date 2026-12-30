import 'dart:async';
import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/unit_precision.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/widget/weight_picker.dart';

/// Content padding of the dialogs around a weight: the groups and the ruler
/// bring their own gaps above and below.
const EdgeInsets weightDialogContentPadding = EdgeInsets.symmetric(
  horizontal: QPLayout.padding,
);

/// Opens the dialog to add a measurement, or to change [edited].
Future<bool> showAddWeightDialog({
  required BuildContext context,
  required double weight,
  required DateTime date,
  SortedMeasurement? edited,
}) async =>
    await showDialog<bool>(
      barrierDismissible: false,
      context: context,
      builder: (_) =>
          _AddWeightDialog(weight: weight, date: date, edited: edited),
    ) ??
    false;

class _AddWeightDialog extends StatefulWidget {
  const _AddWeightDialog({
    required this.weight,
    required this.date,
    required this.edited,
  });

  /// Weight shown first, in kg.
  final double weight;

  /// Date and time shown first.
  final DateTime date;

  /// Measurement to replace, null to add one.
  final SortedMeasurement? edited;

  @override
  State<_AddWeightDialog> createState() => _AddWeightDialogState();
}

class _AddWeightDialogState extends State<_AddWeightDialog> {
  late final TraleNotifier _notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  late double _weight = widget.weight / _notifier.unit.scaling;
  late DateTime _date = widget.date;
  late String _note = widget.edited?.measurement.note ?? '';
  bool _noteFocused = false;

  Future<void> _pickDate() async {
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.fromMillisecondsSinceEpoch(0),
      lastDate: DateTime.now(),
    );
    if (date != null) {
      setState(() => _date = _at(date, TimeOfDay.fromDateTime(_date)));
    }
  }

  Future<void> _pickTime() async {
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    if (time != null) {
      setState(() => _date = _at(_date, time));
    }
  }

  static DateTime _at(DateTime day, TimeOfDay time) =>
      DateTime(day.year, day.month, day.day, time.hour, time.minute);

  Future<void> _save() async {
    final MeasurementDatabase database = MeasurementDatabase();
    final Measurement measurement = Measurement(
      weight: _weight * _notifier.unit.scaling,
      date: _date,
      note: _note,
    );
    final bool wasSaved = switch (widget.edited) {
      final SortedMeasurement edited => await database.replaceMeasurement(
        edited,
        measurement,
      ),
      null => await database.insertMeasurement(measurement),
    };
    if (!mounted) {
      return;
    }
    if (!wasSaved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.measurementExists),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    Navigator.pop(context, wasSaved);
  }

  @override
  Widget build(BuildContext context) {
    final Color tileColor = Theme.of(context).colorScheme.surfaceBright;
    final String locale = Localizations.localeOf(context).toString();
    final String date =
        '${DateFormat.E(locale).format(_date)} '
        '${_notifier.dateFormat(context).format(_date)}';
    final String time = TimeOfDay.fromDateTime(_date).format(context);
    return QPDialog(
      title: context.l10n.addWeight,
      contentPadding: weightDialogContentPadding,
      actions: actions(context, _save),
      content: SingleChildScrollView(
        // Starts at the weight where the dialog is too high for the screen.
        reverse: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            QPWidgetGroup(
              children: <Widget>[
                QPGroupedListTile(
                  color: tileColor,
                  leading: PPIcon(PhosphorIconsDuotone.notePencil, context),
                  title: Focus(
                    skipTraversal: true,
                    onFocusChange: (bool focused) =>
                        setState(() => _noteFocused = focused),
                    child: TextFormField(
                      initialValue: _note,
                      maxLength: maxNoteLength,
                      maxLines: 1,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: context.l10n.note,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        // The count is a suffix, as a counter below the text
                        // would grow the row and shift the text while typing.
                        counterText: '',
                        suffixText: _noteFocused
                            ? '${_note.characters.length}/$maxNoteLength'
                            : null,
                      ),
                      onChanged: (String value) =>
                          setState(() => _note = value),
                    ),
                  ),
                ),
                QPGroupedListTile(
                  color: tileColor,
                  leading: PPIcon(PhosphorIconsDuotone.calendar, context),
                  title: Text(
                    date,
                    semanticsLabel: '${context.l10n.date}: $date',
                  ),
                  onTap: _pickDate,
                ),
                QPGroupedListTile(
                  color: tileColor,
                  leading: PPIcon(PhosphorIconsDuotone.clock, context),
                  title: Text(
                    time,
                    semanticsLabel: '${context.l10n.time}: $time',
                  ),
                  onTap: _pickTime,
                ),
              ],
            ),
            _ruler(
              context,
              notifier: _notifier,
              weight: _weight,
              onChanged: (double weight) => setState(() => _weight = weight),
            ),
          ],
        ),
      ),
    );
  }
}

/// Height of the rulers, relative to the screen.
const double _rulerHeight = 0.15;

/// Smallest height of the rulers, which grows with the font size.
const double _minRulerHeight = 104;

/// The ruler of both dialogs at [weight], in the user's unit, on the grid of
/// the precision setting.
Widget _ruler(
  BuildContext context, {
  required TraleNotifier notifier,
  required double weight,
  required ValueChanged<double> onChanged,
}) => RulerPicker(
  onValueChange: (num value) => onChanged(value.toDouble()),
  height: max(
    _rulerHeight * MediaQuery.sizeOf(context).height,
    MediaQuery.textScalerOf(context).scale(_minRulerHeight),
  ),
  value: weight,
  ticksPerStep:
      notifier.unitPrecision.ticksPerStep ?? notifier.unit.ticksPerStep,
);

/// Opens the add-weight dialog for today, prefilled with the latest weight.
Future<bool> showTodaysAddWeightDialog(BuildContext context) {
  final List<SortedMeasurement> measurements =
      MeasurementDatabase().sortedMeasurements;
  return showAddWeightDialog(
    context: context,
    weight: measurements.isNotEmpty
        ? measurements.first.measurement.weight.toDouble()
        : Preferences().defaultUserWeight,
    date: DateTime.now(),
  );
}

/// Route content that opens the add-weight dialog and pops once it closes.
///
/// Pushed by a tapped weight reminder. It draws nothing itself so the screen
/// the user was last on stays visible behind the dialog.
class AddWeightOverlay extends StatefulWidget {
  /// Constructor.
  const AddWeightOverlay({super.key});

  @override
  State<AddWeightOverlay> createState() => _AddWeightOverlayState();
}

class _AddWeightOverlayState extends State<AddWeightOverlay> {
  @override
  void initState() {
    super.initState();
    // The route's own overlay entry is not mounted before the first frame,
    // so the dialog would have nothing to push itself onto.
    WidgetsBinding.instance.addPostFrameCallback((_) => _openDialog());
  }

  Future<void> _openDialog() async {
    await showTodaysAddWeightDialog(context);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Opens the dialog to set the goal and the target weight, at [weight].
Future<bool> showTargetWeightDialog({
  required BuildContext context,
  required double weight,
}) async =>
    await showDialog<bool>(
      barrierDismissible: false,
      context: context,
      builder: (_) => _TargetWeightDialog(weight: weight),
    ) ??
    false;

class _TargetWeightDialog extends StatefulWidget {
  const _TargetWeightDialog({required this.weight});

  /// Weight shown first, in kg.
  final double weight;

  @override
  State<_TargetWeightDialog> createState() => _TargetWeightDialogState();
}

class _TargetWeightDialogState extends State<_TargetWeightDialog> {
  late final TraleNotifier _notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );

  // On the ruler's grid, so that saving without scrolling stores what it shows.
  late final double _initialWeight = _notifier.unit.doubleToPrecision(
    widget.weight / _notifier.unit.scaling,
    _notifier.unitPrecision,
  );
  late double _weight = _initialWeight;
  late WeightGoal _goal = _notifier.weightGoal;

  // Whether saving was refused, as the target is too low.
  bool _isRefused = false;

  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  double get _target => _weight * _notifier.unit.scaling;

  /// Lowest target weight [kg], as a contribution to prevention: a BMI of 18.5,
  /// or 50 kg without a height.
  double get _minTarget => switch (_notifier.userHeight) {
    final double height => 18.5 * (height / 100) * (height / 100),
    null => 50,
  };

  /// Whether [target] [kg] is not too low; for the maintain goal the lower end
  /// of its range counts.
  bool _isAllowed(double target) =>
      (_goal == WeightGoal.maintain ? _goal.range(target).lower : target) >=
      _minTarget;

  /// Lowest target weight [kg] on the ruler that can be saved.
  double get _lowestTarget {
    final double step = _notifier.unit.stepInKg(_notifier.unitPrecision);
    int steps = (_minTarget / step).floor();
    while (!_isAllowed(steps * step)) {
      steps++;
    }
    return steps * step;
  }

  void _save() {
    if (!_isAllowed(_target)) {
      setState(() => _isRefused = true);
      // The reason may be below the edge of a short screen.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: QPLayout.transitionNormal,
          curve: Curves.easeOutCubic,
        ),
      );
      return;
    }
    if (_notifier.userTargetWeight == null ||
        _weight != _initialWeight ||
        _goal != _notifier.weightGoal) {
      // Only a changed goal restarts it, and with it "since goal".
      _notifier.userTargetWeight = _target;
      _notifier.weightGoal = _goal;
      _notifier.userTargetWeightSetDate = DateTime.now();
    }
    // force rebuilding linechart and widgets
    MeasurementDatabase().fireStream();
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final Color tileColor = colorScheme.surfaceBright;
    return QPDialog(
      title: context.l10n.targetWeight,
      contentPadding: weightDialogContentPadding,
      actions: actions(context, _save),
      content: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            QPWidgetGroup(
              children: <Widget>[
                QPGroupedListTile(
                  color: tileColor,
                  dense: true,
                  leading: PPIcon(_goal.icon, context),
                  title: Text(
                    _goal.nameLong(context),
                    style: theme.textTheme.bodyLarge,
                  ),
                  subtitle: Text(
                    context.l10n.weightGoalSubtitle,
                    style: theme.textTheme.labelSmall,
                  ),
                ),
                QPGroupedWidget(
                  color: tileColor,
                  child: Padding(
                    padding: const EdgeInsets.all(QPLayout.smallPadding),
                    child: QPButtonGroup<WeightGoal>(
                      expanded: true,
                      items: WeightGoal.values,
                      selected: _goal,
                      color: colorScheme.surfaceContainer,
                      tooltipBuilder: (WeightGoal value) =>
                          value.nameLong(context),
                      labelBuilder: (_, WeightGoal value, bool active) =>
                          Icon(value.selectorIcon(active: active)),
                      onSelected: (WeightGoal value) => setState(() {
                        _goal = value;
                        _isRefused = false;
                      }),
                    ),
                  ),
                ),
              ],
            ),
            _ruler(
              context,
              notifier: _notifier,
              weight: _weight,
              onChanged: (double weight) => setState(() {
                _weight = weight;
                _isRefused = false;
              }),
            ),
            if (_isRefused || _goal == WeightGoal.maintain)
              QPWidgetGroup(
                children: <Widget>[
                  if (_goal == WeightGoal.maintain)
                    QPGroupedListTile(
                      color: tileColor,
                      dense: true,
                      title: Text(
                        context.l10n.targetRange,
                        style: theme.textTheme.bodyLarge,
                        maxLines: 1,
                      ),
                      trailing: Text(
                        _notifier.unit.maintainTargetToString(
                          _target,
                          _notifier.unitPrecision,
                        ),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  if (_isRefused)
                    QPGroupedWidget(
                      color: colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(QPLayout.padding),
                        child: Semantics(
                          liveRegion: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: QPLayout.smallPadding,
                            children: <Widget>[
                              Text(
                                context.l10n.lowestTargetWeight(
                                  weight: _notifier.unit.targetToString(
                                    _lowestTarget,
                                    _notifier.unitPrecision,
                                  ),
                                ),
                                style: theme.textTheme.emphasized.bodyLarge!
                                    .copyWith(
                                      color: colorScheme.onErrorContainer,
                                    ),
                              ),
                              Text(
                                context.l10n.target_weight_warning,
                                style: theme.textTheme.bodyMedium!.copyWith(
                                  color: colorScheme.onErrorContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// The buttons of a dialog that saves with [onSave].
List<Widget> actions(BuildContext context, VoidCallback onSave) => <Widget>[
  QPDialogAction(
    onPressed: () => Navigator.pop(context, false),
    icon: PhosphorIconsRegular.x,
    label: context.l10n.abort,
  ),
  QPDialogAction(
    onPressed: onSave,
    icon: PhosphorIconsFill.floppyDiskBack,
    label: context.l10n.save,
    isPrimary: true,
  ),
];
