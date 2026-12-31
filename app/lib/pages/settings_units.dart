import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/first_day.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/print_format.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/unit_precision.dart';
import 'package:trale/core/units.dart';
import 'package:trale/widget/custom_scroll_view_snapping.dart';
import 'package:trale/widget/menu_list_tile.dart';

/// Settings page for the units and the date format.
class UnitsSettingsPage extends StatelessWidget {
  /// Constructor.
  const UnitsSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    return Scaffold(
      body: SliverAppBarSnap(
        title: l10n.unitsAndDates,
        sliverlist: <Widget>[
          QPWidgetGroup(
            title: l10n.unit,
            children: <Widget>[
              _ButtonsTile<TraleUnit>(
                title: l10n.weight,
                value: notifier.unit,
                values: TraleUnit.values,
                nameOf: (TraleUnit unit) => unit.name,
                onSelected: (TraleUnit unit) => notifier.unit = unit,
              ),
              _ButtonsTile<TraleUnitPrecision>(
                title: l10n.precision.inCaps,
                value: notifier.unitPrecision,
                values: TraleUnitPrecision.values,
                nameOf: (TraleUnitPrecision precision) =>
                    precision.settingsName ?? l10n.defaultFormat,
                onSelected: (TraleUnitPrecision precision) =>
                    notifier.unitPrecision = precision,
              ),
              _ButtonsTile<TraleUnitHeight>(
                title: l10n.height.inCaps,
                value: notifier.heightUnit,
                values: TraleUnitHeight.values,
                nameOf: (TraleUnitHeight unit) => unit.label,
                onSelected: (TraleUnitHeight unit) =>
                    notifier.heightUnit = unit,
              ),
            ],
          ),
          QPWidgetGroup(
            title: l10n.date,
            children: <Widget>[
              const _FirstDayTile(),
              MenuListTile<TraleDatePrintFormat>(
                title: l10n.format,
                value: notifier.datePrintFormat,
                values: TraleDatePrintFormat.values,
                nameOf: (TraleDatePrintFormat format) =>
                    format.pattern ?? l10n.defaultFormat,
                details: notifier.dateFormat(context).format(DateTime.now()),
                onSelected: (TraleDatePrintFormat format) =>
                    notifier.datePrintFormat = format,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Setting with one button per value beside its title, or below it where both
/// do not fit in one row.
class _ButtonsTile<T> extends StatelessWidget {
  const _ButtonsTile({
    required this.title,
    required this.value,
    required this.values,
    required this.nameOf,
    required this.onSelected,
  });

  final String title;
  final T value;
  final List<T> values;
  final String Function(T value) nameOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return QPGroupedWidget(
      color: theme.colorScheme.surfaceBright,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QPLayout.padding,
          vertical: QPLayout.smallPadding,
        ),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: QPLayout.padding,
            runSpacing: QPLayout.smallPadding,
            children: <Widget>[
              Text(title, style: theme.textTheme.bodyLarge),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: QPButtonGroup<T>(
                  items: values,
                  selected: value,
                  color: theme.colorScheme.surfaceContainer,
                  onSelected: onSelected,
                  labelBuilder: (_, T value, _) => Text(nameOf(value)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// First day of the week, whose names load for the language of the app.
class _FirstDayTile extends StatelessWidget {
  const _FirstDayTile();

  @override
  Widget build(BuildContext context) {
    final String locale = Localizations.localeOf(context).toString();
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    return FutureBuilder<void>(
      future: TraleFirstDayExtension.loadLocalizedNames(locale),
      builder: (BuildContext context, _) => MenuListTile<TraleFirstDay>(
        title: context.l10n.qp_firstDayOfWeek,
        value: notifier.firstDay,
        values: TraleFirstDay.values,
        nameOf: (TraleFirstDay day) => day == TraleFirstDay.Default
            ? context.l10n.defaultFormat
            : TraleFirstDayExtension.getLocalizedName(day, locale),
        onSelected: (TraleFirstDay day) => notifier.firstDay = day,
      ),
    );
  }
}
