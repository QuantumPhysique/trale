part of '../linechart.dart';

/// Custom line chart widget for trale.
class CustomLineChart extends StatefulWidget {
  /// Constructor.
  const CustomLineChart({
    required this.loadedFirst,
    required this.ip,
    this.isPreview = false,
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

/// Characters of a note shown in the chart's tooltip.
const int _tooltipNoteLength = 15;

/// Start of [note] that fits the chart's tooltip.
String _truncateNote(String note) => note.characters.length > _tooltipNoteLength
    ? '${note.characters.take(_tooltipNoteLength)}…'
    : note;

/// Share of the shown weight span added as room above and below the data.
const double _yPadding = 0.1;

/// Smallest distance between two weight labels, in lines of a label; over
/// the plot's height, it gives the most labels the y-axis shows.
const double _yLabelSpacing = 2.5;

/// Smallest distance between two date labels, in characters of a label;
/// over the plot's width, it gives the most labels the x-axis shows.
const double _xLabelSpacing = 5;

/// Spacings of the day labels of the x-axis, in days of the month.
const List<int> _xLabelDaySteps = <int>[1, 2, 5, 10, 15];

/// Spacings of the month labels of the x-axis, in months, once even the
/// widest of [_xLabelDaySteps] gives too many labels.
const List<int> _xLabelMonthSteps = <int>[1, 2, 3, 6, 12];

/// Spacings of the year labels of the x-axis, in years.
const List<int> _xLabelYearSteps = <int>[1, 2, 5, 10];

/// Mean length of a month, in days.
const double _daysPerMonth = 365.25 / 12;

/// Smallest weight span the y-axis shows, in kg, in every unit: about
/// 0.25 st, so that stones still get two labels of the finest step.
const double _minYSpanKg = 1.6;

/// Label step whose labels between the whole weights show as "½"; finer
/// steps show one decimal.
const double _halfStep = 0.5;

/// Spacings of the weight labels, in the display unit.
const List<double> _yLabelSteps = <double>[
  0.1,
  0.2,
  _halfStep,
  1,
  2,
  5,
  10,
  20,
  50,
  100,
];

/// Share of a character the point of a decimal label takes up between its
/// digits.
const double _labelPointWidth = 0.3;

/// Parts per display unit that every label step is a whole number of.
const int _yLabelResolution = 10;

/// Largest rounding error, in steps, of the label positions fl_chart yields.
const double _yLabelTolerance = 1e-6;

/// Whether [weight] lies on the grid of label [step].
bool _isMultipleOf(double weight, double step) {
  final double ratio = weight / step;
  return (ratio - ratio.round()).abs() < _yLabelTolerance;
}

/// Time in which the labels of a dropped step fade out and then those of the
/// new step fade in.
const Duration _yLabelFadeDuration = Duration(milliseconds: 300);

/// One stripe between two weights of the axis, in the display unit.
typedef _Stripe = ({double lower, double upper, Color color});

/// Opacity of the stripes between the weights of the axis; translucent, so
/// that they darken or lighten whatever lies below them.
const double _stripeOpacity = 0.04;

/// How much of the area below the trend fades per contrast level: raised
/// contrast brings its color close to that of the measurements.
const double _areaContrastFade = 1.4;

/// Time constant with which the y-axis follows its target range; it settles
/// in about three of them.
const Duration _yAxisLag = Duration(milliseconds: 80);

/// Distance to its target range, in the display unit, below which the y-axis
/// snaps to it.
const double _yAxisPrecision = 0.001;

/// A weight range of the y-axis, in the display unit.
typedef _YRange = ({double min, double max});

/// Label steps of the y-axis: the one shown, the one fading out after a
/// change, and the one at whose multiples the labels of both sit.
typedef _YLabelSteps = ({double shown, double? fading, double labels});

class _CustomLineChartState extends State<CustomLineChart>
    with TickerProviderStateMixin {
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

  // The range the y-axis shows, null before the first build, and the one it
  // eases towards.
  _YRange? _yRange;
  _YRange _yTarget = (min: 0, max: 0);
  late final Ticker _yTicker = createTicker(_onYTick);
  Duration _lastYTick = Duration.zero;

  void _onYTick(Duration elapsed) {
    final double step =
        1 -
        exp(-(elapsed - _lastYTick).inMicroseconds / _yAxisLag.inMicroseconds);
    _lastYTick = elapsed;
    final _YRange range = _yRange!;
    final _YRange next = (
      min: range.min + (_yTarget.min - range.min) * step,
      max: range.max + (_yTarget.max - range.max) * step,
    );
    final bool settled =
        (_yTarget.min - next.min).abs() < _yAxisPrecision &&
        (_yTarget.max - next.max).abs() < _yAxisPrecision;
    setState(() => _yRange = settled ? _yTarget : next);
    if (settled) {
      _yTicker.stop();
    }
  }

  /// Shows [target] at once on the first build, and eases towards it later.
  void _followYRange(_YRange target) {
    _yRange ??= target;
    _yTarget = target;
    if (target != _yRange && !_yTicker.isActive) {
      _lastYTick = Duration.zero;
      _yTicker.start();
    }
  }

  // The label step shown, the one fading out after a change, and how far
  // the change has come, from 0 to 1.
  double? _labelStep;
  double? _fadingLabelStep;
  double _labelFade = 1;
  late final Ticker _labelTicker = createTicker(_onLabelTick);

  void _onLabelTick(Duration elapsed) {
    setState(() {
      _labelFade = min(
        1,
        elapsed.inMicroseconds / _yLabelFadeDuration.inMicroseconds,
      );
      if (_labelFade == 1) {
        _fadingLabelStep = null;
      }
    });
    if (_labelFade == 1) {
      _labelTicker.stop();
    }
  }

  /// Shows [step] at once on the first build, and fades over to it later.
  void _showLabelStep(double step) {
    if (_labelStep == null) {
      _labelStep = step;
      return;
    }
    if (step == _labelStep) {
      return;
    }
    _fadingLabelStep = _labelStep;
    _labelStep = step;
    _labelFade = 0;
    _labelTicker
      ..stop()
      ..start();
  }

  late AnimationController _viewAnim;

  // Drives the wave through the measurements and their expressive shapes;
  // without shapes, it pauses between the waves, when nothing moves.
  late final Ticker _shapeTicker;
  double _shapeSeconds = 0;
  // [_shapeSeconds] when the ticker last started, as a restarted ticker
  // counts from zero again.
  double _shapeStartSeconds = 0;
  // Restarts the paused ticker for the next wave.
  Timer? _shapeWake;
  final Random _random = Random();
  late _ExpressiveCycle _shapeCycle = _ExpressiveCycle(_random);
  final Map<double, _ExpressiveDot> _expressiveDots =
      <double, _ExpressiveDot>{};

  // Lets the shapes repaint the chart without building it again.
  final GlobalKey _chartPaintKey = GlobalKey();

  // The setting is on and the system does not ask to remove animations.
  bool _animated = false;

  // The setting that draws animated measurements as shapes.
  bool _expressive = false;

  void _onShapeTick(Duration elapsed) {
    final double seconds =
        _shapeStartSeconds +
        elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    final bool wasWaving = _shapeCycle.isWaving(_shapeSeconds);
    _shapeCycle.advance(seconds);
    _shapeSeconds = seconds;
    // Plain dots move only while the wave passes; one more frame after it
    // puts them back to rest.
    if (_showsShapes || wasWaving || _shapeCycle.isWaving(seconds)) {
      _chartPaintKey.currentContext?.findRenderObject()?.markNeedsPaint();
      return;
    }
    _shapeTicker.stop();
    _shapeWake = Timer(
      Duration(
        microseconds:
            ((_shapeCycle.morphTime - seconds) * Duration.microsecondsPerSecond)
                .ceil(),
      ),
      () {
        // The stopped ticker's clock did not count the wait.
        _shapeSeconds = _shapeCycle.morphTime;
        _startShapeTicker();
      },
    );
  }

  /// Whether animated measurements are drawn as shapes, for which the view has
  /// to be narrow enough.
  bool get _showsShapes =>
      _expressive && maxX - minX <= _maxExpressiveRangeInMs;

  void _startShapeTicker() {
    _shapeWake?.cancel();
    _shapeWake = null;
    _shapeStartSeconds = _shapeSeconds;
    _shapeTicker.start();
  }

  void _syncShapeTicker() {
    final bool running = _shapeTicker.isActive || _shapeWake != null;
    if (!_animated) {
      if (running) {
        _shapeWake?.cancel();
        _shapeWake = null;
        _shapeTicker.stop();
        _expressiveDots.clear();
        _shapeCycle = _ExpressiveCycle(_random);
        _shapeSeconds = 0;
      }
      return;
    }
    // Shapes that appear while paused for the next wave spin at once.
    if (!_shapeTicker.isActive && (!running || _showsShapes)) {
      _startShapeTicker();
    }
  }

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
    _syncShapeTicker();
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
    _syncShapeTicker();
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
    _shapeWake?.cancel();
    _shapeTicker.dispose();
    _viewAnim.dispose();
    _yTicker.dispose();
    _labelTicker.dispose();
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
    _shapeTicker = createTicker(_onShapeTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    _animated =
        notifier.animatedMeasurements &&
        !MediaQuery.disableAnimationsOf(context);
    _expressive = notifier.expressiveShapes;
    _syncShapeTicker();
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
    final bool stripes = context.select<TraleNotifier, bool>(
      (TraleNotifier notifier) => notifier.chartStripes,
    );
    final bool scientific = context.select<TraleNotifier, bool>(
      (TraleNotifier notifier) =>
          notifier.scientificChart && notifier.scientificChartAvailable,
    );
    final bool showBand = scientific && ip.hasBand && !widget.loadedFirst;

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
    // Monospace, so that every character of a label is this wide.
    final double labelCharWidth = sizeOfText(
      text: ' ',
      context: context,
      style: labelTextStyle,
    ).width;
    const double margin = QPLayout.padding;
    final EdgeInsetsGeometry chartPadding =
        widget.chartPadding ??
        const EdgeInsets.fromLTRB(margin, 2 * margin, margin, margin);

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
        widget.interpolationLineColor ??
        (scientific ? colorScheme.secondary : Colors.transparent);
    final Color interpolationBelowAreaColor =
        widget.interpolationBelowAreaColor ??
        colorScheme.secondaryContainer.withValues(
          alpha: 1 - _areaContrastFade * notifier.contrastLevel.contrast,
        );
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

    final List<FlSpot> measurements = vectorsToFlSpot(msTimes, ms);
    final List<FlSpot> measurementsInterpol = vectorsToFlSpot(
      interpolTimes,
      interpol,
    );
    final List<FlSpot> predictiveLower = showBand
        ? vectorsToFlSpot(interpolTimes, ip.bandLower)
        : <FlSpot>[];
    final List<FlSpot> predictiveUpper = showBand
        ? vectorsToFlSpot(interpolTimes, ip.bandUpper)
        : <FlSpot>[];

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

    bool isVisible(FlSpot spot) => spot.x >= _curMinX && spot.x <= _curMaxX;
    // The band counts only between the first and the last measurement: beyond
    // them it widens.
    bool isMeasuredSpan(FlSpot spot) =>
        spot.x >= msTimes.first && spot.x <= msTimes.last;
    final List<double> visibleWeights = <double>[
      for (final FlSpot spot in measurements)
        if (isVisible(spot)) spot.y,
      for (final FlSpot spot in measurementsInterpol)
        if (isVisible(spot)) spot.y,
      for (final FlSpot spot in <FlSpot>[
        ...predictiveLower,
        ...predictiveUpper,
      ])
        if (isVisible(spot) && isMeasuredSpan(spot)) spot.y,
    ];
    // The extrema of all measurements if nothing is shown.
    final Iterable<double> rangeWeights = visibleWeights.isEmpty
        ? measurements.map((FlSpot e) => e.y)
        : visibleWeights;
    final double dataMin = rangeWeights.reduce(min);
    final double dataMax = rangeWeights.reduce(max);
    final double padding = _yPadding * (dataMax - dataMin);
    final double center = (dataMin + dataMax) / 2;
    final double halfSpan = max(
      (dataMax - dataMin) / 2 + padding,
      _minYSpanKg / unitScaling / 2,
    );
    _followYRange((min: center - halfSpan, max: center + halfSpan));
    final double minY = _yRange!.min;
    final double maxY = _yRange!.max;

    /// The label steps of the y-axis on a plot [plotHeight] high, with the
    /// finest step that keeps the labels [_yLabelSpacing] apart.
    _YLabelSteps yLabelSteps(double plotHeight) {
      final double maxYLabels = plotHeight / (_yLabelSpacing * textSize.height);
      _showLabelStep(
        _yLabelSteps.firstWhere(
          (double step) => (maxY - minY) / step <= maxYLabels,
          orElse: () => _yLabelSteps.last,
        ),
      );
      final double shown = _labelStep!;
      final double? fading = _fadingLabelStep;
      return (
        shown: shown,
        fading: fading,
        // While fading, the labels sit at every multiple both steps share.
        labels: fading == null
            ? shown
            : (_yLabelResolution * shown).round().gcd(
                    (_yLabelResolution * fading).round(),
                  ) /
                  _yLabelResolution,
      );
    }

    /// Opacity of the label at [weight] for [steps]: after a step change, the
    /// labels of only the old step fade out, then those of only the new one
    /// fade in.
    double labelOpacity(double weight, _YLabelSteps steps) {
      final double weightInterval = steps.shown;
      final double? fadingInterval = steps.fading;
      final bool shown = _isMultipleOf(weight, weightInterval);
      final bool fading =
          fadingInterval != null && _isMultipleOf(weight, fadingInterval);
      if (shown && (fading || fadingInterval == null)) {
        return 1;
      }
      if (fading) {
        return (1 - 2 * _labelFade).clamp(0, 1);
      }
      if (shown) {
        return (2 * _labelFade - 1).clamp(0, 1);
      }
      return 0;
    }

    /// Build the x-tick label widget for a given [time] (ms since epoch), in
    /// the lower row of the x-axis, with a day label every [dayStep] days of
    /// the month and a month label every [monthStep] months; [yearLabels]
    /// fill the upper row.
    Widget time2xtickwidget(double time, int? dayStep, int? monthStep) {
      final DateTime date = DateTime.fromMillisecondsSinceEpoch(time.toInt());
      final String locale = Localizations.localeOf(context).languageCode;
      if (date.day == 1) {
        if (monthStep != null && (date.month - 1) % monthStep == 0) {
          return Align(
            alignment: Alignment.bottomCenter,
            child: AutoSizeText(
              DateFormat('MMM', locale).format(date),
              style: labelTextStyle,
            ),
          );
        }
        return const SizedBox.shrink();
      } else if (dayStep == null ||
          date.month != date.add(Duration(days: dayStep ~/ 1.5)).month ||
          (_curMaxX - date.millisecondsSinceEpoch <
              const Duration(days: 1).inMilliseconds)) {
        return const SizedBox.shrink();
      } else if (date.day % dayStep == 0 && date.day > 0.75 * dayStep + 1) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: AutoSizeText(date.day.toString(), style: labelTextStyle),
        );
      }
      return const SizedBox.shrink();
    }

    /// The x-axis of a plot [plotWidth] wide, with the finest label steps
    /// that keep the labels [_xLabelSpacing] apart.
    AxisTitles bottomTitles(double plotWidth) {
      final double maxLabels = plotWidth / (_xLabelSpacing * labelCharWidth);
      final double days = (_curMaxX - _curMinX) / dayInMs;
      final int? dayStep = _xLabelDaySteps
          .where((int step) => days / step <= maxLabels)
          .firstOrNull;
      // A day step counts the month labels among its own, so every month
      // keeps one.
      final int? monthStep = dayStep != null
          ? 1
          : _xLabelMonthSteps
                .where((int step) => days / (step * _daysPerMonth) <= maxLabels)
                .firstOrNull;
      return AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: textSize.height * 2,
          interval: dayInMs.toDouble(),
          getTitlesWidget: (double time, TitleMeta titleMeta) {
            if (time == titleMeta.min || time == titleMeta.max) {
              return const SizedBox.shrink();
            }
            return time2xtickwidget(time, dayStep, monthStep);
          },
        ),
      );
    }

