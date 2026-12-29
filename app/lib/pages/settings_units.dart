import 'package:flutter_auto_size_text/flutter_auto_size_text.dart';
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

/// Settings page for the units and the date format.
class UnitsSettingsPage extends StatelessWidget {
  /// Constructor.
  const UnitsSettingsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SliverAppBarSnap(
      title: context.l10n.unitsAndDates,
      sliverlist: <Widget>[
        QPWidgetGroup(
          title: context.l10n.unitTitle,
          children: const <Widget>[
            UnitsListTile(),
            UnitPrecisionListTile(),
            HeightUnitListTile(),
          ],
        ),
        QPWidgetGroup(
          title: context.l10n.dateSettings,
          children: const <Widget>[FirstDayListTile(), DatePrintListTile()],
        ),
      ],
    ),
  );
}

/// ListTile for changing units settings
class UnitsListTile extends StatelessWidget {
  /// constructor
  const UnitsListTile({super.key});

  @override
  Widget build(BuildContext context) {
    return QPGroupedListTile(
      color: Theme.of(context).colorScheme.surfaceBright,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: QPLayout.padding,
        vertical: QPLayout.padding,
      ),
      title: AutoSizeText(
        context.l10n.unit,
        style: Theme.of(context).textTheme.bodyLarge,
        maxLines: 1,
      ),
      trailing: DropdownMenu<TraleUnit>(
        initialSelection: Provider.of<TraleNotifier>(context).unit,
        label: AutoSizeText(
          context.l10n.unit,
          style: Theme.of(context).textTheme.bodyLarge,
          maxLines: 1,
        ),
        dropdownMenuEntries: <DropdownMenuEntry<TraleUnit>>[
          for (final TraleUnit unit in TraleUnit.values)
            DropdownMenuEntry<TraleUnit>(value: unit, label: unit.name),
        ],
        onSelected: (TraleUnit? newUnit) async {
          if (newUnit != null) {
            Provider.of<TraleNotifier>(context, listen: false).unit = newUnit;
          }
        },
      ),
    );
  }
}

/// ListTile for changing the precision of weights
class UnitPrecisionListTile extends StatelessWidget {
  /// constructor
  const UnitPrecisionListTile({super.key});

  @override
  Widget build(BuildContext context) {
    return QPGroupedListTile(
      color: Theme.of(context).colorScheme.surfaceBright,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: QPLayout.padding,
        vertical: QPLayout.padding,
      ),
      title: AutoSizeText(
        context.l10n.precision.inCaps,
        style: Theme.of(context).textTheme.bodyLarge,
        maxLines: 1,
      ),
      trailing: DropdownMenu<TraleUnitPrecision>(
        initialSelection: Provider.of<TraleNotifier>(context).unitPrecision,
        label: AutoSizeText(
          context.l10n.precision,
          style: Theme.of(context).textTheme.bodyLarge,
          maxLines: 1,
        ),
        dropdownMenuEntries: <DropdownMenuEntry<TraleUnitPrecision>>[
          for (final TraleUnitPrecision precision in TraleUnitPrecision.values)
            DropdownMenuEntry<TraleUnitPrecision>(
              value: precision,
              label: precision.settingsName ?? context.l10n.defaultFormat,
            ),
        ],
        onSelected: (TraleUnitPrecision? newPrecision) async {
          if (newPrecision != null) {
            Provider.of<TraleNotifier>(context, listen: false).unitPrecision =
                newPrecision;
          }
        },
      ),
    );
  }
}

/// ListTile for changing the first day of the week
class FirstDayListTile extends StatelessWidget {
  /// constructor
  const FirstDayListTile({super.key});

