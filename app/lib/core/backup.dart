import 'dart:convert';

import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/preferences.dart';

/// A backup file: the settings and the measurements of one user.
class Backup {
  /// Backup of the stored measurements and of the settings that differ from
  /// their defaults.
  factory Backup.current() {
    final Preferences prefs = Preferences();
    return Backup._(
      measurements: MeasurementDatabase().measurements,
      settings: prefs.exportSettings(prefs.backupSettings),
      userSettings: prefs.exportSettings(prefs.userBackupSettings),
    );
  }

  /// Parses a backup written by [toJsonString].
  ///
  /// Throws a [FormatException] if the content is no trale backup, has an
  /// unknown version, does not hold exactly one user or an invalid entry.
  factory Backup.parse(String content) {
    final Object? backup = jsonDecode(content);
    if (backup is! Map<String, dynamic> || backup['app'] != backupApp) {
      throw const FormatException('Not a trale backup');
    }
    if (backup['version'] != backupVersion) {
      throw FormatException('Unknown backup version: ${backup['version']}');
    }
    if (backup case {
      'users': <Object?>[
        final Map<String, dynamic> user &&
            {'measurements': final List<dynamic> entries},
      ],
    }) {
      return Backup._(
        measurements: <Measurement>[
          for (final Object? entry in entries)
            if (entry is Map<String, dynamic>)
              Measurement.fromJson(entry)
            else
              throw FormatException('Invalid measurement in backup: $entry'),
        ],
        settings: _settings(backup),
        userSettings: _settings(user),
      );
    }
    throw const FormatException('Backup must hold exactly one user');
  }

  Backup._({required this.measurements, this.settings, this.userSettings});

  /// Measurements of the user.
  final List<Measurement> measurements;

  /// App-wide settings that differ from their defaults, null if not included.
  final Map<String, Object?>? settings;

  /// Settings of the user that differ from their defaults, null if not
  /// included.
  final Map<String, Object?>? userSettings;

  /// Whether the backup includes settings.
  bool get hasSettings => settings != null || userSettings != null;

  /// Stores the included settings, resetting the ones the backup leaves out.
  ///
  /// Skips a setting this version does not know or cannot read.
  Future<void> restoreSettings() async {
    final Preferences prefs = Preferences();
    if (settings case final Map<String, Object?> values) {
      await prefs.restoreSettings(prefs.backupSettings, values);
    }
    if (userSettings case final Map<String, Object?> values) {
      await prefs.restoreSettings(prefs.userBackupSettings, values);
    }
  }

  static Map<String, Object?>? _settings(Map<String, dynamic> json) =>
      switch (json['settings']) {
        final Map<String, dynamic> settings => settings,
        _ => null,
      };

  /// Backup file content as JSON.
  String toJsonString() =>
      const JsonEncoder.withIndent('  ').convert(<String, Object>{
        'app': backupApp,
        'version': backupVersion,
        'settings': ?settings,
        'users': <Map<String, Object>>[
          <String, Object>{
            'settings': ?userSettings,
            'measurements': <Map<String, Object>>[
              for (final Measurement m in measurements) m.toJson(),
            ],
          },
        ],
      });
}