    /// The years in the upper row of the x-axis between [minX] and [maxX],
    /// placed on a plot [plotWidth] wide.
    List<Widget> yearLabels(double minX, double maxX, double plotWidth) {
      if (maxX <= minX) {
        return <Widget>[];
      }
      final String locale = Localizations.localeOf(context).languageCode;
      final TextStyle style = theme.textTheme.emphasized.monospace.bodySmall!
          .apply(color: labelTextStyle.color);
      double pixelOf(DateTime date) =>
          (date.millisecondsSinceEpoch - minX) / (maxX - minX) * plotWidth;

      final int firstYear = dayOf(minX).year;
      final int lastYear = dayOf(maxX).year;
      String textOf(int year) =>
          DateFormat('yyyy', locale).format(DateTime(year));
      // Monospace, so that every year is this wide.
      final double width = sizeOfText(
        text: textOf(lastYear),
        context: context,
        style: style,
      ).width;
      final double yearWidth =
          12 * _daysPerMonth * dayInMs / (maxX - minX) * plotWidth;
      final int step = _xLabelYearSteps.firstWhere(
        (int step) => step * yearWidth >= width + QPLayout.padding,
        orElse: () => _xLabelYearSteps.last,
      );

      Widget yearLabel(int year) {
        final double start = pixelOf(DateTime(year));
        final double end = pixelOf(DateTime(year + 1));
        final double left;
        final double opacity;
        if (step == 1) {
          // Over the middle of the part of the year in view, and faded out
          // where that part gets too narrow for it.
          final double from = max(0, start);
          final double to = min(plotWidth, end);
          left = (from + to - width) / 2;
          opacity = (to - from - width) / QPLayout.padding;
        } else {
          // Over the middle of the year, and faded out where it would have to
          // move far to stay on the plot.
          final double centred = (start + end - width) / 2;
          left = centred.clamp(0, plotWidth - width);
          opacity = 2 * (1 - (centred - left).abs() / QPLayout.padding);
        }
        return Positioned(
          left: left,
          bottom: textSize.height,
          child: Opacity(
            opacity: opacity.clamp(0, 1),
            child: Text(
              textOf(year),
              style: style,
              maxLines: 1,
              softWrap: false,
            ),
          ),
        );
      }

      return <Widget>[
        for (int year = firstYear; year <= lastYear; year++)
          if (year % step == 0) yearLabel(year),
      ];
    }

