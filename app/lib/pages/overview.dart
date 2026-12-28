import 'dart:math';

import 'package:flutter/rendering.dart' show SliverConstraints;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/widget/empty_chart.dart';
import 'package:trale/widget/home_stats.dart';
import 'package:trale/widget/io_widgets.dart';
import 'package:trale/widget/linechart.dart';

/// Space kept free below the chart where the add button floats over the
/// page: the 80 dp of the medium button and its margin.
const double _fabSpace = 80 + kFloatingActionButtonMargin;

/// Least height of the chart with its zoom buttons; the page scrolls on
/// screens too short for it.
const double _minChartHeight = 320;

/// Overview screen widget.
class OverviewScreen extends StatefulWidget {
  /// Constructor.
  const OverviewScreen({super.key, this.tabController});

  /// Optional tab controller to replay animations on tab switch.
  final TabController? tabController;

  @override
  State<OverviewScreen> createState() => _OverviewScreen();
}

class _OverviewScreen extends State<OverviewScreen>
    with AutomaticKeepAliveClientMixin {
  final GlobalKey<ScaffoldState> key = GlobalKey();
  bool popupShown = false;
  late bool loadedFirst;
  late final Stream<List<Measurement>> _measurementStream;
  final QPAnimationReplayController _replayController =
      QPAnimationReplayController();

  /// Whether this tab is currently the nearest visible tab.
  bool _isActive = true;

  @override
  bool get wantKeepAlive => true;

  void _onTabAnimationTick() {
    final double value = widget.tabController!.animation!.value;
    // Tab 0 "owns" the range [0, 0.1).
    final bool nowActive = value < 0.1;
    if (nowActive && !_isActive) {
      // We just entered this tab's zone – fire immediately.
      final SlideDirection dir = value > 0
          ? SlideDirection
                .fromLeft // coming from a tab on the right
          : SlideDirection.fromRight; // fallback (app launch / settings)
      _replayController.replay(dir: dir);
    }
    if (nowActive != _isActive) {
      setState(() => _isActive = nowActive);
    }
  }

  @override
  void initState() {
    super.initState();
    loadedFirst = true;
    _measurementStream = MeasurementDatabase().streamController.stream;
    _isActive = (widget.tabController?.index ?? 0) == 0;
    widget.tabController?.animation?.addListener(_onTabAnimationTick);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (loadedFirst && mounted) {
        loadedFirst = false;
        final TraleNotifier traleNotifier = Provider.of<TraleNotifier>(
          context,
          listen: false,
        );
        if (traleNotifier.showBackupReminder) {
          final ScaffoldMessengerState sm = ScaffoldMessenger.of(context);
          sm.showSnackBar(
            SnackBar(
              content: Text(context.l10n.backupReminder),
              behavior: SnackBarBehavior.fixed,
              duration: QPTheme.of(context)!.snackbarDuration,
              action: SnackBarAction(
                label: context.l10n.backupReminderButton,
                onPressed: () => exportBackup(context),
              ),
              persist: false,
            ),
          );
          traleNotifier.latestBackupReminderDate = DateTime.now();
        }
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    widget.tabController?.animation?.removeListener(_onTabAnimationTick);
    _replayController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final MeasurementInterpolation ip = MeasurementInterpolation();

    final int animationDurationInMilliseconds = QPTheme.of(
      context,
    )!.transitionDuration.slow.inMilliseconds;

    Widget overviewScreen(BuildContext context) {
      final int hash = MeasurementInterpolation().hashCode;
      // Above a navigation bar the add button floats over this tab, also while
      // another tab hides it; beside a navigation rail it sits in the rail.
      final double bottomSpace =
          Scaffold.maybeOf(context)?.widget.bottomNavigationBar != null
          ? _fabSpace
          : 0;
      return CustomScrollView(
        slivers: <Widget>[
          const SliverToBoxAdapter(child: SizedBox(height: QPLayout.padding)),
          SliverToBoxAdapter(
            child: HomeStatsGrid(
              key: ValueKey<int>(hash),
              padding: const EdgeInsets.only(bottom: QPLayout.padding),
              placeholder: true,
            ),
          ),
          SliverLayoutBuilder(
            builder: (BuildContext context, SliverConstraints constraints) =>
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: max(
                      _minChartHeight,
                      constraints.viewportMainAxisExtent -
                          constraints.precedingScrollExtent -
                          bottomSpace,
                    ),
                    child: QPAnimateInEffect(
                      durationInMilliseconds: animationDurationInMilliseconds,
                      // The tab stays alive behind the others, where the
                      // chart's shapes would keep spinning unseen.
                      child: TickerMode(
                        enabled: _isActive,
                        child: CustomLineChart(
                          loadedFirst: loadedFirst,
                          ip: ip,
                          key: ValueKey<int>(hash),
                        ),
                      ),
                    ),
                  ),
                ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: bottomSpace)),
        ],
      );
    }

    Widget overviewScreenWrapper(BuildContext context) {
      final List<SortedMeasurement> measurements =
          MeasurementDatabase().sortedMeasurements;

      return measurements.isNotEmpty
          ? overviewScreen(context)
          : defaultEmptyChart(context: context, overviewScreen: true);
    }

    return QPAnimationReplayScope(
      controller: _replayController,
      child: StreamBuilder<List<Measurement>>(
        stream: _measurementStream,
        builder: (BuildContext context, _) =>
            // The app bar above already keeps clear of the status bar.
            SafeArea(
              key: key,
              top: false,
              child: overviewScreenWrapper(context),
            ),
      ),
    );
  }
}
