import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/interpolation.dart';
import 'package:trale/core/interpolation_preview.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/widget/custom_scroll_view_snapping.dart';
import 'package:trale/widget/linechart.dart';

/// Share of the screen's height the preview of the chart takes.
const double _previewHeight = 0.25;

/// Settings page for the trend and the chart, which stays in the app bar.
class ChartSettingsPage extends StatefulWidget {
  /// Constructor.
  const ChartSettingsPage({super.key});

  @override
  State<ChartSettingsPage> createState() => _ChartSettingsPageState();
}

class _ChartSettingsPageState extends State<ChartSettingsPage> {
  /// Whether to show the user's own data instead of fake preview data.
  bool _showUserData = false;

  @override
  Widget build(BuildContext context) {
    final bool hasEnoughData = MeasurementDatabase().measurements.length > 3;
    return Scaffold(
      body: SliverAppBarSnap(
        title: context.l10n.trendAndChart,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(
            MediaQuery.sizeOf(context).height * _previewHeight,
          ),
          child: _ChartPreview(showUserData: _showUserData && hasEnoughData),
        ),
        sliverlist: <Widget>[
          if (hasEnoughData)
            QPWidgetGroup(
              padding: EdgeInsets.zero,
              children: <Widget>[
                _SwitchTile(
                  title: context.l10n.showUserData.inCaps,
                  value: _showUserData,
                  onChanged: (bool value) =>
                      setState(() => _showUserData = value),
                ),
              ],
            ),
          const _InterpolationGroup(),
          const _StatsBasisGroup(),
          const _ChartGroup(),
        ],
      ),
    );
  }
}

/// The chart drawn with the current settings, from the user's own data or a
/// sample.
class _ChartPreview extends StatelessWidget {
  const _ChartPreview({required this.showUserData});

  final bool showUserData;

  @override
  Widget build(BuildContext context) {
    // Its settings reach the chart only through a rebuild.
    Provider.of<TraleNotifier>(context);
    final Color color = Theme.of(context).colorScheme.surfaceBright;
    return QPGroupedWidget(
      color: color,
      shape: QPLayout.borderShape,
      // A new strength is computed in the background, after the page was
      // rebuilt for it; the stream fires once the curve is ready.
      child: StreamBuilder<List<Measurement>>(
        stream: MeasurementDatabase().streamController.stream,
        builder: (BuildContext context, _) => CustomLineChart(
          loadedFirst: false,
          ip: showUserData
              ? MeasurementInterpolation()
              : PreviewInterpolation(),
          isPreview: true,
          backgroundColor: color,
          chartMargin: EdgeInsets.zero,
        ),
      ),
    );
  }
}

/// Settings of the curve drawn through the measurements.
class _InterpolationGroup extends StatelessWidget {
  const _InterpolationGroup();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final bool physiological = notifier.physiologicalModel;
    final bool autoStrength = physiological && notifier.autoStrength;
    final String none = InterpolStrength.none.nameLong(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        QPWidgetGroup(
          title: l10n.interpolation,
          children: <Widget>[
            QPGroupedWidget(
              color: Theme.of(context).colorScheme.surfaceBright,
              child: _StrengthSlider(automatic: autoStrength),
            ),
            // The phase is known once the curve is computed, which the
            // stream announces.
            StreamBuilder<List<Measurement>>(
              stream: MeasurementDatabase().streamController.stream,
              builder: (BuildContext context, _) => _SwitchTile(
                title: l10n.autoStrength.inCaps,
                subtitle: _autoStrengthSubtitle(
                  context,
                  physiological,
                  autoStrength,
                ),
                value: autoStrength,
                onChanged: physiological
                    ? (bool value) => notifier.autoStrength = value
                    : null,
              ),
            ),
            _SwitchTile(
              title: l10n.physiologicalModel.inCaps,
              subtitle: l10n.physiologicalModelSubtitle,
              value: physiological,
              onChanged: (bool value) => notifier.physiologicalModel = value,
            ),
          ],
        ),
        _Explanation(
          physiological
              ? l10n.interpolationExplanationPhysiological(noneInterpol: none)
              : l10n.interpolationExplanation(noneInterpol: none),
        ),
      ],
    );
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

/// Slider for the strength of the interpolation, off while it is [automatic].
class _StrengthSlider extends StatelessWidget {
  const _StrengthSlider({required this.automatic});

