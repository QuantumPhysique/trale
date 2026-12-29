// Driver for the screenshot tour.
//
// Mirrors test_driver/integration_test.dart but writes to the repo-root
// screenshots/ directory instead of app/screenshots/, and treats slashes in a
// screenshot name as directories so the tour can group its output by form
// factor, theme and brightness (e.g. `tablet/berry/dark/02_stats` →
// screenshots/tablet/berry/dark/02_stats.png).
//
// SCREENSHOT_DIR in the environment names another directory than the repo-root
// one, as the store screenshots use for the shots they are composed from.
//
// Usage (from app/):
//   flutter drive \
//     --driver=test_driver/screenshot_driver.dart \
//     --target=integration_test/screenshots_test.dart \
//     --device-id=<device-id>

import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

final String _directory =
    Platform.environment['SCREENSHOT_DIR'] ?? '../screenshots';

Future<void> main() => integrationDriver(
  onScreenshot:
      (String name, List<int> bytes, [Map<String, Object?>? args]) async {
        final File file = File('$_directory/$name.png');
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes);
        return true;
      },
  // Without the default, which dumps every screenshot as JSON too.
  responseDataCallback: null,
);
