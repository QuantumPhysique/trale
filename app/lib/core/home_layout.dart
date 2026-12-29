import 'package:trale/core/constants.dart';
import 'package:trale/core/weight_goal.dart';

/// Shape of a card above the chart, in cells of the 12-column bento grid.
enum HomeCardShape {
  /// Half the width, two rows high.
  half,

  /// Two thirds of the width, two rows high.
  twoThirds,

  /// A third of the width, four rows high.
  third,

  /// The full width, two rows high; the only shape for a [HomeLongStat].
  full,
}

/// Extend [HomeCardShape].
extension HomeCardShapeExtension on HomeCardShape {
  /// Columns of the bento grid the card spans.
  int get columnSpan => <HomeCardShape, int>{
    HomeCardShape.half: 6,
    HomeCardShape.twoThirds: 8,
    HomeCardShape.third: 4,
    HomeCardShape.full: 12,
  }[this]!;

  /// Rows of the bento grid the card spans.
  int get rowSpan => this == HomeCardShape.third ? 4 : 2;

  /// Whether the card shows a [HomeLongStat] rather than a [HomeStat].
  bool get isLong => this == HomeCardShape.full;
}

/// A card of a [HomeLayout]: its shape, the slot of its kind it shows, and
/// whether an inline card reads its value before its label, on its left.
///
/// The third and the full-width cards arrange their text themselves.
typedef HomeCard = ({HomeCardShape shape, int slot, bool valueFirst});

/// Arrangement of the stat cards above the chart, in the order they are
/// offered in: the default first, the likeliest choices next.
enum HomeLayout {
  /// A third left of two cards of two thirds.
  thirdLeft,

  /// A third right of two cards of two thirds.
  thirdRight,

  /// Two halves side by side.
  halves,

  /// Two halves over a full-width card.
  halvesOverFull,

  /// A full-width card over two halves.
  fullOverHalves,

  /// Two rows of two halves.
  quarters,

  /// One card across the full width.
  full,

  /// Two full-width cards.
  fullOverFull,

  /// No cards.
  none,
}

/// Extend [HomeLayout].
extension HomeLayoutExtension on HomeLayout {
  /// The cards, in the order in which the bento grid fills them in.
  List<HomeCard> get cards => <HomeLayout, List<HomeCard>>{
    HomeLayout.none: <HomeCard>[],
    HomeLayout.halves: <HomeCard>[
      (shape: HomeCardShape.half, slot: 0, valueFirst: true),
      (shape: HomeCardShape.half, slot: 1, valueFirst: false),
    ],
    HomeLayout.full: <HomeCard>[
      (shape: HomeCardShape.full, slot: 0, valueFirst: false),
    ],
    HomeLayout.halvesOverFull: <HomeCard>[
      (shape: HomeCardShape.half, slot: 0, valueFirst: true),
      (shape: HomeCardShape.half, slot: 1, valueFirst: false),
      (shape: HomeCardShape.full, slot: 0, valueFirst: false),
    ],
    HomeLayout.fullOverHalves: <HomeCard>[
      (shape: HomeCardShape.full, slot: 0, valueFirst: false),
      (shape: HomeCardShape.half, slot: 0, valueFirst: true),
      (shape: HomeCardShape.half, slot: 1, valueFirst: false),
    ],
    HomeLayout.quarters: <HomeCard>[
      (shape: HomeCardShape.half, slot: 0, valueFirst: false),
      (shape: HomeCardShape.half, slot: 1, valueFirst: true),
      (shape: HomeCardShape.half, slot: 2, valueFirst: true),
      (shape: HomeCardShape.half, slot: 3, valueFirst: false),
    ],
    HomeLayout.fullOverFull: <HomeCard>[
      (shape: HomeCardShape.full, slot: 0, valueFirst: false),
      (shape: HomeCardShape.full, slot: 1, valueFirst: false),
    ],
    HomeLayout.thirdLeft: <HomeCard>[
      (shape: HomeCardShape.third, slot: 0, valueFirst: false),
      (shape: HomeCardShape.twoThirds, slot: 1, valueFirst: true),
      (shape: HomeCardShape.twoThirds, slot: 2, valueFirst: false),
    ],
    // The grid fills the top left first, so the third, still the first
    // slot, comes second; the two others mirror those of [thirdLeft].
    HomeLayout.thirdRight: <HomeCard>[
      (shape: HomeCardShape.twoThirds, slot: 1, valueFirst: false),
      (shape: HomeCardShape.third, slot: 0, valueFirst: false),
      (shape: HomeCardShape.twoThirds, slot: 2, valueFirst: true),
    ],
  }[this]!;

  /// Whether [card] stands out in colour: the one card of its shape among
  /// others.
  bool isAccent(HomeCard card) =>
      cards.length > 1 &&
      cards.where((HomeCard other) => other.shape == card.shape).length == 1;
}

/// A stat with a single value, for every card shape but [HomeCardShape.full].
enum HomeStat {
  /// Time until the target weight is reached, or for the maintain goal the
  /// days in the target range.
  timeToTarget,

  /// Difference of the trend from the target weight.
  diffFromTarget,

  /// Progress towards the target weight.
  targetProgress,

  /// Trend per month.
  monthlyTrend,

