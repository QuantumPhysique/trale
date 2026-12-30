part of '../linechart.dart';

/// Buttons to zoom the chart out and in.
class _ZoomButtons extends StatelessWidget {
  const _ZoomButtons({
    required this.wider,
    required this.narrower,
    required this.onSelected,
  });

  /// Level to zoom out to, null with the whole diary in view.
  final ZoomLevel? wider;

  /// Level to zoom in to, null at the narrowest one.
  final ZoomLevel? narrower;

  /// Called with the chosen level.
  final ValueChanged<ZoomLevel> onSelected;

  @override
  Widget build(BuildContext context) {
    Widget button(ZoomLevel? level, String tooltip, IconData icon) =>
        QPGroupedWidget(
          child: IconButton(
            tooltip: tooltip,
            onPressed: level == null ? null : () => onSelected(level),
            icon: PPIcon(icon, context),
          ),
        );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: QPLayout.padding),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          QPWidgetGroup(
            direction: Axis.horizontal,
            children: <Widget>[
              button(
                wider,
                context.l10n.zoomOut,
                PhosphorIconsDuotone.magnifyingGlassMinus,
              ),
              button(
                narrower,
                context.l10n.zoomIn,
                PhosphorIconsDuotone.magnifyingGlassPlus,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Where the target weight lies relative to the weights the chart shows.
enum _TargetPlace {
  /// Above them.
  above,

  /// Among them.
  inside,

  /// Below them.
  below,
}

/// Label of the target weight, at its line or, with an arrow, at the edge of
/// the plot beyond which it lies.
class _TargetLabel extends StatelessWidget {
  const _TargetLabel({required this.weight, required this.place});

  /// Target weight with its unit.
  final String weight;

  /// Where it lies.
  final _TargetPlace place;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextStyle style = Theme.of(context).textTheme.labelMedium!.copyWith(
      color: colorScheme.onTertiaryContainer,
      fontWeight: FontWeight.bold,
    );
    return Semantics(
      label: '${context.l10n.targetWeightShort} $weight',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          color: colorScheme.tertiaryContainer,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: QPLayout.smallPadding,
            vertical: QPLayout.space,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: QPLayout.space,
            children: <Widget>[
              Icon(
                switch (place) {
                  _TargetPlace.above => PhosphorIconsBold.arrowUp,
                  _TargetPlace.inside => PhosphorIconsBold.target,
                  _TargetPlace.below => PhosphorIconsBold.arrowDown,
                },
                size: MediaQuery.textScalerOf(context).scale(style.fontSize!),
                color: style.color,
              ),
              Text(weight, style: style),
            ],
          ),
        ),
      ),
    );
  }
}

/// Centres the target's label on its line, kept within the plot.
class _TargetLabelLayout extends SingleChildLayoutDelegate {
  const _TargetLabelLayout({required this.atEnd, required this.height});

  /// Whether the label is at the end of the plot rather than at its start.
  final bool atEnd;

  /// Distance of the line from the top, relative to the plot's height.
  final double height;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    atEnd ? size.width - childSize.width : 0,
    (height * size.height - childSize.height / 2).clamp(
      0,
      size.height - childSize.height,
    ),
  );

  @override
  bool shouldRelayout(_TargetLabelLayout oldDelegate) =>
      atEnd != oldDelegate.atEnd || height != oldDelegate.height;
}
