part of '../linechart.dart';

/// Custom line chart widget for trale.
class CustomLineChart extends StatefulWidget {
  /// Constructor.
  const CustomLineChart({
    required this.loadedFirst,
    required this.ip,
    this.isPreview = false,
    this.relativeHeight = 0.33,
    this.axisLabelColor,
    this.interpolationLineColor,
    this.interpolationBelowAreaColor,
    this.measurementLineColor,
    this.measurementDotStrokeColor,
    this.targetWeightLineColor,
    this.targetWeightLabelTextColor,
    this.targetWeightLabelBackgroundColor,
    this.targetRangeColor,
    this.backgroundColor,
    this.chartPadding,
    this.chartMargin,
    super.key,
  });

  /// Whether data was loaded initially.
  final bool loadedFirst;

  /// Whether chart is in preview mode.
  final bool isPreview;

  /// Measurement interpolation data.
  final MeasurementInterpolationBaseclass ip;

  /// Relative height of the chart.
  final double relativeHeight;

  /// Axis label color.
  final Color? axisLabelColor;

  /// Interpolation line color.
  final Color? interpolationLineColor;

  /// Area color below interpolation.
  final Color? interpolationBelowAreaColor;

  /// Measurement line color.
  final Color? measurementLineColor;

  /// Measurement dot stroke color.
  final Color? measurementDotStrokeColor;

  /// Target weight line color.
  final Color? targetWeightLineColor;

  /// Target weight label text color.
  final Color? targetWeightLabelTextColor;

  /// Target weight label background color.
  final Color? targetWeightLabelBackgroundColor;

  /// Maintain range band color.
  final Color? targetRangeColor;

  /// Chart background color.
  final Color? backgroundColor;

  /// Custom padding inside the chart card. Defaults to
  /// `EdgeInsets.fromLTRB(margin, 2*margin, margin, margin)`.
  final EdgeInsetsGeometry? chartPadding;

  /// Custom margin around the chart card. Defaults to
  /// `EdgeInsets.symmetric(horizontal: padding)`.
  final EdgeInsetsGeometry? chartMargin;

  @override
  State<CustomLineChart> createState() => _CustomLineChartState();
}

/// Fewest characters a shortened note label at the top of the chart shows;
/// with less room before the next note, the label is left out.
const int _minNoteLabelLength = 10;

/// The first [length] characters of [note], with an ellipsis if cut.
String _truncateNote(String note, int length) =>
    note.characters.length > length ? '${note.characters.take(length)}…' : note;

