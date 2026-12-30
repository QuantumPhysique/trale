part of '../trale_notifier.dart';

/// Extension on [TraleNotifier] holding theme and visual display state.
///
/// [themeMode], [isAmoled], [contrastLevel], [schemeVariant], [theme] are now
/// inherited from [QPNotifier] / [QPThemeStateExtension].
extension ThemeStateExtension on TraleNotifier {
  /// Current zoom level.
  ZoomLevel get zoomLevel => _prefs.zoomLevel;

  /// Advance to the next zoom level.
  void nextZoomLevel() {
    final ZoomLevel newLevel = _prefs.zoomLevel.next;
    if (newLevel != _prefs.zoomLevel) {
      _prefs.zoomLevel = newLevel;
      notify;
    }
  }

  /// Zoom out one step.
  void zoomOut() {
    final ZoomLevel newLevel = _prefs.zoomLevel.zoomOut;
    if (newLevel != _prefs.zoomLevel) {
      _prefs.zoomLevel = newLevel;
      notify;
    }
  }

  /// Whether a wave runs through the measurements in the chart now and then.
  bool get animatedMeasurements => _prefs.animatedMeasurements;

  /// Sets whether a wave runs through the measurements in the chart.
  set animatedMeasurements(bool value) {
    if (value != _prefs.animatedMeasurements) {
      _prefs.animatedMeasurements = value;
      notify;
    }
  }

  /// Whether the chart draws animated measurements as spinning, morphing
  /// shapes.
  bool get expressiveShapes => _prefs.expressiveShapes;

  /// Set whether the chart draws measurements as expressive shapes.
  set expressiveShapes(bool value) {
    if (value != _prefs.expressiveShapes) {
      _prefs.expressiveShapes = value;
      notify;
    }
  }

  /// Zoom in one step.
  void zoomIn() {
    final ZoomLevel newLevel = _prefs.zoomLevel.zoomIn;
    if (newLevel != _prefs.zoomLevel) {
      _prefs.zoomLevel = newLevel;
      notify;
    }
  }

  /// Whether the chart shows faint stripes between the weights of its axis.
  bool get chartStripes => _prefs.chartStripes;

  /// Sets whether the chart shows faint stripes between the weights of its
  /// axis.
  set chartStripes(bool show) {
    if (chartStripes != show) {
      _prefs.chartStripes = show;
      notify;
    }
  }

  /// Whether the physiological model's chart draws the trend as a line with
  /// its predictive band.
  bool get scientificChart => _prefs.scientificChart;

  /// Sets whether the physiological model's chart draws the trend as a line
  /// with its predictive band.
  set scientificChart(bool enabled) {
    if (scientificChart != enabled) {
      _prefs.scientificChart = enabled;
      notify;
    }
  }

  /// Whether the scientific chart is available: only the physiological model
  /// has a predictive band, and only around a smoothed curve.
  bool get scientificChartAvailable =>
      physiologicalModel &&
      (autoStrength || interpolStrength != InterpolStrength.none);

  /// Layout of the stats above the chart.
  HomeLayout get homeLayout => _prefs.homeLayout;

  /// Sets the layout of the stats above the chart.
  set homeLayout(HomeLayout layout) {
    if (layout != homeLayout) {
      _prefs.homeLayout = layout;
      notify;
    }
  }

  /// Short stats of the layouts by slot, null for the slot's default.
  List<HomeStat?> get homeShortStats => _prefs.homeShortStats;

  /// Shows [stat] in the short [slot], or its default for null.
  void setHomeShortStat(int slot, HomeStat? stat) {
    final List<HomeStat?> stats = homeShortStats;
    if (stats[slot] != stat) {
      _prefs.homeShortStats = stats..[slot] = stat;
      notify;
    }
  }

  /// Long stats of the layouts by slot, null for the slot's default.
  List<HomeLongStat?> get homeLongStats => _prefs.homeLongStats;

  /// Shows [stat] in the long [slot], or its default for null.
  void setHomeLongStat(int slot, HomeLongStat? stat) {
    final List<HomeLongStat?> stats = homeLongStats;
    if (stats[slot] != stat) {
      _prefs.homeLongStats = stats..[slot] = stat;
      notify;
    }
  }

  /// Short stats empty slots show, for the target weight and goal.
  List<HomeStat> get defaultHomeShortStats => homeStatDefaults(
    hasTarget: effectiveTargetWeight != null,
    goal: weightGoal,
    isDistanceShown:
        (homeShortStats.first ?? HomeStat.timeToTarget) ==
            HomeStat.timeToTarget &&
        MeasurementStats().isOffTrack &&
        !MeasurementStats().hasPlan,
  );

  /// Long stats empty slots show, for the target weight and goal.
  List<HomeLongStat> get defaultHomeLongStats => homeLongStatDefaults(
    hasTarget: effectiveTargetWeight != null,
    goal: weightGoal,
  );
}
