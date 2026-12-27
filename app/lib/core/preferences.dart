import 'package:flutter/foundation.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trale/core/backup_interval.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/home_layout.dart';
import 'package:trale/core/interpolation.dart';
import 'package:trale/core/language.dart';
import 'package:trale/core/smoothing.dart';
import 'package:trale/core/stats_range.dart';
import 'package:trale/core/unit_precision.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/core/zoom_level.dart';

part 'preferences/user_prefs.dart';
part 'preferences/stats_prefs.dart';
part 'preferences/theme_prefs.dart';
part 'preferences/unit_prefs.dart';
part 'preferences/backup_prefs.dart';
part 'preferences/display_prefs.dart';
part 'preferences/ui_prefs.dart';
part 'preferences/reminder_prefs.dart';
part 'preferences/health_connect_prefs.dart';

/// Trale's preferences, extending [QPPreferences] with app-specific keys.
class Preferences extends QPPreferences {
  /// Singleton constructor.
  factory Preferences() => _instance;

  Preferences._internal() : super.base();

  /// Constructor for testing with a pre-configured [SharedPreferences].
  @visibleForTesting
  Preferences.forTesting(super.prefs) : super.baseForTesting();

  /// Singleton instance.
  static Preferences _instance = Preferences._internal();

  /// Replace the singleton instance for testing.
  @visibleForTesting
  static set testInstance(Preferences instance) => _instance = instance;

  /// Reset the singleton instance after testing.
  @visibleForTesting
  static void resetInstance() {
    _instance = Preferences._internal();
  }

  // ---------------------------------------------------------------------------
  // Default theme name (required by QPPreferences)
  // ---------------------------------------------------------------------------

  @override
  String get defaultThemeName => QPCustomTheme.water.name;

  // ---------------------------------------------------------------------------
  // Trale-specific default values
  // ---------------------------------------------------------------------------

  /// Default for userName.
  final String defaultUserName = '';

  /// Default for target weight enabled.
  final bool defaultTargetWeightEnabled = false;

  /// Default for userTargetWeight in kg.
  final double? defaultUserTargetWeight = null;

  /// Default for userTargetWeightDate (not set).
  final DateTime? defaultUserTargetWeightDate = null;

  /// Default for userTargetWeightSetDate (not set).
  final DateTime? defaultUserTargetWeightSetDate = null;

  /// Default for weightGoalChangedDate (never changed).
  final DateTime? defaultWeightGoalChangedDate = null;

  /// Default weight goal.
  final WeightGoal defaultWeightGoal = WeightGoal.lose;

  /// Default for statsRangeFrom.
  final DateTime? defaultStatsRangeFrom = null;

  /// Default for statsRangeTo.
  final DateTime? defaultStatsRangeTo = null;

  /// Default for stats use interpolation (true = interpolated, false = raw).
  final bool defaultStatsUseInterpolation = true;

  /// Default user weight in kg.
  final double defaultUserWeight = 70;

  /// Default user height in m.
  final double? defaultUserHeight = null;

  /// Default unit.
  final TraleUnit defaultUnit = TraleUnit.kg;

  /// Default height unit.
  final TraleUnitHeight defaultHeightUnit = TraleUnitHeight.metric;

  /// Default unit precision.
  final TraleUnitPrecision defaultUnitPrecision =
      TraleUnitPrecision.unitDefault;

  /// Default interpolation strength.
  final InterpolStrength defaultInterpolStrength = InterpolStrength.medium;

  /// Default for physiologicalModel: the physiological model.
  final bool defaultPhysiologicalModel = true;

  /// Default for autoStrength: the chosen strength until the automatic one
  /// has proven itself.
  final bool defaultAutoStrength = false;

  /// Default for smoothingState, nothing learned yet.
  final SmoothingState? defaultSmoothingState = null;

  /// Default for smoothingFittedDays.
  final int defaultSmoothingFittedDays = 0;

