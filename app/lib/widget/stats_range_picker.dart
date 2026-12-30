import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/stats_range.dart';
import 'package:trale/core/trale_notifier.dart';

/// Buttons to choose the stats range.
class StatsRangePicker extends StatelessWidget {
  /// Constructor.
  const StatsRangePicker({super.key});

  Future<void> _pickDates(BuildContext context, TraleNotifier notifier) async {
    final DateTime first = DateUtils.dateOnly(MeasurementDatabase().firstDate);
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    final DateTime? from = notifier.statsRangeFrom;
    final DateTime? to = notifier.statsRangeTo;
    final DateTime start = from == null || from.isBefore(first) ? first : from;
    final DateTime end = to == null || to.isBefore(start) ? today : to;
    final DateTimeRange<DateTime>? range = await showDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: today,
      initialDateRange: notifier.statsRange == StatsRange.custom
          ? DateTimeRange<DateTime>(start: start, end: end)
          : null,
    );
    if (range == null) {
      return;
    }
    // An open end keeps the range growing with the diary.
    notifier.statsRangeFrom = range.start == first ? null : range.start;
    notifier.statsRangeTo = range.end == today ? null : range.end;
    notifier.statsRange = StatsRange.custom;
  }

  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);

    // Scrolls where the names of the ranges are too long for one row.
    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: QPLayout.padding),
        child: QPButtonGroup<StatsRange>(
          items: <StatsRange>[
            for (final StatsRange range in StatsRange.values)
              if (range != StatsRange.sinceTarget ||
                  range == notifier.statsRange ||
                  notifier.effectiveTargetWeight != null)
                range,
          ],
          selected: notifier.statsRange,
          color: Theme.of(context).colorScheme.surfaceContainer,
          onSelected: (StatsRange range) => range == StatsRange.custom
              ? _pickDates(context, notifier)
              : notifier.statsRange = range,
          tooltipBuilder: (StatsRange range) =>
              range == StatsRange.custom ? range.nameLong(context) : null,
          labelBuilder:
              (BuildContext context, StatsRange range, bool selected) =>
                  range == StatsRange.custom
                  ? Icon(
                      selected
                          ? PhosphorIconsFill.calendarDots
                          : PhosphorIconsRegular.calendarDots,
                    )
                  : Text(range.nameLong(context)),
        ),
      ),
    );
  }
}