  /// Trend per week relative to body weight.
  weeklyTrend,

  /// Estimated daily calorie deficit.
  calorieBalance,

  /// Change of the trend over the stats range.
  totalChange,

  /// Typical difference of a measurement from the trend.
  dailyFluctuation,

  /// Lowest weight in the stats range.
  minWeight,

  /// Highest weight in the stats range.
  maxWeight,

  /// Mean weight in the stats range.
  meanWeight,

  /// Median weight in the stats range.
  medianWeight,

  /// Body mass index.
  bmi,

  /// Days in a row with a measurement, up to today.
  currentStreak,

  /// Most days in a row with a measurement.
  maxStreak,

  /// Most days in a row without a measurement.
  longestGap,

  /// Number of all measurements.
  measurementCount,

  /// Measurements per week.
  measurementFrequency,

  /// Time since the first measurement.
  timeSinceFirst,

  /// Lowest weight ever measured.
  allTimeMinWeight,

  /// Highest weight ever measured.
  allTimeMaxWeight,
}

/// Extend [HomeStat].
extension HomeStatExtension on HomeStat {
  /// Whether the stat covers all measurements rather than the stats range.
  bool get isAllTime => switch (this) {
    HomeStat.currentStreak ||
    HomeStat.maxStreak ||
    HomeStat.longestGap ||
    HomeStat.measurementCount ||
    HomeStat.measurementFrequency ||
    HomeStat.timeSinceFirst ||
    HomeStat.allTimeMinWeight ||
    HomeStat.allTimeMaxWeight => true,
    HomeStat.timeToTarget ||
    HomeStat.diffFromTarget ||
    HomeStat.targetProgress ||
    HomeStat.monthlyTrend ||
    HomeStat.weeklyTrend ||
    HomeStat.calorieBalance ||
    HomeStat.totalChange ||
    HomeStat.dailyFluctuation ||
    HomeStat.minWeight ||
    HomeStat.maxWeight ||
    HomeStat.meanWeight ||
    HomeStat.medianWeight ||
    HomeStat.bmi => false,
  };
}

/// A stat across the full width, for [HomeCardShape.full].
enum HomeLongStat {
  /// Change over the last week, month and year.
  changeRates,

  /// Forecast weight for today, in a week and in a month.
  forecast,

  /// Progress towards the target weight.
  targetProgress,
}

/// Short stats shown in empty slots, by slot, for whether a target weight
/// [hasTarget] and for the weight [goal].
List<HomeStat> homeStatDefaults({
  required bool hasTarget,
  required WeightGoal goal,
}) {
  if (!hasTarget) {
    return const <HomeStat>[
      HomeStat.monthlyTrend,
      HomeStat.weeklyTrend,
      HomeStat.calorieBalance,
      HomeStat.currentStreak,
    ];
  }
  return goal == WeightGoal.maintain
      ? const <HomeStat>[
          HomeStat.timeToTarget,
          HomeStat.monthlyTrend,
          HomeStat.diffFromTarget,
          HomeStat.currentStreak,
        ]
      : const <HomeStat>[
          HomeStat.timeToTarget,
          HomeStat.monthlyTrend,
          HomeStat.diffFromTarget,
          HomeStat.calorieBalance,
        ];
}

/// Long stats shown in empty slots, by slot, for whether a target weight
/// [hasTarget] and for the weight [goal].
List<HomeLongStat> homeLongStatDefaults({
  required bool hasTarget,
  required WeightGoal goal,
}) => hasTarget && goal != WeightGoal.maintain
    ? const <HomeLongStat>[HomeLongStat.targetProgress, HomeLongStat.forecast]
    : const <HomeLongStat>[HomeLongStat.changeRates, HomeLongStat.forecast];

/// Stored form of the slots [stats]: their names, comma-separated, empty for
/// a slot left to its default.
String encodeHomeSlots(List<Enum?> stats) =>
    stats.map((Enum? stat) => stat?.name ?? '').join(',');

/// The slots stored as [value] by [encodeHomeSlots], of the stats [values].
List<T?> decodeHomeSlots<T extends Enum>(String value, List<T> values) {
  final Map<String, T> byName = values.asNameMap();
  return <T?>[for (final String name in value.split(',')) byName[name]];
}

/// Whether [value] stores [slots] slots of the stats [values], as written by
/// [encodeHomeSlots].
bool isHomeSlots<T extends Enum>(String value, List<T> values, int slots) {
  final List<String> names = value.split(',');
  final Map<String, T> byName = values.asNameMap();
  return names.length == slots &&
      names.every((String name) => name.isEmpty || byName.containsKey(name));
}

/// Stored form of the empty short slots.
final String emptyHomeShortSlots = encodeHomeSlots(
  List<HomeStat?>.filled(homeShortSlots, null),
);

/// Stored form of the empty long slots.
final String emptyHomeLongSlots = encodeHomeSlots(
  List<HomeLongStat?>.filled(homeLongSlots, null),
);

/// Convert a string to a [HomeLayout].
extension HomeLayoutParsing on String {
  /// Get the [HomeLayout] of this name, or null.
  HomeLayout? toHomeLayout() => HomeLayout.values.asNameMap()[this];
}