  /// Default zoom level.
  final ZoomLevel defaultZoomLevel = ZoomLevel.all;

  /// Default for animatedMeasurements.
  final bool defaultAnimatedMeasurements = true;

  /// Default for expressiveShapes: plain dots.
  final bool defaultExpressiveShapes = false;

  /// Default for chartStripes.
  final bool defaultChartStripes = false;

  /// Default for scientificChart: the shaded curve.
  final bool defaultScientificChart = false;

  /// Default layout of the stats above the chart: the two cards shown before
  /// the layout could be chosen.
  final HomeLayout defaultHomeLayout = HomeLayout.thirdLeft;

  /// Default backup interval.
  final BackupInterval defaultBackupInterval = BackupInterval.monthly;

  /// Latest backup date.
  final DateTime defaultLatestBackupDate = DateTime.fromMillisecondsSinceEpoch(
    0,
  );

  /// Latest backup reminder date.
  final DateTime defaultLatestBackupReminderDate =
      DateTime.fromMillisecondsSinceEpoch(0);

  /// Default show measurement hint banner.
  final bool defaultShowMeasurementHintBanner = true;

  /// Default show stats hint banner.
  final bool defaultShowStatsHintBanner = true;

  /// Default show GitHub star banner.
  final bool defaultShowGithubStarBanner = true;

  /// Default stats range.
  final StatsRange defaultStatsRange = StatsRange.all;

  /// Default for legacyReminderIdsCleared.
  final bool defaultLegacyReminderIdsCleared = false;

  /// Default for healthConnectEnabled.
  final bool defaultHealthConnectEnabled = false;

  /// Default for healthConnectImportEnabled.
  final bool defaultHealthConnectImportEnabled = false;

  /// Default for healthConnectExportEnabled.
  final bool defaultHealthConnectExportEnabled = false;

  // ---------------------------------------------------------------------------
  // loadDefaultSettings override
  // ---------------------------------------------------------------------------

