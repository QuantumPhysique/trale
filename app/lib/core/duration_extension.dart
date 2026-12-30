import 'package:material_ui/material_ui.dart';
import 'package:trale/l10n-gen/app_localizations.dart';

/// Extension for converting [Duration] to human-readable strings.
extension StringExtension on Duration {
  /// The duration rounded to days, weeks, months or years, and that unit.
  ({String value, String unit}) durationParts(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final int days = inDays;
    if (days < 28) {
      return (value: '$days', unit: l10n.dayUnit(count: days));
    } else if (days < 12 * 7) {
      final int weeks = (days / 7).round();
      return (value: '$weeks', unit: l10n.weekUnit(count: weeks));
    } else if (days <= 365 * 4) {
      final int months = (days / 30).round();
      return (value: '$months', unit: l10n.monthUnit(count: months));
    } else {
      final int years = (days / 365).round();
      return (value: '$years', unit: l10n.yearUnit(count: years));
    }
  }
}