  final bool automatic;

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QPLayout.padding,
        vertical: QPLayout.smallPadding,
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
                    color: automatic ? theme.disabledColor : null,
                  ),
                  maxLines: 1,
                ),
                Text(
                  automatic
                      ? context.l10n.strengthIsAutomatic
                      : notifier.interpolStrength.nameLong(context).inCaps,
                  style: automatic
                      ? _reasonStyle(theme)
                      : theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                ),
              ],
            ),
          ),
          Slider(
            value: notifier.interpolStrength.idx.toDouble(),
            divisions: InterpolStrength.values.length - 1,
            min: 0.0,
            max: InterpolStrength.values.length.toDouble() - 1,
            label: notifier.interpolStrength.nameLong(context),
            semanticFormatterCallback: (double strength) =>
                InterpolStrength.values[strength.round()].nameLong(context),
            onChanged: automatic
                ? null
                : (double newStrength) => notifier.interpolStrength =
                      InterpolStrength.values[newStrength.toInt()],
          ),
        ],
      ),
    );
  }
}

/// Choice between the curve and the measurements as source of the statistics.
class _StatsBasisGroup extends StatelessWidget {
  const _StatsBasisGroup();

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        QPWidgetGroup(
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
                  _StatsBasisTile(
                    title: context.l10n.smoothedValues.inCaps,
                    value: true,
                    selected: notifier.statsUseInterpolation,
                  ),
                  _StatsBasisTile(
                    title: context.l10n.measurements.inCaps,
                    value: false,
                    selected: !notifier.statsUseInterpolation,
                  ),
                ],
              ),
            ),
          ],
        ),
        _Explanation(context.l10n.statsSourceExplanation),
      ],
    );
  }
}

/// One source of the statistics in a [_StatsBasisGroup].
class _StatsBasisTile extends StatelessWidget {
  const _StatsBasisTile({
    required this.title,
    required this.value,
    required this.selected,
  });

  final String title;
  final bool value;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return QPGroupedRadioListTile<bool>(
      color: selected
          ? colorScheme.primaryContainer
          : colorScheme.surfaceBright,
      shape: selected ? const StadiumBorder() : null,
      value: value,
      contentPadding: const EdgeInsets.symmetric(horizontal: QPLayout.padding),
      title: Text(title, style: Theme.of(context).textTheme.bodyLarge),
    );
  }
}

/// Settings of the look of the chart.
class _ChartGroup extends StatelessWidget {
  const _ChartGroup();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final bool animated = notifier.animatedMeasurements;
    final bool scientific = notifier.scientificChartAvailable;
    return QPWidgetGroup(
      title: l10n.chart,
      children: <Widget>[
        _SwitchTile(
          title: l10n.chartStripes,
          subtitle: l10n.chartStripesSubtitle,
          value: notifier.chartStripes,
          onChanged: (bool value) => notifier.chartStripes = value,
        ),
        _SwitchTile(
          title: l10n.animatedMeasurements.inCaps,
          subtitle: l10n.animatedMeasurementsSubtitle,
          value: animated,
          onChanged: (bool value) => notifier.animatedMeasurements = value,
        ),
        _SwitchTile(
          title: l10n.expressiveShapes,
          subtitle: animated
              ? l10n.expressiveShapesSubtitle
              : '${l10n.expressiveShapesSubtitle}\n'
                    '${l10n.needsAnimatedMeasurements}',
          value: animated && notifier.expressiveShapes,
          onChanged: animated
              ? (bool value) => notifier.expressiveShapes = value
              : null,
        ),
        _SwitchTile(
          title: l10n.scientificChart,
          subtitle: _scientificChartSubtitle(
            context,
            notifier.physiologicalModel,
            scientific,
          ),
          value: scientific && notifier.scientificChart,
          onChanged: scientific
              ? (bool value) => notifier.scientificChart = value
              : null,
        ),
      ],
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
}

/// Style of the reason why a setting is greyed out, which stays readable.
TextStyle? _reasonStyle(ThemeData theme) => theme.textTheme.bodyMedium
    ?.copyWith(color: theme.colorScheme.onSurfaceVariant);

/// Switch of the page, greyed out without [onChanged].
class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool enabled = onChanged != null;
    return QPGroupedSwitchListTile(
      color: theme.colorScheme.surfaceBright,
      contentPadding: const EdgeInsets.symmetric(horizontal: QPLayout.padding),
      title: Text(
        title,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: enabled ? null : theme.disabledColor,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, style: enabled ? null : _reasonStyle(theme)),
      value: value,
      onChanged: enabled ? (bool? value) => onChanged!(value ?? false) : null,
    );
  }
}

/// Text below a group, explaining its settings.
class _Explanation extends StatelessWidget {
  const _Explanation(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      QPLayout.padding,
      QPLayout.smallPadding,
      QPLayout.padding,
      QPLayout.padding,
    ),
    child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
  );
}
