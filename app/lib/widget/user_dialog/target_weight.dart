part of '../user_dialog.dart';

/// Target weight settings group with enable/disable toggle.
///
/// When disabled, only the toggle is shown. When enabled, the group expands
/// to show the target weight, or the target range of the maintain goal, and
/// for the other goals the target date.
class TargetWeightGroup extends StatelessWidget {
  /// Creates a [TargetWeightGroup].
  const TargetWeightGroup({
    super.key,
    required this.notifier,
    required this.onRefresh,
  });

  /// The notifier providing user settings.
  final TraleNotifier notifier;

  /// Callback invoked when a field changes.
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final Color tileColor = Theme.of(context).colorScheme.surfaceBright;
    final bool enabled = notifier.targetWeightEnabled;
    final bool maintaining = notifier.weightGoal == WeightGoal.maintain;
    final MeasurementDatabase db = MeasurementDatabase();

    final bool canEnable = !db.isEmpty;

    return QPWidgetGroup(
      children: <Widget>[
        // ── Enable / disable toggle ─────────────────────────────────
        QPGroupedSwitchListTile(
          color: tileColor,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: QPLayout.padding,
          ),
          leading: PPIcon(PhosphorIconsDuotone.target, context),
          title: Text(
            context.l10n.targetWeightEnabled,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          subtitle: Text(context.l10n.targetWeightEnabledSubtitle),
          value: enabled,
          onChanged: canEnable
              ? (bool? value) {
                  notifier.targetWeightEnabled = value!;
                  MeasurementDatabase().fireStream();
                  onRefresh();
                }
              : null,
        ),

        // ── Expanded target weight settings (only when enabled) ─────
        if (enabled) ...<Widget>[
          _TargetTile(
            icon: notifier.userTargetWeight == null
                ? PhosphorIconsDuotone.scales
                : notifier.weightGoal.icon,
            title: notifier.userTargetWeight == null
                ? context.l10n.targetWeight
                : notifier.weightGoal.nameLong(context),
            value: notifier.userTargetWeight == null
                ? context.l10n.addTargetWeight
                : maintaining
                ? notifier.unit.maintainTargetToString(
                    notifier.userTargetWeight!,
                    notifier.unitPrecision,
                  )
                : notifier.unit.targetToString(
                    notifier.userTargetWeight!,
                    notifier.unitPrecision,
                  ),
            onTap: () async {
              await showTargetWeightDialog(
                context: context,
                // A new target starts at the trend the goals are judged by,
                // so that a maintain goal starts inside its range.
                weight:
                    notifier.userTargetWeight ??
                    (db.isEmpty
                        ? Preferences().defaultUserWeight
                        : MeasurementInterpolation().interpolationForDay(
                            db.lastDate,
                          )!),
              );
              notifier.notify;
              onRefresh();
            },
          ),
          if (notifier.userTargetWeight != null && !maintaining)
            _TargetTile(
              icon: PhosphorIconsDuotone.calendarCheck,
              title: context.l10n.targetWeightDate,
              value: notifier.userTargetWeightDate != null
                  ? notifier
                        .dateFormat(context)
                        .format(notifier.userTargetWeightDate!)
                  : context.l10n.addTargetWeightDate,
              onTap: () async {
                await showTargetWeightDateDialog(context: context);
                notifier.notify;
                onRefresh();
              },
            ),
        ],
      ],
    );
  }
}

/// A part of the target, which opens its dialog when tapped.
class _TargetTile extends StatelessWidget {
  const _TargetTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return QPGroupedListTile(
      color: Theme.of(context).colorScheme.surfaceBright,
      contentPadding: const EdgeInsets.symmetric(horizontal: QPLayout.padding),
      leading: PPIcon(icon, context),
      title: Text(title, style: textTheme.bodyLarge),
      subtitle: Text(value),
      trailing: PPIcon(PhosphorIconsRegular.caretRight, context),
      onTap: onTap,
    );
  }
}