  @override
  void loadDefaultSettings({bool override = false}) {
    // Apply all QP-owned defaults first.
    super.loadDefaultSettings(override: override);

    // Trale-specific defaults.
    if (override || !prefs.containsKey('unit')) {
      unit = defaultUnit;
    }
    if (override || !prefs.containsKey('unitPrecision')) {
      unitPrecision = defaultUnitPrecision;
    }
    if (override || !prefs.containsKey('heightUnit')) {
      heightUnit = defaultHeightUnit;
    }
    if (override || !prefs.containsKey('interpolStrength')) {
      interpolStrength = defaultInterpolStrength;
    }
    if (override || !prefs.containsKey('physiologicalModel')) {
      physiologicalModel = defaultPhysiologicalModel;
    }
    if (!physiologicalModelMigrated) {
      // Released versions stored the Gaussian interpolation as everyone's
      // default, so every install moves to the new default once.
      physiologicalModel = defaultPhysiologicalModel;
      physiologicalModelMigrated = true;
    }
    if (override || !prefs.containsKey('autoStrength')) {
      autoStrength = defaultAutoStrength;
    }
    if (override) {
      smoothingState = defaultSmoothingState;
    }
    if (override || !prefs.containsKey('smoothingFittedDays')) {
      smoothingFittedDays = defaultSmoothingFittedDays;
    }
    if (override || !prefs.containsKey('userName')) {
      userName = defaultUserName;
    }
    if (override || !prefs.containsKey('targetWeightEnabled')) {
      targetWeightEnabled = defaultTargetWeightEnabled;
    }
    if (override || !prefs.containsKey('userTargetWeight')) {
      userTargetWeight = defaultUserTargetWeight;
    }
    if (override || !prefs.containsKey('userTargetWeightDate')) {
      userTargetWeightDate = defaultUserTargetWeightDate;
    }
    if (override || !prefs.containsKey('userTargetWeightSetDate')) {
      userTargetWeightSetDate = defaultUserTargetWeightSetDate;
    }
    if (override || !prefs.containsKey('weightGoalChangedDate')) {
      weightGoalChangedDate = defaultWeightGoalChangedDate;
    }
    if (override || !prefs.containsKey('weightGoal')) {
      // Released versions stored only lose or gain, as the bool 'looseWeight'.
      weightGoal = !override && prefs.containsKey('looseWeight')
          ? (prefs.getBool('looseWeight')! ? WeightGoal.lose : WeightGoal.gain)
          : defaultWeightGoal;
      prefs.remove('looseWeight');
    }
    if (override || !prefs.containsKey('userHeight')) {
      userHeight = defaultUserHeight;
    }
    if (override || !prefs.containsKey('zoomLevel')) {
      zoomLevel = defaultZoomLevel;
    }
    if (override || !prefs.containsKey('animatedMeasurements')) {
      animatedMeasurements = defaultAnimatedMeasurements;
    }
    if (override || !prefs.containsKey('expressiveShapes')) {
      expressiveShapes = defaultExpressiveShapes;
    }
    if (override || !prefs.containsKey('chartStripes')) {
      chartStripes = defaultChartStripes;
    }
    if (override || !prefs.containsKey('scientificChart')) {
      scientificChart = defaultScientificChart;
    }
    if (override || !prefs.containsKey('homeLayout')) {
      homeLayout = defaultHomeLayout;
    }
    if (override || !prefs.containsKey('homeShortStats')) {
      homeShortStats = List<HomeStat?>.filled(homeShortSlots, null);
    }
    if (override || !prefs.containsKey('homeLongStats')) {
      homeLongStats = List<HomeLongStat?>.filled(homeLongSlots, null);
    }
    if (override || !prefs.containsKey('backupInterval')) {
      backupInterval = defaultBackupInterval;
    }
    if (override || !prefs.containsKey('latestBackupDate')) {
      latestBackupDate = defaultLatestBackupDate;
    }
    if (override || !prefs.containsKey('latestBackupReminderDate')) {
      latestBackupReminderDate = defaultLatestBackupReminderDate;
    }
    if (override || !prefs.containsKey('showMeasurementHintBanner')) {
      showMeasurementHintBanner = defaultShowMeasurementHintBanner;
    }
    if (override || !prefs.containsKey('showStatsHintBanner')) {
      showStatsHintBanner = defaultShowStatsHintBanner;
    }
    if (override || !prefs.containsKey('showGithubStarBanner')) {
      showGithubStarBanner = defaultShowGithubStarBanner;
    }
    if (override || !prefs.containsKey('statsRange')) {
      statsRange = defaultStatsRange;
    }
    if (override || !prefs.containsKey('statsRangeFrom')) {
      statsRangeFrom = defaultStatsRangeFrom;
    }
    if (override || !prefs.containsKey('statsRangeTo')) {
      statsRangeTo = defaultStatsRangeTo;
    }
    if (override || !prefs.containsKey('statsUseInterpolation')) {
      statsUseInterpolation = defaultStatsUseInterpolation;
    }
    if (override || !prefs.containsKey('legacyReminderIdsCleared')) {
      legacyReminderIdsCleared = defaultLegacyReminderIdsCleared;
    }
    if (override || !prefs.containsKey('healthConnectEnabled')) {
      healthConnectEnabled = defaultHealthConnectEnabled;
    }
    if (override || !prefs.containsKey('healthConnectImportEnabled')) {
      healthConnectImportEnabled = defaultHealthConnectImportEnabled;
    }
    if (override || !prefs.containsKey('healthConnectExportEnabled')) {
      healthConnectExportEnabled = defaultHealthConnectExportEnabled;
    }
    // Released versions cached the interpolation here; it is recomputed on
    // every start now.
    if (prefs.containsKey('interpolation_cache')) {
      prefs.remove('interpolation_cache');
    }
  }

