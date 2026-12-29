part of '../trale_notifier.dart';

/// Extension on [TraleNotifier] holding user body and weight state.
///
/// [firstDay] is delegated to [QPDisplayStateExtension] on [QPNotifier].
extension UserStateExtension on TraleNotifier {
  // ── Delegate to QPDisplayStateExtension ───────────────────────────────────

  /// Current first day of week preference.
  TraleFirstDay get firstDay {
    final QPNotifier n = this;
    return n.firstDay;
  }

  /// Sets the first day of week.
  set firstDay(TraleFirstDay value) {
    final QPNotifier n = this;
    n.firstDay = value;
  }

  // ── Trale-specific user state ─────────────────────────────────────────────

  /// getter
  TraleUnit get unit => _prefs.unit;

  /// setter
  set unit(TraleUnit newUnit) {
    if (unit != newUnit) {
      _prefs.unit = newUnit;
      notify;
    }
  }

  /// getter
  TraleUnitHeight get heightUnit => _prefs.heightUnit;

  /// setter
  set heightUnit(TraleUnitHeight newHeightUnit) {
    if (heightUnit != newHeightUnit) {
      _prefs.heightUnit = newHeightUnit;
      notify;
    }
  }

  /// getter
  TraleUnitPrecision get unitPrecision => _prefs.unitPrecision;

  /// setter
  set unitPrecision(TraleUnitPrecision newPrecision) {
    if (unitPrecision != newPrecision) {
      _prefs.unitPrecision = newPrecision;
      notify;
    }
  }

  /// getter
  String get userName => _prefs.userName;

  /// setter
  set userName(String newName) {
    if (userName != newName) {
      _prefs.userName = newName;
      notify;
    }
  }

  /// getter for target weight enabled
  bool get targetWeightEnabled => _prefs.targetWeightEnabled;

  /// setter for target weight enabled
  set targetWeightEnabled(bool enabled) {
    if (enabled != targetWeightEnabled) {
      _prefs.targetWeightEnabled = enabled;
      if (enabled) {
        _goalRestarted();
      } else {
        _goalChanged();
      }
      notify;
    }
  }

  /// getter – returns target weight only when the feature is enabled
  double? get effectiveTargetWeight =>
      targetWeightEnabled ? _prefs.userTargetWeight : null;

  /// getter
  double? get userTargetWeight => _prefs.userTargetWeight;

  /// setter
  set userTargetWeight(double? newWeight) {
    if (userTargetWeight != newWeight) {
      _prefs.userTargetWeight = newWeight;
      _goalRestarted();
      notify;
    }
  }

  /// getter
  WeightGoal get weightGoal => _prefs.weightGoal;

  /// setter
  set weightGoal(WeightGoal newGoal) {
    if (weightGoal != newGoal) {
      _prefs.weightGoal = newGoal;
      _goalRestarted();
      notify;
    }
  }

  /// getter for the weights counting as on target, only when enabled
  TargetRange? get effectiveTargetRange {
    final double? targetWeight = effectiveTargetWeight;
    return targetWeight != null ? weightGoal.range(targetWeight) : null;
  }

  /// getter for the target date, only when enabled and the goal has one.
  /// The maintain goal keeps a stored date for switching back.
  DateTime? get effectiveTargetWeightDate =>
      targetWeightEnabled && weightGoal != WeightGoal.maintain
      ? userTargetWeightDate
      : null;

  /// getter for target weight date
  DateTime? get userTargetWeightDate => _prefs.userTargetWeightDate;

  /// setter for target weight date
  set userTargetWeightDate(DateTime? newDate) {
    if (userTargetWeightDate != newDate) {
      _prefs.userTargetWeightDate = newDate;
      notify;
    }
  }

  /// Day the goal starts from: the one the target weight was set on, or without
  /// a measurement on it the last day before with one; null without either.
  DateTime? get userTargetWeightSetDate {
    final DateTime? date = _prefs.userTargetWeightSetDate;
    if (date == null || MeasurementInterpolation().hasMeasurementOnDay(date)) {
      return date;
    }
    for (final Measurement measurement in MeasurementDatabase().measurements) {
      if (measurement.date.isBefore(date)) {
        return measurement.date;
      }
    }
    return null;
  }

  /// setter for date when target weight was set
  set userTargetWeightSetDate(DateTime? newDate) {
    if (_prefs.userTargetWeightSetDate != newDate) {
      _prefs.userTargetWeightSetDate = newDate;
      notify;
    }
  }

  /// getter for weight at time of setting target weight (in kg).
  /// Dynamically looks up the measurement on [userTargetWeightSetDate].
  /// Returns null without such a day.
  double? get userTargetWeightSetWeight {
    final DateTime? date = userTargetWeightSetDate;
    if (date == null) {
      return null;
    }
    return MeasurementInterpolation().measurementForDay(date);
  }

  /// get user height in [cm]
  double? get userHeight => _prefs.userHeight;

  /// set user height in [cm]
  set userHeight(double? newHeight) {
    if (userHeight != newHeight) {
      _prefs.userHeight = newHeight;
      notify;
    }
  }

  /// getter
  InterpolStrength get interpolStrength => _prefs.interpolStrength;

  /// setter
  set interpolStrength(InterpolStrength strength) {
    if (interpolStrength != strength) {
      _prefs.interpolStrength = strength;
      MeasurementDatabase().reinit();
      notify;
    }
  }

  /// getter
  bool get physiologicalModel => _prefs.physiologicalModel;

  /// setter
  set physiologicalModel(bool enabled) {
    if (physiologicalModel != enabled) {
      _prefs.physiologicalModel = enabled;
      MeasurementDatabase().reinit();
      notify;
    }
  }

  /// Whether the physiological model's strength follows the phase.
  bool get autoStrength => _prefs.autoStrength;

  /// setter
  set autoStrength(bool enabled) {
    if (autoStrength != enabled) {
      _prefs.autoStrength = enabled;
      MeasurementDatabase().reinit();
      notify;
    }
  }

  /// Dates the goal's last change today and recomputes the curve.
  void _goalRestarted() {
    _prefs.weightGoalChangedDate = DateTime.now();
    _goalChanged();
  }

  /// Recomputes the curve while the automatic strength reads the goal, once
  /// for all the goal fields a dialog saves together.
  void _goalChanged() {
    if (!physiologicalModel || !autoStrength || _goalRecomputePending) {
      return;
    }
    _goalRecomputePending = true;
    scheduleMicrotask(() {
      _goalRecomputePending = false;
      MeasurementDatabase().reinit();
    });
  }

  /// getter
  bool get healthConnectEnabled => _prefs.healthConnectEnabled;

  /// setter
  set healthConnectEnabled(bool enabled) {
    if (healthConnectEnabled != enabled) {
      _prefs.healthConnectEnabled = enabled;
      notify;
    }
  }

  /// getter
  bool get healthConnectImportEnabled => _prefs.healthConnectImportEnabled;

  /// setter
  set healthConnectImportEnabled(bool enabled) {
    if (healthConnectImportEnabled != enabled) {
      _prefs.healthConnectImportEnabled = enabled;
      // The first full-history import runs from the settings page instead of
      // here: it has to ask for the history permission and report what it got,
      // and neither belongs in a setter.
      notify;
    }
  }

  /// getter
  bool get healthConnectExportEnabled => _prefs.healthConnectExportEnabled;

  /// setter
  set healthConnectExportEnabled(bool enabled) {
    if (healthConnectExportEnabled != enabled) {
      _prefs.healthConnectExportEnabled = enabled;
      notify;
    }
  }
}
