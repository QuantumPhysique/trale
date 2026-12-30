import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/widget/add_weight_dialog.dart';
import 'package:trale/widget/stats_widgets.dart';

/// A grouped list tile showing a single weight measurement that reveals
/// edit and delete buttons on long press.
///
/// Long-pressing shrinks the tile horizontally, exposing the action buttons
/// in the freed space on the right — the tile's own content stays fully
/// visible rather than sliding off-screen. Tapping the tile while revealed
/// collapses it again. At most one tile is revealed at a time, and scrolling
/// the enclosing list collapses the revealed tile.
@immutable
class WeightListTile extends StatefulWidget {
  /// Creates a [WeightListTile].
  const WeightListTile({super.key, required this.measurement, this.change});

  /// The measurement to display.
  final SortedMeasurement measurement;

  /// Change of the weight since the measurement before, in kg.
  final double? change;

  /// Collapses the currently revealed tile, if any.
  ///
  /// Call this when the surrounding screen changes (e.g. a navigation-bar
  /// tab switch) so revealed action buttons do not linger out of view.
  static void collapseOpen() => _RevealRegistry.instance.collapseOpen();

  @override
  State<WeightListTile> createState() => _WeightListTileState();
}

class _WeightListTileState extends State<WeightListTile>
    with SingleTickerProviderStateMixin {
  /// Width of a single revealed action button.
  static const double _kButtonWidth = 56.0;

  /// Total width of the revealed action area (delete + gap + edit).
  static const double _kRevealWidth = 2 * _kButtonWidth + QPLayout.smallPadding;

  // M3 Expressive spring used for the reveal/collapse animation.
  static const Cubic _kExpressive = Cubic(0.39, 1.21, 0.22, 1.0);

  late final AnimationController _ctrl;
  late final CurvedAnimation _reveal;

  // Cached tear-off so the registry can compare collapse callbacks by
  // identity.
  late final VoidCallback _collapse = _reverse;

  // The scroll view this tile lives in; scrolling it collapses the reveal.
  ScrollPosition? _scrollPosition;

  // Whether _onScroll is currently subscribed to _scrollPosition.
  bool _listeningToScroll = false;

  final MeasurementDatabase database = MeasurementDatabase();

  // Keeps the tile's ink while it moves beside the buttons.
  final GlobalKey _tileKey = GlobalKey();

  bool get _revealed => _ctrl.value > 0.5;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: QPLayout.transitionNormal,
    );
    _ctrl.addStatusListener(_onStatus);
    _reveal = CurvedAnimation(parent: _ctrl, curve: _kExpressive);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ScrollPosition? pos = Scrollable.maybeOf(context)?.position;
    if (pos != _scrollPosition) {
      final bool wasListening = _listeningToScroll;
      _setScrollListening(false);
      _scrollPosition = pos;
      _setScrollListening(wasListening);
    }
  }

  @override
  void dispose() {
    _setScrollListening(false);
    _ctrl.removeStatusListener(_onStatus);
    _RevealRegistry.instance.unregister(_collapse);
    _reveal.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  // Only the revealed tile reacts to scrolling, so the subscription follows
  // the reveal rather than the tile's lifetime — every built tile shares one
  // ScrollPosition, and a whole month of always-subscribed tiles would fire
  // a no-op callback each on every scroll start and stop.
  void _setScrollListening(bool listening) {
    if (listening == _listeningToScroll) {
      return;
    }
    _listeningToScroll = listening;
    if (listening) {
      _scrollPosition?.isScrollingNotifier.addListener(_onScroll);
    } else {
      _scrollPosition?.isScrollingNotifier.removeListener(_onScroll);
    }
  }

  // Keeps the global registry and the scroll subscription in sync with this
  // tile's reveal state, so that opening another tile collapses this one
  // (and vice versa).
  void _onStatus(AnimationStatus status) {
    switch (status) {
      case AnimationStatus.forward:
      case AnimationStatus.completed:
        _RevealRegistry.instance.register(_collapse);
        _setScrollListening(true);
      case AnimationStatus.dismissed:
        _RevealRegistry.instance.unregister(_collapse);
        _setScrollListening(false);
      case AnimationStatus.reverse:
        break;
    }
  }

  // Collapses the reveal as soon as the enclosing list starts scrolling.
  void _onScroll() {
    if (_revealed && (_scrollPosition?.isScrollingNotifier.value ?? false)) {
      _ctrl.reverse();
    }
  }

  void _reverse() => _ctrl.reverse();

  void _toggle() {
    if (_revealed) {
      _ctrl.reverse();
    } else {
      _ctrl.forward();
    }
  }

  Future<void> _edit() async {
    await showAddWeightDialog(
      context: context,
      weight: widget.measurement.measurement.weight,
      date: widget.measurement.measurement.date,
      edited: widget.measurement,
    );
    if (mounted) {
      _ctrl.reverse();
    }
  }

  void _delete() {
    final SortedMeasurement deletedSortedMeasurement = widget.measurement;
    database.deleteMeasurement(widget.measurement); // fire-and-forget
    final SnackBar snackBar = SnackBar(
      content: Text(context.l10n.measurementDeleted),
      behavior: SnackBarBehavior.floating,
      width: MediaQuery.of(context).size.width / 3 * 2,
      persist: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(QPTheme.of(context)!.borderRadius),
        ),
      ),
      action: SnackBarAction(
        label: context.l10n.undo,
        onPressed: () {
          database.insertMeasurement(
            deletedSortedMeasurement.measurement,
          ); // fire-and-forget
        },
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;

    Widget tile({Key? key, required bool isOneLine}) => Material(
      key: key,
      type: MaterialType.transparency,
      child: _MeasurementTile(
        measurement: widget.measurement.measurement,
        change: widget.change,
        isOneLine: isOneLine,
        onTap: () {
          if (_revealed) {
            _reverse();
          }
        },
        onLongPress: _toggle,
      ),
    );

    return AnimatedBuilder(
      animation: _reveal,
      builder: (BuildContext context, _) {
        final double t = _reveal.value.clamp(0.0, 1.0);
        if (t == 0) {
          return tile(key: _tileKey, isOneLine: false);
        }
        final Widget row = Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // The tile shrinks to make room, keeping its content visible.
            Expanded(child: tile(key: _tileKey, isOneLine: true)),
            SizedBox(width: QPLayout.smallPadding * t),
            // The action buttons are revealed from the right like a
            // curtain.
            SizedBox(
              width: _kRevealWidth * t,
              child: ClipRect(
                child: OverflowBox(
                  alignment: AlignmentDirectional.centerEnd,
                  minWidth: _kRevealWidth,
                  maxWidth: _kRevealWidth,
                  child: SizedBox(
                    width: _kRevealWidth,
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: _ActionButton(
                            icon: PhosphorIconsFill.trash,
                            label: context.l10n.delete,
                            onTap: _delete,
                            color: cs.errorContainer,
                            iconColor: cs.onErrorContainer,
                          ),
                        ),
                        const SizedBox(width: QPLayout.smallPadding),
                        Expanded(
                          child: _ActionButton(
                            icon: PhosphorIconsFill.pencilSimple,
                            label: context.l10n.edit,
                            onTap: _edit,
                            color: cs.secondaryContainer,
                            iconColor: cs.onSecondaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
        return Stack(
          children: <Widget>[
            // Holds the height of the closed tile, however its text would
            // wrap beside the buttons.
            Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: tile(isOneLine: false),
            ),
            Positioned.fill(child: row),
          ],
        );
      },
    );
  }
}

/// Width of the day of the month, room for two digits.
const double _dayWidth = 32;

/// The day, time and weight of a [measurement], with its whole note unless
/// [isOneLine].
class _MeasurementTile extends StatelessWidget {
  const _MeasurementTile({
    required this.measurement,
    required this.change,
    required this.isOneLine,
    required this.onTap,
    required this.onLongPress,
  });

  final Measurement measurement;
  final double? change;
  final bool isOneLine;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final String locale = Localizations.localeOf(context).toString();
    final TextStyle detailStyle = theme.textTheme.bodySmall!.copyWith(
      color: colorScheme.onSurfaceVariant,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
    final String time = TimeOfDay.fromDateTime(
      measurement.date,
    ).format(context);

    final bool largeText = hasLargeText(context);
    final DateFormat weekdayFormat = largeText
        ? DateFormat.E(locale)
        : DateFormat.EEEE(locale);
    final String? note = measurement.note;

    Widget text(String text, TextStyle style) => Text(
      text,
      style: style,
      maxLines: isOneLine ? 1 : null,
      overflow: isOneLine ? TextOverflow.ellipsis : null,
    );

    final Widget weight = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Text(
          notifier.unit.measurementToString(
            measurement,
            notifier.unitPrecision,
          ),
          style: theme.textTheme.titleMedium!.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.bold,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
        if (change != null)
          Text(statChange(context, change), style: detailStyle),
      ],
    );

    final Widget row = Row(
      spacing: QPLayout.padding,
      children: <Widget>[
        SizedBox(
          width: MediaQuery.textScalerOf(context).scale(_dayWidth),
          child: Text(
            '${measurement.date.day}',
            style: theme.textTheme.sporty.headlineSmall!.copyWith(
              color: colorScheme.primary,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
          ),
        ),
        // Beside the buttons, large text leaves no room for the weekday.
        if (largeText && isOneLine)
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: weight,
            ),
          )
        else ...<Widget>[
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                text(
                  weekdayFormat.format(measurement.date).inCaps,
                  theme.textTheme.bodyLarge!,
                ),
                text(
                  <String>[time, if (!largeText) ?note].join(' · '),
                  detailStyle,
                ),
              ],
            ),
          ),
          weight,
        ],
      ],
    );

    // All in the title, as the tile ignores the height of the other slots.
    return QPGroupedListTile(
      onTap: onTap,
      onLongPress: onLongPress,
      title: note != null && largeText && !isOneLine
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                row,
                Text(note, style: detailStyle),
              ],
            )
          : row,
    );
  }
}