  @override
  Widget build(BuildContext context) {
    final String locale = Localizations.localeOf(context).toString();
    final TraleNotifier traleNotifier = Provider.of<TraleNotifier>(context);
    return FutureBuilder<void>(
      future: TraleFirstDayExtension.loadLocalizedNames(locale),
      builder: (BuildContext context, AsyncSnapshot<void> snapshot) {
        return QPGroupedListTile(
          color: Theme.of(context).colorScheme.surfaceBright,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: QPLayout.padding,
            vertical: QPLayout.padding,
          ),
          title: AutoSizeText(
            context.l10n.firstDay,
            style: Theme.of(context).textTheme.bodyLarge,
            maxLines: 1,
          ),
          trailing: DropdownMenu<TraleFirstDay>(
            initialSelection: traleNotifier.firstDay,
            label: AutoSizeText(
              context.l10n.firstDay,
              style: Theme.of(context).textTheme.bodyLarge,
              maxLines: 1,
            ),
            dropdownMenuEntries: <DropdownMenuEntry<TraleFirstDay>>[
              for (final TraleFirstDay firstDay in TraleFirstDay.values)
                DropdownMenuEntry<TraleFirstDay>(
                  value: firstDay,
                  label: firstDay == TraleFirstDay.Default
                      ? context.l10n.defaultFormat
                      : TraleFirstDayExtension.getLocalizedName(
                          firstDay,
                          locale,
                        ),
                ),
            ],
            onSelected: (TraleFirstDay? newFirstDay) async {
              if (newFirstDay != null) {
                traleNotifier.firstDay = newFirstDay;
              }
            },
          ),
        );
      },
    );
  }
}

/// ListTile for changing the date format
class DatePrintListTile extends StatelessWidget {
  /// constructor
  const DatePrintListTile({super.key});

  @override
  Widget build(BuildContext context) {
    // Fetch the current date print format from the provider
    final TraleNotifier traleNotifier = Provider.of<TraleNotifier>(context);

    return QPGroupedListTile(
      color: Theme.of(context).colorScheme.surfaceBright,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: QPLayout.padding,
        vertical: QPLayout.padding,
      ),
      title: AutoSizeText(
        context.l10n.format,
        style: Theme.of(context).textTheme.bodyLarge,
        maxLines: 1,
      ),
      trailing: DropdownMenu<TraleDatePrintFormat>(
        initialSelection: Provider.of<TraleNotifier>(context).datePrintFormat,
        label: AutoSizeText(
          context.l10n.format,
          style: Theme.of(context).textTheme.bodyLarge,
          maxLines: 1,
        ),
        dropdownMenuEntries: <DropdownMenuEntry<TraleDatePrintFormat>>[
          for (final TraleDatePrintFormat datePrintFormat
              in TraleDatePrintFormat.values)
            DropdownMenuEntry<TraleDatePrintFormat>(
              value: datePrintFormat,
              label: datePrintFormat.pattern ?? context.l10n.defaultFormat,
            ),
        ],
        onSelected: (TraleDatePrintFormat? newDatePrintFormat) async {
          if (newDatePrintFormat != null) {
            traleNotifier.datePrintFormat = newDatePrintFormat;
          }
        },
      ),
    );
  }
}

/// ListTile for changing height unit settings
class HeightUnitListTile extends StatelessWidget {
  /// constructor
  const HeightUnitListTile({super.key});

  @override
  Widget build(BuildContext context) {
    return QPGroupedListTile(
      color: Theme.of(context).colorScheme.surfaceBright,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: QPLayout.padding,
        vertical: QPLayout.padding,
      ),
      title: AutoSizeText(
        context.l10n.heightUnit,
        style: Theme.of(context).textTheme.bodyLarge,
        maxLines: 1,
      ),
      trailing: DropdownMenu<TraleUnitHeight>(
        initialSelection: Provider.of<TraleNotifier>(context).heightUnit,
        label: AutoSizeText(
          context.l10n.heightUnit,
          style: Theme.of(context).textTheme.bodyLarge,
          maxLines: 1,
        ),
        dropdownMenuEntries: <DropdownMenuEntry<TraleUnitHeight>>[
          for (final TraleUnitHeight heightUnit in TraleUnitHeight.values)
            DropdownMenuEntry<TraleUnitHeight>(
              value: heightUnit,
              label: heightUnit.label,
            ),
        ],
        onSelected: (TraleUnitHeight? newHeightUnit) async {
          if (newHeightUnit != null) {
            Provider.of<TraleNotifier>(context, listen: false).heightUnit =
                newHeightUnit;
          }
        },
      ),
    );
  }
}