    AxisTitles leftTitles(_YLabelSteps steps) {
      return AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: textSize.width,
          interval: steps.labels,
          minIncluded: false,
          maxIncluded: false,
          getTitlesWidget: (double weight, TitleMeta titleMeta) {
            final double opacity = labelOpacity(weight, steps);
            if (opacity == 0) {
              return const SizedBox.shrink();
            }
            // The step whose labels this one belongs to while fading.
            final double step = _isMultipleOf(weight, steps.shown)
                ? steps.shown
                : steps.fading!;
            final Widget label;
            if (_isMultipleOf(weight, 1)) {
              label = AutoSizeText(
                weight.round().toString(),
                style: labelTextStyle,
              );
            } else if (step < _halfStep) {
              // The point takes only [_labelPointWidth] of a character: it
              // and the digit before it give up the rest in equal parts,
              // which centres it between its neighbours.
              final String digits = weight
                  .toStringAsFixed(1)
                  .replaceFirst('.', '');
              final TextStyle tight = labelTextStyle.copyWith(
                letterSpacing: -labelCharWidth * (1 - _labelPointWidth) / 2,
              );
              label = AutoSizeText.rich(
                TextSpan(
                  children: <TextSpan>[
                    TextSpan(text: digits.substring(0, digits.length - 2)),
                    TextSpan(text: digits[digits.length - 2], style: tight),
                    TextSpan(text: '.', style: tight),
                    TextSpan(text: digits.substring(digits.length - 1)),
                  ],
                ),
                style: labelTextStyle,
              );
            } else {
              // Halves show as "½" between the whole weights, as on a ruler,
              // centred on the digits of their neighbours, which fill the
              // labels' width from its left edge.
              label = Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: sizeOfText(
                    text: weight.floor().toString(),
                    context: context,
                    style: labelTextStyle,
                  ).width,
                  child: AutoSizeText(
                    '½',
                    style: labelTextStyle,
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            return Opacity(opacity: opacity, child: label);
          },
        ),
      );
    }