/// Tracks the single currently-revealed [WeightListTile].
///
/// Keeping at most one tile open lets opening a new tile, or an external
/// event such as a screen change, collapse whichever tile is currently
/// revealed.
class _RevealRegistry {
  _RevealRegistry._();

  /// Shared instance.
  static final _RevealRegistry instance = _RevealRegistry._();

  VoidCallback? _collapse;

  /// Marks [collapse]'s tile as the open one, collapsing any previous tile.
  void register(VoidCallback collapse) {
    if (!identical(_collapse, collapse)) {
      _collapse?.call();
      _collapse = collapse;
    }
  }

  /// Clears [collapse] as the open tile if it is the current one.
  void unregister(VoidCallback collapse) {
    if (identical(_collapse, collapse)) {
      _collapse = null;
    }
  }

  /// Collapses the open tile, if any.
  void collapseOpen() {
    final VoidCallback? collapse = _collapse;
    _collapse = null;
    collapse?.call();
  }
}

/// A tonal circular icon button shown when a tile's actions are revealed.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.color,
    required this.iconColor,
  });

  final IconData icon;

  /// Describes the action for screen readers and the long-press tooltip;
  /// the button itself is icon-only.
  final String label;

  final VoidCallback onTap;
  final Color color;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Material(
        color: color,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(child: Icon(icon, color: iconColor)),
        ),
      ),
    );
  }
}
