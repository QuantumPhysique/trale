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

  /// Whether the chart draws measurements as spinning, morphing shapes.
  bool get expressiveShapes => prefs.getBool('expressiveShapes')!;

  /// Set whether the chart draws measurements as expressive shapes.
  set expressiveShapes(bool value) => prefs.setBool('expressiveShapes', value);

  /// Whether the chart shows faint stripes between the weights of its axis.
  bool get chartStripes => prefs.getBool('chartStripes')!;

  /// Sets whether the chart shows faint stripes between the weights of its
  /// axis.
  set chartStripes(bool show) => prefs.setBool('chartStripes', show);
}
