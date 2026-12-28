part of '../preferences.dart';

/// Extension grouping display_prefs settings on [Preferences].
///
/// [firstDay] and [datePrintFormat] are now owned by
/// [QPDisplayPrefsExtension] on [QPPreferences].
extension DisplayPrefsExtension on Preferences {
  /// get zoom level
  ZoomLevel get zoomLevel => prefs.getInt('zoomLevel')!.toZoomLevel()!;

  /// set zoom Level
  set zoomLevel(ZoomLevel level) => prefs.setInt('zoomLevel', level.index);

  /// Whether a wave runs through the measurements in the chart now and then.
  bool get animatedMeasurements => prefs.getBool('animatedMeasurements')!;

  /// Sets whether a wave runs through the measurements in the chart.
  set animatedMeasurements(bool value) =>
      prefs.setBool('animatedMeasurements', value);

  /// Whether the chart draws animated measurements as spinning, morphing
  /// shapes.
  bool get expressiveShapes => prefs.getBool('expressiveShapes')!;

  /// Set whether the chart draws measurements as expressive shapes.
  set expressiveShapes(bool value) => prefs.setBool('expressiveShapes', value);

  /// Whether the chart shows faint stripes between the weights of its axis.
  bool get chartStripes => prefs.getBool('chartStripes')!;

  /// Sets whether the chart shows faint stripes between the weights of its
  /// axis.
  set chartStripes(bool show) => prefs.setBool('chartStripes', show);

  /// Whether the physiological model's chart draws the trend as a line with
  /// its predictive band.
  bool get scientificChart => prefs.getBool('scientificChart')!;

  /// Sets whether the physiological model's chart draws the trend as a line
  /// with its predictive band.
  set scientificChart(bool enabled) =>
      prefs.setBool('scientificChart', enabled);

  /// Layout of the stats above the chart.
  HomeLayout get homeLayout => prefs.getString('homeLayout')!.toHomeLayout()!;

  /// Sets the layout of the stats above the chart.
  set homeLayout(HomeLayout layout) =>
      prefs.setString('homeLayout', layout.name);

  /// Short stats of the layouts by slot, null for the slot's default.
  List<HomeStat?> get homeShortStats =>
      decodeHomeSlots(prefs.getString('homeShortStats')!, HomeStat.values);

  /// Sets the short stats of the layouts by slot.
  set homeShortStats(List<HomeStat?> stats) =>
      prefs.setString('homeShortStats', encodeHomeSlots(stats));

  /// Long stats of the layouts by slot, null for the slot's default.
  List<HomeLongStat?> get homeLongStats =>
      decodeHomeSlots(prefs.getString('homeLongStats')!, HomeLongStat.values);

  /// Sets the long stats of the layouts by slot.
  set homeLongStats(List<HomeLongStat?> stats) =>
      prefs.setString('homeLongStats', encodeHomeSlots(stats));
}
