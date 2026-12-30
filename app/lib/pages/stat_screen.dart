import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';

import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/widget/empty_diary.dart';
import 'package:trale/widget/stats_range_picker.dart';
import 'package:trale/widget/stats_widgets_list.dart';

/// Stats screen widget.
class StatsScreen extends StatefulWidget {
  /// Constructor.
  const StatsScreen({super.key, required this.tabController});

  /// Tab controller for switching tabs.
  final TabController tabController;
  @override
  State<StatsScreen> createState() => _StatsScreen();
}

class _StatsScreen extends State<StatsScreen>
    with AutomaticKeepAliveClientMixin {
  final ScrollController scrollController = ScrollController();
  final GlobalKey<ScaffoldState> key = GlobalKey();
  late final Stream<List<Measurement>> _measurementStream;
  final QPAnimationReplayController _replayController =
      QPAnimationReplayController();

  /// Whether this tab is currently the nearest visible tab.
  bool _isActive = false;

  /// The last animation value, used to determine swipe direction.
  double _lastAnimValue = 1.0;

  @override
  bool get wantKeepAlive => true;

  void _onTabAnimationTick() {
    final double value = widget.tabController.animation!.value;
    // Tab 1 "owns" the range [0.1, 1.9).
    final bool nowActive = value >= 0.1 && value < 1.9;
    if (nowActive && !_isActive) {
      final SlideDirection dir = value > _lastAnimValue
          ? SlideDirection
                .fromRight // swiping rightward (from tab 0)
          : SlideDirection.fromLeft; // swiping leftward (from tab 2)
      _replayController.replay(dir: dir);
    }
    _lastAnimValue = value;
    _isActive = nowActive;
  }

  @override
  void initState() {
    super.initState();
    _measurementStream = MeasurementDatabase().streamController.stream;
    _isActive = widget.tabController.index == 1;
    _lastAnimValue = widget.tabController.animation?.value ?? 1.0;
    widget.tabController.animation?.addListener(_onTabAnimationTick);
  }

  @override
  void dispose() {
    widget.tabController.animation?.removeListener(_onTabAnimationTick);
    _replayController.dispose();
    super.dispose();
  }

  /// Moves [child] in together with the first cards.
  Widget _entrance(Widget child) => QPAnimateInEffect(
    durationInMilliseconds: QPTheme.of(
      context,
    )!.transitionDuration.slow.inMilliseconds,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);

    Widget statsScreen(BuildContext context) {
      final MeasurementStats stats = MeasurementStats();
      final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
      final AppLocalizations l10n = context.l10n;
      final ThemeData theme = Theme.of(context);
      final DateFormat format = notifier.dateFormat(context);

      return CustomScrollView(
        physics: const NeverScrollableScrollPhysics(),
        scrollCacheExtent: ScrollCacheExtent.pixels(
          MediaQuery.of(context).size.height,
        ),
        slivers: <Widget>[
          SliverList.list(
            children: <Widget>[
              _entrance(
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    QPLayout.padding,
                    QPLayout.padding,
                    QPLayout.padding,
                    0,
                  ),
                  child: Text(
                    l10n.stats,
                    style: theme.textTheme.sporty.displaySmall,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              _entrance(
                _SectionHeading(
                  title: l10n.statsRange,
                  detail:
                      '${format.format(stats.fromDate)} – '
                      '${format.format(stats.toDate)}',
                ),
              ),
              _entrance(const StatsRangePicker()),
              StatsWidgetsList(
                key: ValueKey<int>(
                  Object.hash(
                    notifier.statsRange,
                    stats.fromDate,
                    notifier.statsRangeTo,
                    stats.ip.hashCode,
                  ),
                ),
              ),
              _entrance(_SectionHeading(title: l10n.allTimeStats)),
              GlobalStatsWidgetsList(key: ValueKey<int>(stats.ip.hashCode)),
              Padding(
                padding: const EdgeInsets.all(2 * QPLayout.padding),
                child: Text(
                  l10n.statsBasisHint(
                    sourceName: notifier.statsUseInterpolation
                        ? l10n.smoothedValues
                        : l10n.measurements,
                    page: l10n.trendAndChart,
                  ),
                  style: theme.textTheme.bodySmall!.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ],
      );
    }

    Widget statsScreenWrapper(BuildContext context) {
      return MeasurementDatabase().isEmpty
          ? EmptyDiary(
              title: context.l10n.stats,
              icon: PhosphorIconsFill.trophy,
            )
          : statsScreen(context);
    }

    return QPAnimationReplayScope(
      controller: _replayController,
      child: StreamBuilder<List<Measurement>>(
        stream: _measurementStream,
        builder: (BuildContext context, _) => statsScreenWrapper(context),
      ),
    );
  }
}

/// Heading of a part of the statistics, with a [detail] at the end of its
/// line, or below it where both are too long for one.
class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.detail});

  /// Name of the part.
  final String title;

  /// What the part is about, such as its dates.
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 2 * QPLayout.padding,
        vertical: QPLayout.padding,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: QPLayout.padding,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.sporty.headlineSmall),
          ),
          if (detail case final String detail)
            Text(
              detail,
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}