class _CustomLineChartState extends State<CustomLineChart>
    with SingleTickerProviderStateMixin {
  // Animation targets (where the viewport will end up).
  late double minX;
  late double maxX;

  // Current animated viewport values – driven by [_viewAnim].
  // Both the LineChart viewport and the tooltip centre are derived from these,
  // so they are always in perfect sync with zero double-animation.
  late double _curMinX;
  late double _curMaxX;
  double _fromMinX = 0;
  double _fromMaxX = 0;

  bool _showTooltip = false;
  Timer? _tooltipTimer;

  late AnimationController _viewAnim;

  void _onViewAnimTick() {
    final double t = Curves.easeOut.transform(_viewAnim.value);
    setState(() {
      _curMinX = _fromMinX + (minX - _fromMinX) * t;
      _curMaxX = _fromMaxX + (maxX - _fromMaxX) * t;
    });
  }

  /// Animate the viewport from the current visual position to [newMinX]/[newMaxX].
  void _animateTo(double newMinX, double newMaxX) {
    _viewAnim.stop();
    _fromMinX = _curMinX;
    _fromMaxX = _curMaxX;
    minX = newMinX;
    maxX = newMaxX;
    _viewAnim.forward(from: 0.0);
  }

  /// Snap the viewport instantly to [newMinX]/[newMaxX] (no animation).
  void _snapTo(double newMinX, double newMaxX) {
    _viewAnim.stop();
    minX = newMinX;
    maxX = newMaxX;
    _curMinX = newMinX;
    _curMaxX = newMaxX;
    _fromMinX = newMinX;
    _fromMaxX = newMaxX;
  }

  ({double minX, double maxX}) _resolveViewport(Preferences prefs) {
    // The zoom window is derived from the user's measurements, so a chart of
    // them follows it, even as a preview. Only sample data is shown in full.
    if (widget.ip is! MeasurementInterpolation) {
      final ml.Vector times = widget.ip.times;
      if (times.isNotEmpty) {
        return (minX: times.first, maxX: times.last);
      }
    }

    final double newMinX = prefs.zoomLevel.minX;
    final double newMaxX = prefs.zoomLevel.maxX;
    if (newMinX <= newMaxX) {
      return (minX: newMinX, maxX: newMaxX);
    }

    final double now = DateTime.now().millisecondsSinceEpoch.toDouble();
    return (minX: now, maxX: now);
  }

  @override
  void dispose() {
    _tooltipTimer?.cancel();
    _viewAnim.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final Preferences prefs = Preferences();
    final ({double minX, double maxX}) viewport = _resolveViewport(prefs);
    final double initMinX = viewport.minX;
    final double initMaxX = viewport.maxX;
    minX = initMinX;
    maxX = initMaxX;
    _curMinX = initMinX;
    _curMaxX = initMaxX;
    _fromMinX = initMinX;
    _fromMaxX = initMaxX;
    _viewAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..addListener(_onViewAnimTick);
  }

  @override
  void didUpdateWidget(covariant CustomLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPreview != widget.isPreview || oldWidget.ip != widget.ip) {
      final Preferences prefs = Preferences();
      final ({double minX, double maxX}) viewport = _resolveViewport(prefs);
      final double newMinX = viewport.minX;
      final double newMaxX = viewport.maxX;
      _snapTo(newMinX, newMaxX);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final MeasurementInterpolationBaseclass ip = widget.ip;

    // load times
    final ({ml.Vector times, ml.Vector measurements}) msData = ip.measured();
    final ml.Vector msTimes = msData.times;
    final ml.Vector interpolTimes = ip.times;

    // scale to unit
    // A unit change fires no measurement stream, so the chart listens itself.
    final double unitScaling = context.select<TraleNotifier, double>(
      (TraleNotifier notifier) => notifier.unit.scaling,
    );

    final ml.Vector ms = widget.loadedFirst
        ? ml.Vector.filled(
            msData.measurements.length,
            msData.measurements.mean(),
          )
        : msData.measurements;
    final ml.Vector interpol = widget.loadedFirst
        ? ml.Vector.filled(ip.weights.length, ip.weights.mean())
        : ip.weights;

    final TextStyle labelTextStyle = theme.textTheme.monospace.bodySmall!.apply(
      color: widget.axisLabelColor ?? colorScheme.onSurface,
    );
    final Size textSize = sizeOfText(
      text: '1234',
      context: context,
      style: labelTextStyle,
    );
    const double margin = QPLayout.padding;

    List<FlSpot> vectorsToFlSpot(ml.Vector times, ml.Vector weights) {
      return <FlSpot>[
        for (int idx = 0; idx < times.length; idx++)
          FlSpot(times[idx], weights[idx] / unitScaling),
      ];
    }

    final TraleNotifier notifier = Provider.of<TraleNotifier>(
      context,
      listen: false,
    );
    final double? targetWeight = notifier.effectiveTargetWeight;
    final TargetRange? maintainRange =
        notifier.weightGoal == WeightGoal.maintain
        ? notifier.effectiveTargetRange
        : null;
    final DateTime? targetWeightDate = notifier.effectiveTargetWeightDate;
    final DateTime? effectiveSetDate = notifier.targetWeightEnabled
        ? notifier.userTargetWeightSetDate
        : null;
    final double? effectiveSetWeight = notifier.targetWeightEnabled
        ? notifier.userTargetWeightSetWeight
        : null;

    final Color interpolationLineColor =
        widget.interpolationLineColor ?? Colors.transparent;
    final Color interpolationBelowAreaColor =
        widget.interpolationBelowAreaColor ?? colorScheme.secondaryContainer;
    final Color measurementLineColor =
        widget.measurementLineColor ?? colorScheme.primary;
    final Color measurementDotStrokeColor =
        widget.measurementDotStrokeColor ?? Colors.transparent;
    final Color targetWeightLineColor =
        widget.targetWeightLineColor ?? colorScheme.tertiary;
    final Color targetWeightLabelTextColor =
        widget.targetWeightLabelTextColor ?? colorScheme.onSurface;
    final Color targetWeightLabelBackgroundColor =
        widget.targetWeightLabelBackgroundColor ??
        colorScheme.surfaceContainerLow;
    final Color targetRangeColor =
        widget.targetRangeColor ?? colorScheme.surfaceContainerHigh;
    final Color tooltipLineColor = colorScheme.tertiary;
    final Color noteLineColor = colorScheme.outline;

    final List<FlSpot> measurements = vectorsToFlSpot(msTimes, ms);
    final List<FlSpot> measurementsInterpol = vectorsToFlSpot(
      interpolTimes,
      interpol,
    );

    DateTime dayOf(double time) {
      final DateTime date = DateTime.fromMillisecondsSinceEpoch(time.toInt());
      return DateTime(date.year, date.month, date.day);
    }

    final Map<DateTime, double> measuredByDay = <DateTime, double>{
      for (final FlSpot spot in measurements)
        dayOf(spot.x): spot.y * unitScaling,
    };
    // Oldest first, so that the latest note of a day wins.
    final Map<DateTime, String> noteByDay = <DateTime, String>{
      for (final Measurement m in ip.db.measurements.reversed)
        if (m.note case final String note)
          DateTime(m.date.year, m.date.month, m.date.day): note,
    };
    final List<({double x, String note})> notes = <({double x, String note})>[
      for (final FlSpot spot in measurements)
        if (noteByDay[dayOf(spot.x)] case final String note)
          (x: spot.x, note: note),
    ];
    // Monospace, so that every character of a note label is this wide.
    final double noteCharWidth = sizeOfText(
      text: ' ',
      context: context,
      style: labelTextStyle,
    ).width;
    const EdgeInsets noteLabelPadding = EdgeInsets.only(
      left: QPLayout.smallPadding / 2,
    );

    final int indexFirst = measurements.lastIndexWhere(
      (FlSpot e) => e.x < _curMinX,
    );
    final int indexLast =
        measurements.indexWhere((FlSpot e) => e.x > _curMaxX) + 1;
    final List<FlSpot> shownData = measurements.sublist(
      indexFirst == -1 ? 0 : indexFirst,
      (indexLast == -1 ||
              indexLast >= measurements.length ||
              indexLast <
                  indexFirst // TODO(pb): this includes -1 ?
                  )
          ? measurements.length
          : indexLast,
    );

    double minY;
    double maxY;
    if (shownData.isEmpty) {
      // take global extrema if shownData is empty.
      minY = measurements.map((FlSpot e) => e.y).toList().reduce(min);
      maxY = measurements.map((FlSpot e) => e.y).toList().reduce(max);
    } else {
      minY = shownData.map((FlSpot e) => e.y).toList().reduce(min);
      maxY = shownData.map((FlSpot e) => e.y).toList().reduce(max);
    }
    // add padding to minY and maxY
    minY -= 0.2 * (maxY - minY);
    maxY += 0.2 * (maxY - minY);
    // ensure that minY and maxY are not to close
    if (maxY - minY < 2) {
      minY = (maxY + minY) / 2 - 1;
      maxY = (maxY + minY) / 2 + 1;
    }

    /// Build the x-tick label widget for a given [time] (ms since epoch).
    /// For January 1st, shows the month name and the year in bold below it.
    Widget time2xtickwidget(double time) {
      final DateTime date = DateTime.fromMillisecondsSinceEpoch(time.toInt());
      final String locale = Localizations.localeOf(context).languageCode;
      final int interval =
          (max<double>(_curMaxX - _curMinX, 1) / (24 * 3600 * 1000) ~/ 6)
              .toInt();
      if (date.day == 1 && date.month == 1) {
        // January 1st: year on top row, month on bottom row
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            AutoSizeText(
              DateFormat('yyyy', locale).format(date),
              style: labelTextStyle.copyWith(fontWeight: FontWeight.bold),
            ),
            AutoSizeText(
              DateFormat('MMM', locale).format(date),
              style: labelTextStyle,
            ),
          ],
        );
      } else if (date.day == 1) {
        // First of month – align to bottom to match the 'Jan' row position
        if ((interval <= 45) ||
            (interval > 45 && interval < 75 && date.month % 2 == 1) ||
            (interval >= 75 && interval < 120 && date.month % 3 == 1) ||
            (interval >= 120 && date.month % 6 == 1)) {
          return Align(
            alignment: Alignment.bottomCenter,
            child: AutoSizeText(
              DateFormat('MMM', locale).format(date),
              style: labelTextStyle,
            ),
          );
        }
        return const SizedBox.shrink();
      } else if (date.month !=
              date.add(Duration(days: interval ~/ 1.5)).month ||
          (_curMaxX - date.millisecondsSinceEpoch <
              const Duration(days: 1).inMilliseconds)) {
        return const SizedBox.shrink();
      } else if (date.day % interval == 0 && date.day - interval ~/ 1.5 > 0) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: AutoSizeText(date.day.toString(), style: labelTextStyle),
        );
      }
      return const SizedBox.shrink();
    }

    AxisTitles bottomTitles() {
      return AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: textSize.height * 2,
          interval: 24 * 3600 * 1000, // days
          getTitlesWidget: (double time, TitleMeta titleMeta) {
            if (time == titleMeta.min || time == titleMeta.max) {
              return const SizedBox.shrink();
            }
            return time2xtickwidget(time);
          },
        ),
      );
    }

    AxisTitles leftTitles() {
      return AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: textSize.width,
          interval: max<int>((maxY - minY) ~/ 4, 1).toDouble(),
          getTitlesWidget: (double weight, TitleMeta titleMeta) =>
              AutoSizeText(weight.toStringAsFixed(0), style: labelTextStyle),
        ),
      );
    }

    Widget lineChart(
      double minX,
      double maxX,
      double minY,
      double maxY,
      double width,
    ) {
      // centerX is derived directly from the animated viewport values, so
      // the tooltip spot is always in sync with the visible chart centre.
      int centerInterpolIdx = 0;
      if (measurementsInterpol.isNotEmpty) {
        final double centerX = (minX + maxX) / 2;
        double minDist = double.infinity;
        for (int i = 0; i < measurementsInterpol.length; i++) {
          final double dist = (measurementsInterpol[i].x - centerX).abs();
          if (dist < minDist) {
            minDist = dist;
            centerInterpolIdx = i;
          }
        }
      }

      // Dot radius – same formula used for measurement dots.
      final double dotRadius =
          max<double>(5 - (maxX - minX) / (90 * 24 * 3600 * 1000), 1.0) + 0.4;

      final double pixelsPerMs = (width - textSize.width) / (maxX - minX);

      /// Note at [index], cut to end before the line of the next one, or null
      /// if not even a shortened note fits.
      String? noteLabel(int index) {
        final String note = notes[index].note;
        if (index + 1 == notes.length) {
          return note;
        }
        final int fitting =
            ((notes[index + 1].x - notes[index].x) * pixelsPerMs -
                2 * noteLabelPadding.left) ~/
            noteCharWidth;
        if (note.characters.length <= fitting) {
          return note;
        }
        // One character's room is left for the ellipsis.
        return fitting - 1 >= _minNoteLabelLength
            ? _truncateNote(note, fitting - 1)
            : null;
      }

      final List<String?> noteLabels = <String?>[
        for (int i = 0; i < notes.length; i++) noteLabel(i),
      ];

      // Drawn before the estimation, whose area hides their lower part.
      final List<LineChartBarData> noteLines = <LineChartBarData>[
        if (!widget.isPreview)
          for (final ({double x, String note}) note in notes)
            LineChartBarData(
              spots: <FlSpot>[
                FlSpot(note.x, minY.floorToDouble()),
                FlSpot(note.x, maxY.ceilToDouble()),
              ],
              color: noteLineColor,
              barWidth: 1,
              dotData: const FlDotData(show: false),
            ),
      ];

      // Build the interpolation bar once so we can reference it in both
      // lineBarsData and showingTooltipIndicators.
      final LineChartBarData interpolBarData = LineChartBarData(
        spots: measurementsInterpol,
        showingIndicators:
            (!widget.isPreview &&
                _showTooltip &&
                measurementsInterpol.isNotEmpty)
            ? <int>[centerInterpolIdx]
            : <int>[],
        isCurved: true,
        color: interpolationLineColor,
        barWidth: 3,
        isStrokeCapRound: true,
        dotData: const FlDotData(show: false),
        belowBarData: BarAreaData(
          show: true,
          color: interpolationBelowAreaColor,
        ),
      );

      // fl_chart paints range annotations before it clips to the plot area,
      // so the band has to be cut to the visible y-range here.
      final double bandLower = max(
        (maintainRange?.lower ?? 0) / unitScaling,
        minY.floorToDouble(),
      );
      final double bandUpper = min(
        (maintainRange?.upper ?? 0) / unitScaling,
        maxY.ceilToDouble(),
      );
      final bool showTargetRange =
          maintainRange != null &&
          bandLower < bandUpper &&
          !widget.isPreview &&
          ip.db.measurements.isNotEmpty;

      return LineChart(
        LineChartData(
          minX: minX,
          maxX: maxX,
          minY: minY.floorToDouble(),
          maxY: maxY.ceilToDouble(),
          showingTooltipIndicators:
              (!widget.isPreview &&
                  _showTooltip &&
                  measurementsInterpol.isNotEmpty)
              ? <ShowingTooltipIndicators>[
                  ShowingTooltipIndicators(<LineBarSpot>[
                    LineBarSpot(
                      interpolBarData,
                      noteLines.length,
                      measurementsInterpol[centerInterpolIdx],
                    ),
                  ]),
                ]
              : <ShowingTooltipIndicators>[],
          lineTouchData: widget.isPreview
              ? const LineTouchData(enabled: false)
              : LineTouchData(
                  enabled: false,
                  handleBuiltInTouches: false,
                  getTouchedSpotIndicator:
                      (LineChartBarData barData, List<int> spotIndexes) =>
                          spotIndexes
                              .map(
                                (int index) => TouchedSpotIndicatorData(
                                  FlLine(
                                    color: tooltipLineColor,
                                    strokeWidth: 2,
                                  ),
                                  FlDotData(
                                    getDotPainter:
                                        (
                                          FlSpot spot,
                                          double percent,
                                          LineChartBarData barData,
                                          int index,
                                        ) => FlDotCirclePainter(
                                          radius: dotRadius,
                                          color: tooltipLineColor,
                                          strokeColor: tooltipLineColor,
                                          strokeWidth: 0.2,
                                        ),
                                  ),
                                ),
                              )
                              .toList(),
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => colorScheme.surfaceContainerHigh,
                    fitInsideHorizontally: true,
                    tooltipPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    getTooltipItems: (List<LineBarSpot> touchedSpots) =>
                        touchedSpots.map((LineBarSpot spot) {
                          final DateTime date =
                              DateTime.fromMillisecondsSinceEpoch(
                                spot.x.toInt(),
                              );
                          final DateTime day = dayOf(spot.x);
                          final String? measured = switch (measuredByDay[day]) {
                            final double kg => context.l10n.measuredWeight(
                              weight: notifier.unit.weightToString(
                                kg,
                                notifier.unitPrecision,
                              ),
                            ),
                            null => null,
                          };
                          return LineTooltipItem(
                            notifier.dayFormat(context).format(date),
                            theme.textTheme.bodySmall!.copyWith(
                              color: colorScheme.onSurface,
                            ),
                            textAlign: TextAlign.center,
                            children: <TextSpan>[
                              TextSpan(
                                text:
                                    // ignore: lines_longer_than_80_chars
                                    '\n${notifier.unit.weightToString(spot.y * unitScaling, notifier.unitPrecision)}',
                                style: theme.textTheme.bodySmall!.copyWith(
                                  color: colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (measured != null)
                                TextSpan(text: '\n$measured'),
                            ],
                          );
                        }).toList(),
                  ),
                ),
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          titlesData: FlTitlesData(
            bottomTitles: bottomTitles(),
            leftTitles: leftTitles(),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            show: true,
          ),
          clipData: const FlClipData.all(),
          rangeAnnotations: RangeAnnotations(
            horizontalRangeAnnotations: <HorizontalRangeAnnotation>[
              if (showTargetRange)
                HorizontalRangeAnnotation(
                  y1: bandLower,
                  y2: bandUpper,
                  color: targetRangeColor,
                ),
            ],
          ),
          extraLinesData: ExtraLinesData(
            extraLinesOnTop: true,
            verticalLines: <VerticalLine>[
              if (!widget.isPreview)
                // Only the labels, the lines are drawn behind the estimation.
                for (int i = 0; i < notes.length; i++)
                  VerticalLine(
                    x: notes[i].x,
                    color: Colors.transparent,
                    strokeWidth: 0,
                    label: VerticalLineLabel(
                      show: noteLabels[i] != null,
                      alignment: Alignment.topRight,
                      padding: noteLabelPadding,
                      style: labelTextStyle,
                      labelResolver: (VerticalLine line) => noteLabels[i]!,
                    ),
                  ),
            ],
            horizontalLines: <HorizontalLine>[
              if (targetWeight != null &&
                  !widget.isPreview &&
                  ip.db.measurements.isNotEmpty) ...<HorizontalLine>[
                // Visible dashed line when no target date is set
                if (targetWeightDate == null || effectiveSetWeight == null)
                  HorizontalLine(
                    y: targetWeight / unitScaling,
                    color: targetWeightLineColor,
                    strokeWidth: 2,
                    dashArray: <int>[8, 6],
                    label: HorizontalLineLabel(show: false),
                  ),
                // Label clamped to visible y-range so it never disappears
                HorizontalLine(
                  y: (targetWeight / unitScaling).clamp(
                    minY.floorToDouble(),
                    maxY.ceilToDouble(),
                  ),
                  color: Colors.transparent,
                  strokeWidth: 0,
                  label: HorizontalLineLabel(
                    show: true,
                    alignment: ip.db.measurements.first.weight > targetWeight
                        ? Alignment.bottomRight
                        : Alignment.topRight,
                    padding: const EdgeInsets.symmetric(vertical: 1),
                    style: theme.textTheme.bodySmall!.apply(
                      color: targetWeightLabelTextColor,
                      // Blend the label into the band it sits on.
                      backgroundColor: showTargetRange
                          ? targetRangeColor
                          : targetWeightLabelBackgroundColor,
                    ),
                    labelResolver: (HorizontalLine line) =>
                        ' ${context.l10n.targetWeightShort}',
                  ),
                ),
              ],
            ],
          ),
          lineBarsData: <LineChartBarData>[
            ...noteLines,
            interpolBarData,
            LineChartBarData(
              spots: measurements,
              isCurved: false,
              color: measurementLineColor,
              barWidth: 0,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter:
                    (
                      FlSpot spot,
                      double percent,
                      LineChartBarData barData,
                      int index,
                    ) => FlDotCirclePainter(
                      radius: dotRadius,
                      color: measurementLineColor,
                      strokeColor: measurementDotStrokeColor,
                      strokeWidth: 0.2,
                    ),
              ),
            ),
            // Target weight line segments
            if (targetWeight != null &&
                !widget.isPreview &&
                targetWeightDate != null &&
                effectiveSetDate != null &&
                effectiveSetWeight != null)
              for (final List<FlSpot> segment in _buildTargetWeightSegments(
                setDateMs: effectiveSetDate.millisecondsSinceEpoch.toDouble(),
                setWeight: effectiveSetWeight / unitScaling,
                targetDateMs: targetWeightDate.millisecondsSinceEpoch
                    .toDouble(),
                targetWeight: targetWeight / unitScaling,
                chartMaxX: maxX,
                chartMinX: minX,
              ))
                LineChartBarData(
                  spots: segment,
                  isCurved: false,
                  color: targetWeightLineColor,
                  barWidth: 2,
                  isStrokeCapRound: true,
                  dashArray: <int>[8, 6],
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(show: false),
                  aboveBarData: BarAreaData(show: false),
                ),
          ],
        ),
        duration: Duration.zero,
        curve: Curves.easeOut,
      );
    }

    // void scaleUpdate(ScaleUpdateDetails details) {
    //   if (!widget.isPreview) {
    //     setState(() {
    //       final double scale = (1 - details.horizontalScale) / 50;
    //       if (scale.isNegative) {
    //         if (maxX - minX > 1000 * 3600 * 24 * 7 * 2) {
    //           minX -= (maxX - minX) * scale;
    //           maxX += (maxX - minX) * scale;
    //         }
    //       } else {
    //         if (maxX - minX < 1000 * 3600 * 24 * 7 * 12) {
    //           if (minX - (maxX - minX) * scale > msTimes.first) {
    //             minX -= (maxX - minX) * scale;
    //           }
    //           if (maxX + (maxX - minX) * scale <
    //               DateTime.now().millisecondsSinceEpoch.toDouble()) {
    //             maxX += (maxX - minX) * scale;
    //           }
    //         }
    //       }
    //     });
    //   }
    // }

    void dragUpdate(DragUpdateDetails dragUpdDet) {
      if (!widget.isPreview) {
        _tooltipTimer?.cancel();
        _showTooltip = true;
        final double primDelta =
            (dragUpdDet.primaryDelta ?? 0.0) * (maxX - minX) / 100;
        final double range = maxX - minX;
        final double dataMaxX =
            interpolTimes.last > DateTime.now().millisecondsSinceEpoch
            ? interpolTimes.last
            : DateTime.now().millisecondsSinceEpoch.toDouble();
        // Allow scrolling until the first/last interpolation point is
        // centred in the visible window.
        final double allowedMaxX = dataMaxX + range / 2;
        final double allowedMinX = interpolTimes.first - range / 2;
        final double newMaxX = (maxX - primDelta).clamp(
          allowedMinX + range,
          allowedMaxX,
        );
        _snapTo(newMaxX - range, newMaxX);
        setState(() {});
      }
    }

    void dragEnd(DragEndDetails details) {
      if (!widget.isPreview) {
        final double velocity = details.primaryVelocity ?? 0.0;
        if (velocity.abs() > 50) {
          final double range = maxX - minX;
          final double dataMaxX =
              interpolTimes.last > DateTime.now().millisecondsSinceEpoch
              ? interpolTimes.last
              : DateTime.now().millisecondsSinceEpoch.toDouble();
          final double allowedMaxX = dataMaxX + range / 2;
          final double allowedMinX = interpolTimes.first - range / 2;
          // Convert pixel velocity to chart-coordinate fling distance.
          // Uses the same scale factor as dragUpdate (range / 100 per pixel).
          final double flingDelta = -velocity * (range / 100) * 0.3;
          final double newMaxX = (maxX + flingDelta).clamp(
            allowedMinX + range,
            allowedMaxX,
          );
          _animateTo(newMaxX - range, newMaxX);
        }
        _tooltipTimer?.cancel();
        _tooltipTimer = Timer(const Duration(seconds: 3), () {
          if (mounted) {
            setState(() => _showTooltip = false);
          }
        });
      }
    }

    void doubleTap() {
      if (!widget.isPreview) {
        notifier.nextZoomLevel();
        _animateTo(notifier.zoomLevel.minX, notifier.zoomLevel.maxX);
      }
    }

    return Column(
      children: <Widget>[
        Card(
          color: widget.backgroundColor,
          shape: QPTheme.of(context)!.borderShape,
          margin:
              widget.chartMargin ??
              const EdgeInsets.symmetric(horizontal: QPLayout.padding),
          child: Container(
            height: MediaQuery.of(context).size.height * widget.relativeHeight,
            width: MediaQuery.of(context).size.width,
            padding:
                widget.chartPadding ??
                const EdgeInsets.fromLTRB(margin, 2 * margin, margin, margin),
            child: GestureDetector(
              onDoubleTap: doubleTap,
              //onScaleUpdate: scaleUpdate,
              onHorizontalDragUpdate: dragUpdate,
              onHorizontalDragEnd: dragEnd,
              onHorizontalDragCancel: () {
                _tooltipTimer?.cancel();
                _tooltipTimer = Timer(const Duration(seconds: 3), () {
                  if (mounted) {
                    setState(() => _showTooltip = false);
                  }
                });
              },
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) =>
                    lineChart(
                      _curMinX,
                      _curMaxX,
                      minY,
                      maxY,
                      constraints.maxWidth,
                    ),
              ),
            ),
          ),
        ),
        if (!widget.isPreview)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: QPLayout.padding),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                QPWidgetGroup(
                  direction: Axis.horizontal,
                  children: <Widget>[
                    QPGroupedWidget(
                      child: IconButton(
                        onPressed: notifier.zoomLevel == ZoomLevel.all
                            ? null
                            : () {
                                notifier.zoomOut();
                                _animateTo(
                                  notifier.zoomLevel.minX,
                                  notifier.zoomLevel.maxX,
                                );
                              },
                        icon: PPIcon(
                          PhosphorIconsDuotone.magnifyingGlassMinus,
                          context,
                        ),
                      ),
                    ),
                    QPGroupedWidget(
                      child: IconButton(
                        onPressed: notifier.zoomLevel == ZoomLevel.one
                            ? null
                            : () {
                                notifier.zoomIn();
                                _animateTo(
                                  notifier.zoomLevel.minX,
                                  notifier.zoomLevel.maxX,
                                );
                              },
                        icon: PPIcon(
                          PhosphorIconsDuotone.magnifyingGlassPlus,
                          context,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
