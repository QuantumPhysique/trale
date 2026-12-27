import 'package:flutter_auto_size_text/flutter_auto_size_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/first_day.dart';
import 'package:trale/core/interpolation.dart';
import 'package:trale/core/interpolation_preview.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/print_format.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/unit_precision.dart';
import 'package:trale/core/units.dart';
import 'package:trale/widget/custom_scroll_view_snapping.dart';
import 'package:trale/widget/linechart.dart';
import 'package:trale/widget/user_dialog.dart';

/// Share of the screen's height the preview of the chart takes.
const double _previewHeight = 0.25;

/// Settings personalization page.
class PersonalizationSettingsPage extends StatefulWidget {
  /// Constructor.
  const PersonalizationSettingsPage({super.key});

  @override
  State<PersonalizationSettingsPage> createState() =>
      _PersonalizationSettingsPageState();
}

class _PersonalizationSettingsPageState
    extends State<PersonalizationSettingsPage> {
  /// Whether to show the user's own data instead of fake preview data.
  bool _showUserData = false;

  late final Stream<List<Measurement>> _measurementStream;

  @override
  void initState() {
    super.initState();
    _measurementStream = MeasurementDatabase().streamController.stream;
  }

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(
      context,
      listen: false,
    );
    final TraleNotifier watched = Provider.of<TraleNotifier>(context);
    final bool physiological = watched.physiologicalModel;
    final bool autoStrength = physiological && watched.autoStrength;
    final bool scientific = watched.scientificChartAvailable;
    final ThemeData theme = Theme.of(context);
    // Not greyed out with its tile, as it says why the tile is.
    final TextStyle? reasonStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    final Widget sliderTile = Container(
      padding: const EdgeInsets.fromLTRB(
        QPLayout.padding,
        QPLayout.smallPadding,
        QPLayout.padding,
        QPLayout.smallPadding,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.l10n.strength.inCaps,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: autoStrength ? theme.disabledColor : null,
                  ),
                  maxLines: 1,
                ),
                if (autoStrength)
                  Text(context.l10n.strengthIsAutomatic, style: reasonStyle),
              ],
            ),
          ),
          Slider(
            value: Provider.of<TraleNotifier>(
              context,
            ).interpolStrength.idx.toDouble(),
            divisions: InterpolStrength.values.length - 1,
            min: 0.0,
            max: InterpolStrength.values.length.toDouble() - 1,
            label: Provider.of<TraleNotifier>(
              context,
            ).interpolStrength.nameLong(context),
            onChanged: autoStrength
                ? null
                : (double newStrength) {
                    notifier.interpolStrength =
                        InterpolStrength.values[newStrength.toInt()];
                  },
          ),
        ],
      ),
    );

    final bool hasEnoughData = MeasurementDatabase().measurements.length > 3;
    final bool useUserData = _showUserData && hasEnoughData;

    final List<Widget> sliverlist = <Widget>[
      QPWidgetGroup(
        title: context.l10n.interpolation,
        children: <Widget>[
          QPGroupedWidget(
            color: Theme.of(context).colorScheme.surfaceBright,
            // A new strength is computed in the background, after the page
            // was rebuilt for it; the stream fires once the curve is ready.
            child: StreamBuilder<List<Measurement>>(
              stream: _measurementStream,
              builder: (BuildContext context, _) => SizedBox(
                height: MediaQuery.sizeOf(context).height * _previewHeight,
                child: CustomLineChart(
                  loadedFirst: false,
                  ip: useUserData
                      ? MeasurementInterpolation()
                      : PreviewInterpolation(),
                  isPreview: true,
                  backgroundColor: Theme.of(context).colorScheme.surfaceBright,
                  chartMargin: EdgeInsets.zero,
                ),
              ),
            ),
          ),
          if (hasEnoughData)
            QPGroupedSwitchListTile(
              color: Theme.of(context).colorScheme.surfaceBright,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: QPLayout.padding,
              ),
              title: Text(
                context.l10n.showUserData.inCaps,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              value: _showUserData,
              onChanged: (bool? value) {
                setState(() {
                  _showUserData = value ?? false;
                });
              },
            ),
          QPGroupedWidget(
            color: Theme.of(context).colorScheme.surfaceBright,
            child: sliderTile,
          ),
          QPGroupedSwitchListTile(
            color: Theme.of(context).colorScheme.surfaceBright,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: QPLayout.padding,
            ),
            title: Text(
              context.l10n.autoStrength.inCaps,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: physiological ? null : theme.disabledColor,
              ),
            ),
            // The phase is known once the curve is computed, which the
            // stream announces.
            subtitle: StreamBuilder<List<Measurement>>(
              stream: _measurementStream,
              builder: (BuildContext context, _) => Text(
                _autoStrengthSubtitle(context, physiological, autoStrength),
                style: physiological ? null : reasonStyle,
              ),
            ),
            value: autoStrength,
            onChanged: physiological
                ? (bool? value) {
                    notifier.autoStrength = value ?? false;
                  }
                : null,
          ),
          QPGroupedSwitchListTile(
            color: Theme.of(context).colorScheme.surfaceBright,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: QPLayout.padding,
            ),
            title: Text(
              context.l10n.physiologicalModel.inCaps,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            subtitle: Text(context.l10n.physiologicalModelSubtitle),
            value: physiological,
            onChanged: (bool? value) {
              notifier.physiologicalModel = value ?? false;
            },
          ),
        ],
      ),
      const SizedBox(height: QPLayout.smallPadding),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: QPLayout.padding),
        child: Text(
          Provider.of<TraleNotifier>(context).physiologicalModel
              ? context.l10n.interpolationExplanationPhysiological(
                  noneInterpol: InterpolStrength.none.nameLong(context),
                )
              : context.l10n.interpolationExplanation(
                  noneInterpol: InterpolStrength.none.nameLong(context),
                ),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
      const SizedBox(height: QPLayout.padding),
      QPWidgetGroup(
        title: context.l10n.chart,
        children: <Widget>[
          QPGroupedSwitchListTile(
            color: Theme.of(context).colorScheme.surfaceBright,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: QPLayout.padding,
            ),
            title: Text(
              context.l10n.chartStripes,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            subtitle: Text(context.l10n.chartStripesSubtitle),
            value: Provider.of<TraleNotifier>(context).chartStripes,
            onChanged: (bool? value) {
              notifier.chartStripes = value ?? false;
            },
          ),
          QPGroupedSwitchListTile(
            color: Theme.of(context).colorScheme.surfaceBright,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: QPLayout.padding,
            ),
            title: Text(
              context.l10n.expressiveShapes.inCaps,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            subtitle: Text(context.l10n.expressiveShapesSubtitle),
            value: Provider.of<TraleNotifier>(context).expressiveShapes,
            onChanged: (bool? value) {
              notifier.expressiveShapes = value ?? false;
            },
          ),
          QPGroupedSwitchListTile(
            color: Theme.of(context).colorScheme.surfaceBright,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: QPLayout.padding,
            ),
            title: Text(
              context.l10n.scientificChart,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scientific ? null : theme.disabledColor,
              ),
            ),
            subtitle: Text(
              _scientificChartSubtitle(context, physiological, scientific),
              style: scientific ? null : reasonStyle,
            ),
            value: scientific && watched.scientificChart,
            onChanged: scientific
                ? (bool? value) {
                    notifier.scientificChart = value ?? false;
                  }
                : null,
          ),
        ],
      ),
      const SizedBox(height: QPLayout.padding),
      Consumer<TraleNotifier>(
        builder: (BuildContext context, TraleNotifier notifier, _) {
          final ColorScheme colorScheme = Theme.of(context).colorScheme;
          return QPWidgetGroup(
            title: context.l10n.statsSourceTitle,
            children: <Widget>[
              RadioGroup<bool>(
                groupValue: notifier.statsUseInterpolation,
                onChanged: (bool? value) {
                  if (value != null) {
                    notifier.statsUseInterpolation = value;
                  }
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    QPGroupedRadioListTile<bool>(
                      color: notifier.statsUseInterpolation
                          ? colorScheme.primaryContainer
                          : colorScheme.surfaceBright,
                      shape: notifier.statsUseInterpolation
                          ? const StadiumBorder()
                          : null,
                      value: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: QPLayout.padding,
                      ),
                      title: Text(
                        context.l10n.interpolation.inCaps,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                    QPGroupedRadioListTile<bool>(
                      color: !notifier.statsUseInterpolation
                          ? colorScheme.primaryContainer
                          : colorScheme.surfaceBright,
                      shape: !notifier.statsUseInterpolation
                          ? const StadiumBorder()
                          : null,
                      value: false,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: QPLayout.padding,
                      ),
                      title: Text(
                        context.l10n.measurements.inCaps,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      const SizedBox(height: QPLayout.smallPadding),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: QPLayout.padding),
        child: Text(
          context.l10n.statsSourceExplanation,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
      const SizedBox(height: QPLayout.padding),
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
      UserDetailsGroup(
        title: context.l10n.user,
        notifier: notifier,
        onRefresh: () => setState(() {}),
      ),
      TargetWeightGroup(
        title: context.l10n.targetWeight,
        notifier: notifier,
        onRefresh: () => setState(() {}),
      ),
    ];

    return Scaffold(
      body: SliverAppBarSnap(
        title: context.l10n.personalization,
        sliverlist: sliverlist,
      ),
    );
  }

  /// What the scientific chart shows and, while it is not [available], why.
  String _scientificChartSubtitle(
    BuildContext context,
    bool physiological,
    bool available,
  ) {
    if (available) {
      return context.l10n.scientificChartSubtitle;
    }
    final String reason = physiological
        ? context.l10n.needsSmoothing
        : context.l10n.needsPhysiologicalModel;
    return '${context.l10n.scientificChartSubtitle}\n$reason';
  }

  /// What the automatic strength does and, without the physiological model,
  /// that it needs it, or, while it is on, whether the trend follows a change
  /// or holds, and since when.
  String _autoStrengthSubtitle(
    BuildContext context,
    bool physiological,
    bool autoStrength,
  ) {
    if (!physiological) {
      return '${context.l10n.autoStrengthSubtitle}\n'
          '${context.l10n.needsPhysiologicalModel}';
    }
    final ChangePhase? phase = autoStrength
        ? MeasurementInterpolation().changePhase
        : null;
    if (phase == null) {
      return context.l10n.autoStrengthSubtitle;
    }
    final String since = Provider.of<TraleNotifier>(
      context,
      listen: false,
    ).dateFormat(context).format(phase.since);
    final String state = phase.following
        ? context.l10n.autoStrengthFollowing(date: since)
        : context.l10n.autoStrengthCalm(date: since);
    return '${context.l10n.autoStrengthSubtitle}\n$state';
  }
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

/// ListTile for changing units settings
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

/// Generic dropdown settings widget.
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
                  label: TraleFirstDayExtension.getLocalizedName(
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

/// Settings tile widget.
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
