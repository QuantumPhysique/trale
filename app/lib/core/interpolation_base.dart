part of 'measurement_interpolation.dart';

/// Whether the automatic strength follows a change or holds, and since when.
typedef ChangePhase = ({bool following, DateTime since});

/// Base class for measurement interpolation
class MeasurementInterpolationBaseclass {
  /// Creates a [MeasurementInterpolationBaseclass] and calls [init].
  MeasurementInterpolationBaseclass() {
    init();
  }

  /// The underlying measurement database.
  MeasurementDatabaseBaseclass get db => MeasurementDatabaseBaseclass();

  /// get interpolation strength values
  InterpolStrength get interpolStrength => Preferences().interpolStrength;

  /// Whether the curve is drawn as straight lines between the measurements.
  bool get _isNone =>
      interpolStrength == InterpolStrength.none && !autoStrength;

  /// Whether the physiological model draws the curve, otherwise the Gaussian
  /// interpolation.
  bool get physiological => Preferences().physiologicalModel;

  /// Whether the physiological model's strength follows the phase instead of
  /// [interpolStrength].
  bool get autoStrength => physiological && Preferences().autoStrength;

  /// The goal that lets the automatic strength follow a change, or null.
  GoalStart? get goalStart => null;

  /// Step in kg that weights are entered in, from the unit settings.
  double get stepKg {
    final Preferences prefs = Preferences();
    return prefs.unit.stepInKg(prefs.unitPrecision);
  }

  /// Whether the smoothing is refitted to these measurements; only the
  /// user's own diary is.
  bool get learnsSmoothing => false;

  /// The amplitudes and the scale error the curve is drawn with.
  SmoothingState get smoothingState => SmoothingState.prior(stepKg);

  /// The rates the automatic strength read on the measured days, in order.
  List<KnownRate> get knownRates => const <KnownRate>[];

  /// re initialize database
  void reinit() {
    _clear();
    init();
  }

  /// re initialize database asynchronously (offloads the interpolation
  /// pipeline to a background isolate via [compute]). Until it is done, the
  /// previous curve stays readable.
  Future<void> reinitAsync() async {
    final int generation = ++_generation;
    __dateTimes = null;
    __times = null;
    __weights = null;
    if (_n == 0) {
      _clearDisplay();
      return;
    }
    final _InterpolationPayload payload = _payload(mayRefit: learnsSmoothing);
    final _InterpolationResult result = await compute(
      _computeInterpolation,
      payload,
    );
    // A newer call has rebuilt the inputs in the meantime.
    if (generation != _generation) {
      return;
    }
    _clearDisplay();
    _store(result);
    final SmoothingState? refitted = result.refitted;
    if (refitted != null) {
      Preferences().smoothingState = refitted;
      Preferences().smoothingFittedDays = payload.idxsMeasurements.length;
    }
    final List<double>? rates = result.readRates;
    if (learnsSmoothing && rates != null) {
      Preferences().knownRates = <KnownRate>[
        for (int k = 0; k < rates.length; k++)
          KnownRate(
            date: _gridDate(payload.idxsMeasurements[k]),
            weight: payload.weightsMeasured[k],
            rate: rates[k],
          ),
      ];
    }
  }

  /// initialize database
  void init() {
    if (_n > 0) {
      // A refit would block the UI here.
      _store(_computeInterpolation(_payload(mayRefit: false)));
    }
  }

  /// Counts recomputes, so that a result overtaken by a newer one is dropped.
  int _generation = 0;

  void _clear() {
    _generation++;
    __dateTimes = null;
    __times = null;
    __weights = null;
    _clearDisplay();
  }

  void _clearDisplay() {
    _timesDisplay = null;
    _weightsDisplay = null;
    _slopesDisplay = null;
    _measurementsDisplay = null;
    _isMeasurementDisplay = null;
    _changePhases = null;
  }