  // ---------------------------------------------------------------------------
  // Backup
  // ---------------------------------------------------------------------------

  @override
  Map<String, QPBackupSetting<Object>> get backupSettings =>
      <String, QPBackupSetting<Object>>{
        ...super.backupSettings,
        'unit': QPBackupSetting<String>(
          defaultUnit.name,
          isValid: (String value) => value.toTraleUnit() != null,
        ),
        'unitPrecision': QPBackupSetting<String>(
          defaultUnitPrecision.name,
          isValid: (String value) => value.toTraleUnitPrecision() != null,
        ),
        'heightUnit': QPBackupSetting<String>(
          defaultHeightUnit.name,
          isValid: (String value) => value.toTraleUnitHeight() != null,
        ),
        'interpolStrength': QPBackupSetting<String>(
          defaultInterpolStrength.name,
          isValid: (String value) => value.toInterpolStrength() != null,
        ),
        'physiologicalModel': QPBackupSetting<bool>(defaultPhysiologicalModel),
        'autoStrength': QPBackupSetting<bool>(defaultAutoStrength),
        'statsUseInterpolation': QPBackupSetting<bool>(
          defaultStatsUseInterpolation,
        ),
        'chartStripes': QPBackupSetting<bool>(defaultChartStripes),
        'scientificChart': QPBackupSetting<bool>(defaultScientificChart),
        'backupInterval': QPBackupSetting<String>(
          defaultBackupInterval.name,
          isValid: (String value) => value.toBackupInterval() != null,
        ),
        'animatedMeasurements': QPBackupSetting<bool>(
          defaultAnimatedMeasurements,
        ),
        'expressiveShapes': QPBackupSetting<bool>(defaultExpressiveShapes),
        'homeLayout': QPBackupSetting<String>(
          defaultHomeLayout.name,
          isValid: (String value) => value.toHomeLayout() != null,
        ),
        'homeShortStats': QPBackupSetting<String>(
          emptyHomeShortSlots,
          isValid: (String value) =>
              isHomeSlots(value, HomeStat.values, homeShortSlots),
        ),
        'homeLongStats': QPBackupSetting<String>(
          emptyHomeLongSlots,
          isValid: (String value) =>
              isHomeSlots(value, HomeLongStat.values, homeLongSlots),
        ),
      };

  /// Settings of the user a backup restores, by preference key.
  Map<String, QPBackupSetting<Object>>
  get userBackupSettings => <String, QPBackupSetting<Object>>{
    'userName': QPBackupSetting<String>(defaultUserName),
    'userHeight': QPBackupSetting<double>(defaultUserHeight ?? -1),
    'targetWeightEnabled': QPBackupSetting<bool>(defaultTargetWeightEnabled),
    'userTargetWeight': QPBackupSetting<double>(defaultUserTargetWeight ?? -1),
    'userTargetWeightDate': QPBackupSetting<String>(
      (defaultUserTargetWeightDate ?? DateTime.fromMillisecondsSinceEpoch(0))
          .toIso8601String(),
      isValid: _isStoredDate,
    ),
    'userTargetWeightSetDate': QPBackupSetting<String>(
      (defaultUserTargetWeightSetDate ?? DateTime.fromMillisecondsSinceEpoch(0))
          .toIso8601String(),
      isValid: _isStoredDate,
    ),
    'weightGoalChangedDate': QPBackupSetting<String>(
      (defaultWeightGoalChangedDate ?? DateTime.fromMillisecondsSinceEpoch(0))
          .toIso8601String(),
      isValid: _isStoredDate,
    ),
    'weightGoal': QPBackupSetting<String>(
      defaultWeightGoal.name,
      isValid: (String value) => value.toWeightGoal() != null,
    ),
  };

  /// Whether the target date getters can read [value].
  static bool _isStoredDate(String value) =>
      value.isEmpty || DateTime.tryParse(value) != null;
}
