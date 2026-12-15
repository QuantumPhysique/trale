import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trale/core/backup.dart';
import 'package:trale/core/home_layout.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/units.dart';

void main() {
  group('Backup', () {
    late Directory tempDir;
    late Box<Measurement> box;
    late Preferences prefs;

    setUpAll(() async {
      Hive.registerAdapter(MeasurementAdapter());
    });

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('hive_test_');
      Hive.init(tempDir.path);
      box = await Hive.openBox<Measurement>('measurements_test');
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = Preferences.forTesting(await SharedPreferences.getInstance());
      Preferences.testInstance = prefs;
      MeasurementDatabase.testInstance = MeasurementDatabase.forTesting(box);
    });

    tearDown(() async {
      await box.close();
      MeasurementDatabase.resetInstance();
      Preferences.resetInstance();
      await Hive.deleteFromDisk();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('writes the settings and one user with its measurements', () async {
      await box.add(Measurement(weight: 75.0, date: DateTime(2024, 1, 1)));
      // No settings: every default a backup compares with matches the one
      // loadDefaultSettings writes.
      expect(jsonDecode(Backup.current().toJsonString()), <String, Object>{
        'app': 'trale',
        'version': 1,
        'settings': <String, Object>{},
        'users': <Object>[
          <String, Object>{
            'settings': <String, Object>{},
            'measurements': <Object>[
              <String, Object>{
                'date': '2024-01-01T00:00:00.000',
                'weight_kg': 75.0,
              },
            ],
          },
        ],
      });
    });

    test('rejects a backup of an unknown version', () {
      const String backup =
          '{"app": "trale", "version": 2, "users": [{"measurements": []}]}';
      expect(() => Backup.parse(backup), throwsFormatException);
    });

    test('restores a note to the same measurement stored without it', () async {
      await box.add(Measurement(weight: 64.5, date: DateTime(2024, 6, 8, 6)));
      const String backup =
          '{"app": "trale", "version": 1, "users": [{"measurements": [{'
          '"date": "2024-06-08T06:00:00.000", "weight_kg": 64.5, '
          '"note": "After breakfast"}]}]}';

      final int added = await MeasurementDatabase().insertMeasurementList(
        Backup.parse(backup).measurements,
      );

      expect(added, 0);
      expect(box.values.single.note, 'After breakfast');
    });

    test('reads back the exported measurements and settings', () async {
      for (final Measurement m in <Measurement>[
        Measurement(weight: 65.0, date: DateTime(2024, 6, 1, 6, 30)),
        Measurement(
          weight: 64.5,
          date: DateTime(2024, 6, 8, 6, 0),
          note: 'After breakfast',
        ),
        Measurement(weight: 63.8, date: DateTime(2024, 6, 15, 7, 0)),
      ]) {
        await box.add(m);
      }
      prefs
        ..nightMode = 'on'
        ..unit = TraleUnit.lb
        ..homeLayout = HomeLayout.thirdLeft
        ..homeShortStats = <HomeStat?>[null, HomeStat.currentStreak, null, null]
        ..userName = 'Ada'
        ..userTargetWeight = 60
        ..userTargetWeightDate = DateTime(2024, 9, 1);
      final String exported = Backup.current().toJsonString();

      prefs.resetSettings();
      final Backup backup = Backup.parse(exported);
      expect(backup.measurements[1].note, 'After breakfast');
      expect(backup.settings, <String, Object>{
        'qp_nightMode': 'on',
        'unit': 'lb',
        'homeLayout': 'thirdLeft',
        'homeShortStats': ',currentStreak,,',
      });
      expect(backup.userSettings, <String, Object>{
        'userName': 'Ada',
        'userTargetWeight': 60.0,
        'userTargetWeightDate': '2024-09-01T00:00:00.000',
      });
      await backup.restoreSettings();

      expect(backup.toJsonString(), exported);
      expect(Backup.current().toJsonString(), exported);
    });
  });
}