  _InterpolationPayload _payload({required bool mayRefit}) {
    // Building the weights builds _idxsMeasurements and _countsMeasured too.
    final Vector weights = _weights;
    final bool physiological = this.physiological;
    return _InterpolationPayload(
      idxsMeasurements: _idxsMeasurements,
      weightsMeasured: <double>[
        for (final int idx in _idxsMeasurements) weights[idx],
      ],
      counts: _countsMeasured,
      physiological: physiological,
      slopeSd: interpolStrength.slopeSd,
      autoStrength: autoStrength,
      goal: autoStrength ? goalStart : null,
      keptRates: autoStrength ? _keptRates(weights) : const <double>[],
      state: smoothingState,
      stepKg: stepKg,
      refit:
          physiological &&
          mayRefit &&
          isRefitDue(
            _idxsMeasurements.length,
            Preferences().smoothingFittedDays,
          ),
      strengthMeasurement: interpolStrength.strengthMeasurement,
      strengthInterpol: interpolStrength.strengthInterpol,
      interpolWeight: interpolStrength.weight,
      firstDay: db.firstDate,
      gridLength: _n,
      isNone: _isNone,
      displayStart: _displayStart,
      displayEnd: _displayEnd,
    );
  }

  /// The [knownRates] of the first measured days, up to the first whose date
  /// or mean weight in [weights] has changed since its rate was read.
  List<double> _keptRates(Vector weights) {
    final List<KnownRate> known = knownRates;
    final List<double> kept = <double>[];
    for (int k = 0; k < known.length && k < _idxsMeasurements.length; k++) {
      final int idx = _idxsMeasurements[k];
      if (known[k].date != _gridDate(idx) || known[k].weight != weights[idx]) {
        break;
      }
      kept.add(known[k].rate);
    }
    return kept;
  }

  /// Stores [result] with every display vector derived from the same inputs,
  /// so that none is derived later from newer ones.
  void _store(_InterpolationResult result) {
    _weightsDisplay = Vector.fromList(result.weights, dtype: dtype);
    _slopesDisplay = Vector.fromList(result.slopes, dtype: dtype);
    _changePhases = _phases(result.windows);
    times;
    measurements;
    isMeasurement;
  }

  /// data type of vectors
  static const DType dtype = DType.float64;

  // -----------------------------------------------------------
  // Internal (length-N) vectors — all private
  // -----------------------------------------------------------

  /// internal length of full vectors (including extrapolation
  /// padding)
  int get _n => _times.length;

  List<DateTime>? __dateTimes;
  List<DateTime> get _dateTimes => __dateTimes ??= _createDateTimes();

  List<DateTime> _createDateTimes() {
    if (db.nMeasurements == 0) {
      return <DateTime>[];
    }

    final DateTime first = db.firstDate;
    final DateTime last = db.lastDate;
    // Counted on dates: a timestamp difference loses a day when the last
    // reading is earlier in the day than the first, or across a clock change.
    final int days = DateTime.utc(
      last.year,
      last.month,
      last.day,
    ).difference(DateTime.utc(first.year, first.month, first.day)).inDays;
    final int timeSpawn = days + 1 + 2 * _offsetInDaysShown;

    return List<DateTime>.generate(timeSpawn, _gridDate);
  }

  Vector? __times;
  Vector get _times => __times ??= _createTimes();

  Vector _createTimes() {
    final List<DateTime> dts = _dateTimes;
    if (dts.isEmpty) {
      return Vector.empty();
    }
    return Vector.fromList(
      dts.map((DateTime dt) => dt.millisecondsSinceEpoch).toList(),
      dtype: dtype,
    );
  }

  Vector? __weights;
  Vector get _weights => __weights ??= _createWeights();

  Vector _createWeights() {
    if (_n == 0) {
      __isMeasurement = Vector.empty();
      __idxsMeasurements = <int>[];
      __countsMeasured = <int>[];
      return Vector.empty();
    }
    final List<double> ms = Vector.zero(_n).toList();
    final List<double> counts = Vector.zero(_n).toList();
    final List<int> idxMs = <int>[];

    int idx = 0;
    for (final Measurement m in db.measurements.reversed) {
      while (!m.date.sameDay(_dateTimes[idx])) {
        idx += 1;
      }
      ms[idx] += m.weight;
      counts[idx] += 1;
      if (counts[idx] == 1) {
        idxMs.add(idx);
      }
    }

    __isMeasurement =
        Vector.fromList(counts, dtype: dtype) /
        Vector.fromList(counts).mapToVector((double val) => val == 0 ? 1 : val);

    __idxsMeasurements = idxMs;
    __countsMeasured = <int>[for (final int idx in idxMs) counts[idx].toInt()];

    return Vector.fromList(ms, dtype: dtype) /
        Vector.fromList(counts).mapToVector((double val) => val == 0 ? 1 : val);
  }

  late Vector __isMeasurement;
  Vector get _isMeasurement => __isMeasurement;

