import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/home_layout.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/widget/custom_scroll_view_snapping.dart';
import 'package:trale/widget/home_stats.dart';
import 'package:trale/widget/stats_widgets.dart';

/// Columns of the bento grid the layouts are drawn on.
const int _gridColumns = 12;

/// Width of a cell of a layout sketch over its height: taller than the square
/// cells of the grid, so that a layout of two rows still shows in the small
/// items of the carousel.
const double _sketchCellAspect = 0.5;

/// Settings page for the stat cards above the chart.
class HomeScreenSettingsPage extends StatelessWidget {
  /// Constructor.
  const HomeScreenSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final HomeLayout layout = notifier.homeLayout;
    return Scaffold(
      body: SliverAppBarSnap(
        title: context.l10n.homeScreen,
        sliverlist: <Widget>[
          QPWidgetGroup(
            title: context.l10n.homeLayout,
            children: <Widget>[
              SizedBox(
                width: double.infinity,
                child: QPSelectionCarousel<HomeLayout>(
                  items: HomeLayout.values,
                  isSelected: (HomeLayout item) => item == layout,
                  onSelected: (HomeLayout item) => notifier.homeLayout = item,
                  previewBuilder: (BuildContext context, HomeLayout item) =>
                      Semantics(
                        label: context.l10n.homeLayoutLabel(
                          number: item.index + 1,
                          count: item.cards.length,
                        ),
                        child: _LayoutSketch(layout: item),
                      ),
                ),
              ),
            ],
          ),
          if (layout != HomeLayout.none) ...<Widget>[
            QPWidgetGroup(
              title: context.l10n.stats,
              children: <Widget>[
                QPGroupedWidget(
                  color: Theme.of(context).colorScheme.surfaceBright,
                  child: HomeStatsGrid(
                    padding: const EdgeInsets.symmetric(
                      vertical: QPLayout.padding,
                    ),
                    onTap: (HomeCard card) => _chooseStat(context, card),
                  ),
                ),
              ],
            ),
            const SizedBox(height: QPLayout.smallPadding),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: QPLayout.padding),
              child: Text(
                context.l10n.homeStatsHint,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Lets the user choose the stat [card] shows.
Future<void> _chooseStat(BuildContext context, HomeCard card) {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final MeasurementStats stats = MeasurementStats();
  final int slot = card.slot;
  if (card.shape.isLong) {
    return _showStatDialog<HomeLongStat>(
      context: context,
      groups: <({String? title, List<HomeLongStat> stats})>[
        (title: null, stats: HomeLongStat.values),
      ],
      selected: notifier.homeLongStats[slot],
      defaultStat: notifier.defaultHomeLongStats[slot],
      text: (HomeLongStat stat) => stat.text(context, stats),
      onSelected: (HomeLongStat? stat) => notifier.setHomeLongStat(slot, stat),
    );
  }
  return _showStatDialog<HomeStat>(
    context: context,
    groups: <({String? title, List<HomeStat> stats})>[
      for (final (String? title, HomeStatTime time)
          in <(String?, HomeStatTime)>[
            (null, HomeStatTime.current),
            (context.l10n.statsRange, HomeStatTime.range),
            (context.l10n.allTimeStats, HomeStatTime.allTime),
          ])
        (
          title: title,
          stats: <HomeStat>[
            for (final HomeStat stat in HomeStat.values)
              if (stat.time == time) stat,
          ],
        ),
    ],
    selected: notifier.homeShortStats[slot],
    defaultStat: notifier.defaultHomeShortStats[slot],
    text: (HomeStat stat) => stat.text(context, stats),
    onSelected: (HomeStat? stat) => notifier.setHomeShortStat(slot, stat),
  );
}

/// Dialog to choose one of the stats of [groups], or null for [defaultStat],
/// starting from [selected].
Future<void> _showStatDialog<T extends Enum>({
  required BuildContext context,
  required List<({String? title, List<T> stats})> groups,
  required T? selected,
  required T defaultStat,
  required StatText Function(T stat) text,
  required void Function(T? stat) onSelected,
}) => showDialog<void>(
  context: context,
  builder: (BuildContext context) {
    final ThemeData theme = Theme.of(context);

    // Each entry shows what its card would, without the value where large text
    // needs the width for the name.
    Widget tile(T? stat) {
      final StatText shown = text(stat ?? defaultStat);
      return QPGroupedRadioListTile<T?>(
        color: theme.colorScheme.surfaceBright,
        title: Text(
          stat == null
              ? context.l10n.defaultHomeStat(stat: shown.name)
              : shown.name,
        ),
        subtitle: shown.unit.isEmpty ? null : Text(shown.unit),
        secondary: shown.value.isEmpty || hasLargeText(context)
            ? null
            : Text(shown.value, style: theme.textTheme.sporty.titleLarge),
        value: stat,
      );
    }

    return QPDialog(
      title: context.l10n.stats,
      content: SizedBox(
        width: MediaQuery.of(context).size.width,
        child: SingleChildScrollView(
          child: RadioGroup<T?>(
            groupValue: selected,
            onChanged: (T? stat) {
              onSelected(stat);
              Navigator.pop(context);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (final (int index, ({String? title, List<T> stats}) group)
                    in groups.indexed)
                  QPWidgetGroup(
                    title: group.title,
                    children: <Widget>[
                      if (index == 0) tile(null),
                      for (final T stat in group.stats) tile(stat),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        QPDialogAction(
          onPressed: () => Navigator.pop(context),
          icon: PhosphorIconsRegular.x,
          label: context.l10n.abort,
        ),
      ],
    );
  },
);

/// Sketch of [layout] for the layout carousel.
class _LayoutSketch extends StatelessWidget {
  const _LayoutSketch({required this.layout});

  final HomeLayout layout;

  @override
  Widget build(BuildContext context) {
    final List<HomeCard> cards = layout.cards;
    if (cards.isEmpty) {
      return Center(child: PPIcon(PhosphorIconsDuotone.prohibit, context));
    }
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final List<({int column, int row})> cells = _placements(cards);
    int rows = 0;
    for (final (int index, HomeCard card) in cards.indexed) {
      rows = max(rows, cells[index].row + card.shape.rowSpan);
    }
    return Padding(
      padding: const EdgeInsets.all(QPLayout.smallPadding),
      child: Center(
        child: AspectRatio(
          aspectRatio: _gridColumns * _sketchCellAspect / rows,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double cellWidth = constraints.maxWidth / _gridColumns;
              final double cellHeight = constraints.maxHeight / rows;
              return Stack(
                children: <Widget>[
                  for (final (int index, HomeCard card) in cards.indexed)
                    PositionedDirectional(
                      start: cells[index].column * cellWidth,
                      top: cells[index].row * cellHeight,
                      width: card.shape.columnSpan * cellWidth,
                      height: card.shape.rowSpan * cellHeight,
                      child: Padding(
                        padding: const EdgeInsets.all(QPLayout.space / 2),
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            shape: QPLayout.innerBorderShape,
                            color: layout.isAccent(card)
                                ? colorScheme.primary
                                : colorScheme.outline,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Top left cell of each of [cards], filled in from the top left as the
/// bento grid does.
List<({int column, int row})> _placements(List<HomeCard> cards) {
  final List<int> filledTo = List<int>.filled(_gridColumns, 0);
  final List<({int column, int row})> cells = <({int column, int row})>[];
  for (final HomeCard card in cards) {
    final int span = card.shape.columnSpan;
    ({int column, int row})? best;
    for (int column = 0; column + span <= _gridColumns; column++) {
      final int row = filledTo.sublist(column, column + span).reduce(max);
      if (best == null || row < best.row) {
        best = (column: column, row: row);
      }
    }
    for (int column = best!.column; column < best.column + span; column++) {
      filledTo[column] = best.row + card.shape.rowSpan;
    }
    cells.add(best);
  }
  return cells;
}
