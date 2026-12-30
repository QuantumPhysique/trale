import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart';

import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/preferences.dart';

/// Enum with all available ranges used for the statistics page
enum StatsRange {
  /// all
  all,

  /// set date
  sinceTarget,

  /// year
  lastYear,

  /// custom
  custom,
}

/// extend stats range
extension StatsRangeExtension on StatsRange {
  /// get international name
  String nameLong(BuildContext context) => <StatsRange, String>{
    StatsRange.all: context.l10n.all.inCaps,
    StatsRange.sinceTarget: context.l10n.sinceTarget.inCaps,
    StatsRange.lastYear: '1 ${context.l10n.yearUnit(count: 1)}',
    StatsRange.custom: context.l10n.custom.inCaps,
  }[this]!;

  /// get international name
  ({DateTime? from, DateTime? to}) get dates {
    if (this == StatsRange.all) {
      return (from: null, to: null);
    } else if (this == StatsRange.sinceTarget) {
      final Preferences prefs = Preferences();
      final DateTime? setDate = prefs.userTargetWeightSetDate;
      return (from: setDate, to: null);
    } else if (this == StatsRange.lastYear) {
      return (
        from: DateTime.now().subtract(const Duration(days: 365)),
        to: DateTime.now(),
      );
    }
    // StatsRange.custom

    final Preferences prefs = Preferences();
    return (from: prefs.statsRangeFrom, to: prefs.statsRangeTo);
  }

  /// get string expression
  String get name => toString().split('.').last;
}

/// convert string to stats range
extension StatsRangeParsing on String {
  /// convert string to stats range
  StatsRange? toStatsRange() {
    for (final StatsRange range in StatsRange.values) {
      if (this == range.name) {
        return range;
      }
    }
    return null;
  }
}