  late List<int> __idxsMeasurements;
  List<int> get _idxsMeasurements => __idxsMeasurements;

  late List<int> __countsMeasured;

  /// Number of measurements on each day of [_idxsMeasurements].
  List<int> get _countsMeasured => __countsMeasured;

  /// First displayed internal index; `none` starts at the first measurement.
  int get _displayStart => _isNone ? _offsetInDaysShown : 0;

  /// One past the last displayed internal index.
  int get _displayEnd => _n;

  // -----------------------------------------------------------
  // Public API — display-length vectors
  // -----------------------------------------------------------

  Vector? _weightsDisplay;

  /// Interpolated weights to display (smoothed + extrapolated,
  /// display length).
  Vector get weights => _weightsDisplay ?? _weights;

  Vector? _slopesDisplay;

  /// Content-based hash of the interpolated weights vector.
  @override
  int get hashCode => Object.hashAll(weights);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MeasurementInterpolationBaseclass && hashCode == other.hashCode;

  Vector? _measurementsDisplay;

  /// Raw (daily-averaged) measurements aligned with [times].
  /// 0 on days without a measurement.
  Vector get measurements =>
      _measurementsDisplay ??= _createMeasurementsDisplay();

  Vector _createMeasurementsDisplay() =>
      _n == 0 ? _weights : _weights.subvector(_displayStart, _displayEnd);

  Vector? _isMeasurementDisplay;

  /// 1 if the corresponding [times] entry has a measurement,
  /// 0 otherwise.
  Vector get isMeasurement =>
      _isMeasurementDisplay ??= _createIsMeasurementDisplay();

  Vector _createIsMeasurementDisplay() => _n == 0
      ? _isMeasurement
      : _isMeasurement.subvector(_displayStart, _displayEnd);

  Vector? _timesDisplay;

  /// Times in ms since epoch, display length (one entry per day).
  Vector get times => _timesDisplay ??= _n == 0
      ? _times
      : _times.subvector(_displayStart, _displayEnd) +
            _dailyOffsetInHours / 24 * _dayInMs;

  /// Number of days between first and last measurement
  /// (inclusive).
  int get nDays => _n == 0 ? 0 : _n - 2 * _offsetInDaysShown;

  // -----------------------------------------------------------
  // Public API — date-range filtered accessors
  // -----------------------------------------------------------

  /// Return the pair of display-vector indices for the optional
  /// date range. If [from] is null, starts at 0. If [to] is
  /// null, ends at the last index.
  (int start, int end) _displayRange({DateTime? from, DateTime? to}) {
    final int start = from != null ? (indexForDay(from) ?? 0) : 0;
    final int end = to != null
        ? ((indexForDay(to) ?? times.length - 1) + 1)
        : times.length;
    return (start, end);
  }

  /// Subvector of [times] between [from] and [to].
  Vector timesInRange({DateTime? from, DateTime? to}) {
    final (int start, int end) = _displayRange(from: from, to: to);
    return times.subvector(start, end);
  }

  /// Subvector of [weights] between [from] and [to].
  Vector weightsInRange({DateTime? from, DateTime? to}) {
    final (int start, int end) = _displayRange(from: from, to: to);
    return weights.subvector(start, end);
  }

  /// Subvector of [measurements] between [from] and [to].
  Vector measurementsInRange({DateTime? from, DateTime? to}) {
    final (int start, int end) = _displayRange(from: from, to: to);
    return measurements.subvector(start, end);
  }

  /// Subvector of [isMeasurement] between [from] and [to].
  Vector isMeasurementInRange({DateTime? from, DateTime? to}) {
    final (int start, int end) = _displayRange(from: from, to: to);
    return isMeasurement.subvector(start, end);
  }

  /// Return only the actual measurement data points (filtering
  /// out interpolated days) within the optional date range.
  ({Vector times, Vector measurements}) measured({
    DateTime? from,
    DateTime? to,
  }) {
    final Vector t = timesInRange(from: from, to: to);
    final Vector m = measurementsInRange(from: from, to: to);
    final Vector mask = isMeasurementInRange(from: from, to: to);

    bool isMeasured(double _, int i) => mask[i] == 1;

    return (
      times: t.filterElements(isMeasured),
      measurements: m.filterElements(isMeasured),
    );
  }