    Widget lineChart(
      double minX,
      double maxX,
      double minY,
      double maxY,
      double plotWidth,
      double plotHeight,
    ) {
      final _YLabelSteps steps = yLabelSteps(plotHeight);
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

      /// Stripes between the weights of label [step], at [share] of their
      /// full opacity.
      List<_Stripe> stripesOf(double step, double share) => <_Stripe>[
        for (int band = (minY / step).floor(); band * step < maxY; band++)
          // Every other band, by weight, so that the stripes keep their
          // place while scrolling.
          if (band.isEven)
            (
              lower: band * step,
              upper: (band + 1) * step,
              color: colorScheme.onSurface.withValues(
                alpha: _stripeOpacity * share,
              ),
            ),
      ];

      final List<_Stripe> shownStripes = <_Stripe>[
        if (stripes) ...<_Stripe>[
          ...stripesOf(steps.shown, _labelFade),
          if (steps.fading case final double fading)
            ...stripesOf(fading, 1 - _labelFade),
        ],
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
          show: !scientific,
          color: interpolationBelowAreaColor,
        ),
      );

      LineChartBarData bandEdge(List<FlSpot> spots) => LineChartBarData(
        spots: spots,
        isCurved: true,
        color: Colors.transparent,
        barWidth: 0,
        dotData: const FlDotData(show: false),
      );

