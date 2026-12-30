part of '../trale_notifier.dart';

/// Extension on [TraleNotifier] holding trale-specific UI hint state.
///
/// [language], [showOnBoarding], [showChangelog], [lastBuildNumber] are now
/// inherited from [QPNotifier] / [QPUiStateExtension].
extension UiStateExtension on TraleNotifier {
  /// Whether to show the measurement hint banner.
  bool get showMeasurementHintBanner => _prefs.showMeasurementHintBanner;

  /// Sets the measurement hint banner flag.
  set showMeasurementHintBanner(bool show) {
    if (show != showMeasurementHintBanner) {
      _prefs.showMeasurementHintBanner = show;
      notify;
    }
  }

  /// Whether to show the GitHub star banner.
  bool get showGithubStarBanner => _prefs.showGithubStarBanner;

  /// Sets the GitHub star banner flag.
  set showGithubStarBanner(bool show) {
    if (show != showGithubStarBanner) {
      _prefs.showGithubStarBanner = show;
      notify;
    }
  }
}