  /// Return only the actual deviatoin of measurement data points
  /// (filtering out interpolated days) within the optional date
  /// range from the interpolation.
  ({Vector times, Vector difference}) measuredDiff({
    DateTime? from,
    DateTime? to,
  }) {
    final Vector t = timesInRange(from: from, to: to);
    final Vector m = measurementsInRange(from: from, to: to);
    final Vector w = weightsInRange(from: from, to: to);
    final Vector mask = isMeasurementInRange(from: from, to: to);

    bool isMeasured(double _, int i) => mask[i] == 1;

    return (
      times: t.filterElements(isMeasured),
      difference: (w - m).filterElements(isMeasured),
    );
  }

  // -----------------------------------------------------------
  // Public API — scalar helpers
  // -----------------------------------------------------------

  /// The rate at [day] in kg/day that the cards show and the forecasts
  /// continue, 0 outside the display range.
  ///
  /// The Gaussian interpolation's is the curve's derivative. The
  /// physiological model's is the tissue trend's slope, or for a sparse diary
  /// the tissue level's change over the last two weeks.
  double slopeAtDay(DateTime day) {
    final int? idx = indexForDay(day);
    return idx != null ? _slopesDisplay![idx] : 0;
  }

  /// Return the index into display vectors for a given [day],
  /// or null if [day] falls outside the display range.
  int? indexForDay(DateTime day) {
    if (times.isEmpty) {
      return null;
    }
    final double dayMs =
        DateTime(
          day.year,
          day.month,
          day.day,
        ).millisecondsSinceEpoch.toDouble() +
        _dailyOffsetInHours / 24 * _dayInMs;
    final int idx = ((dayMs - times.first) / _dayInMs).round();
    if (idx < 0 || idx >= times.length) {
      return null;
    }
    return idx;
  }

  /// Return the interpolated weight for [day], or null if out
  /// of range.
  double? interpolationForDay(DateTime day) {
    final int? idx = indexForDay(day);
    return idx != null ? weights[idx] : null;
  }

  /// Return the raw measurement for [day], or null if out of
  /// range or no measurement on that day.
  double? measurementForDay(DateTime day) {
    final int? idx = indexForDay(day);
    if (idx == null || isMeasurement[idx] == 0) {
      return null;
    }
    return measurements[idx];
  }

  /// Whether a measurement exists on [day].
  bool hasMeasurementOnDay(DateTime day) {
    final int? idx = indexForDay(day);
    return idx != null && isMeasurement[idx] == 1;
  }

  /// The automatic strength's phases from the first measurement on, in order;
  /// null without it.
  List<ChangePhase>? _changePhases;

  /// The phases that [windows] make from the first measurement on, null
  /// without them.
  List<ChangePhase>? _phases(List<ChangeWindow>? windows) {
    if (windows == null) {
      return null;
    }
    final int first = _idxsMeasurements.first;
    return <ChangePhase>[
      (following: false, since: _gridDate(first)),
      for (final ChangeWindow window in windows) ...<ChangePhase>[
        (
          following: true,
          since: _gridDate(math.max(first, window.from.round())),
        ),
        if (window.to.isFinite)
          (following: false, since: _gridDate(window.to.round())),
      ],
    ];
  }

  /// The automatic strength's phase today, null without it.
  ChangePhase? get changePhase {
    final List<ChangePhase>? phases = _changePhases;
    if (phases == null) {
      return null;
    }
    final DateTime now = DateTime.now();
    ChangePhase phase = phases.first;
    for (final ChangePhase next in phases.skip(1)) {
      if (next.since.isAfter(now)) {
        break;
      }
      phase = next;
    }
    return phase;
  }

  /// Day at [idx] on the internal grid, also past its ends.
  DateTime _gridDate(int idx) => DateTime(
    db.firstDate.year,
    db.firstDate.month,
    db.firstDate.day + idx - _offsetInDaysShown,
  );

  /// Index on the internal grid of [day].
  int _gridIndex(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day)
          .difference(
            DateTime.utc(
              db.firstDate.year,
              db.firstDate.month,
              db.firstDate.day,
            ),
          )
          .inDays +
      _offsetInDaysShown;

  /// Days shown before the first and after the last measurement.
  static const int _offsetInDaysShown = 7;

  /// offset of day in interpolation shown
  static const int _dailyOffsetInHours = 12;

  /// 24h given in [ms]
  static const int _dayInMs = 24 * 3600 * 1000;
}