      // fl_chart paints range annotations before it clips to the plot area,
      // so they have to be cut to the visible y-range here.
      final double bandLower = max(
        (maintainRange?.lower ?? 0) / unitScaling,
        minY,
      );
      final double bandUpper = min(
        (maintainRange?.upper ?? 0) / unitScaling,
        maxY,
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
          minY: minY,
          maxY: maxY,
          showingTooltipIndicators:
              (!widget.isPreview &&
                  _showTooltip &&
                  measurementsInterpol.isNotEmpty)
              ? <ShowingTooltipIndicators>[
                  ShowingTooltipIndicators(<LineBarSpot>[
                    LineBarSpot(
                      interpolBarData,
                      0,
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
                          final String? note = noteByDay[day];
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
                                style: theme.textTheme.emphasized.bodySmall!
                                    .copyWith(color: colorScheme.onSurface),
                              ),
                              if (measured != null)
                                TextSpan(text: '\n$measured'),
                              if (note != null)
                                TextSpan(
                                  text: '\n${_truncateNote(note)}',
                                  style: const TextStyle(
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                            ],
                          );
                        }).toList(),
                  ),
                ),
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          titlesData: FlTitlesData(
            bottomTitles: bottomTitles(plotWidth),
            leftTitles: leftTitles(steps),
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
              // Range annotations lie below the predictive band.
              if (scientific)
                for (final _Stripe stripe in shownStripes)
                  HorizontalRangeAnnotation(
                    y1: max(stripe.lower, minY),
                    y2: min(stripe.upper, maxY),
                    color: stripe.color,
                  ),
            ],
          ),
          extraLinesData: ExtraLinesData(
            extraLinesOnTop: true,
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
                  y: (targetWeight / unitScaling).clamp(minY, maxY),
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
          betweenBarsData: <BetweenBarsData>[
            if (showBand)
              BetweenBarsData(
                fromIndex: 1,
                toIndex: 2,
                color: interpolationBelowAreaColor,
              ),
          ],
          lineBarsData: <LineChartBarData>[
            // First, so that the tooltip's spot can name it by index 0.
            interpolBarData,
            if (showBand) ...<LineChartBarData>[
              bandEdge(predictiveLower),
              bandEdge(predictiveUpper),
            ],
            // Between the estimate's area and the dots, so that the stripes
            // show below the curve too.
            if (!scientific)
              for (final _Stripe stripe in shownStripes)
                LineChartBarData(
                  spots: <FlSpot>[
                    FlSpot(minX, stripe.upper),
                    FlSpot(maxX, stripe.upper),
                  ],
                  color: Colors.transparent,
                  barWidth: 0,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color: stripe.color,
                    cutOffY: stripe.lower,
                    applyCutOffY: true,
                  ),
                ),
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
                    ) {
                      double scale = 1;
                      // Dots outside the view are clipped, so their shapes
                      // need not be computed.
                      if (_animated &&
                          minX < maxX &&
                          spot.x >= minX &&
                          spot.x <= maxX) {
                        final _ExpressiveDot dot = _expressiveDots.putIfAbsent(
                          spot.x,
                          () => _ExpressiveDot(_random, _shapeCycle),
                        );
                        final double position = (spot.x - minX) / (maxX - minX);
                        if (_showsShapes) {
                          return _ExpressiveDotPainter(
                            dotRadius: dotRadius,
                            color: measurementLineColor,
                            strokeColor: measurementDotStrokeColor,
                            frame: dot.frameAt(
                              _shapeSeconds,
                              _shapeCycle,
                              position,
                            ),
                          );
                        }
                        scale = _waveScale(
                          dot.progressAt(_shapeSeconds, _shapeCycle, position),
                        );
                      }
                      return FlDotCirclePainter(
                        radius: dotRadius * scale,
                        color: measurementLineColor,
                        strokeColor: measurementDotStrokeColor,
                        strokeWidth: _dotStrokeWidth,
                      );
                    },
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
        Expanded(
          child: Card(
            color: widget.backgroundColor,
            shape: QPTheme.of(context)!.borderShape,
            margin:
                widget.chartMargin ??
                const EdgeInsets.symmetric(horizontal: QPLayout.padding),
            child: Container(
              width: MediaQuery.of(context).size.width,
              padding: chartPadding,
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
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final double plotWidth =
                        constraints.maxWidth - textSize.width;
                    // Below the plot, the two rows of the x-axis.
                    final double plotHeight =
                        constraints.maxHeight - 2 * textSize.height;
                    return Stack(
                      children: <Widget>[
                        RepaintBoundary(
                          key: _chartPaintKey,
                          child: lineChart(
                            _curMinX,
                            _curMaxX,
                            minY,
                            maxY,
                            plotWidth,
                            plotHeight,
                          ),
                        ),
                        // Clips the years to the plot's width.
                        Positioned.fill(
                          left: textSize.width,
                          child: Stack(
                            children: yearLabels(_curMinX, _curMaxX, plotWidth),
                          ),
                        ),
                      ],
                    );
                  },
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
