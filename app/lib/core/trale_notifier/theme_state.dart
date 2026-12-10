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

  /// Whether the chart draws measurements as spinning, morphing shapes.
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
}
