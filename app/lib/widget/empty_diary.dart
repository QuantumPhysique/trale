import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/widget/add_weight_dialog.dart';
import 'package:trale/widget/io_widgets.dart';
import 'package:trale/widget/stats_widgets.dart';

/// Side of the shape above the text.
const double _shapeSize = 176;

/// Widest text, so that its lines stay easy to read on wide windows.
const double _maxTextWidth = 320;

/// Shown on every tab until the first measurement: the ways to get one.
class EmptyDiary extends StatefulWidget {
  /// Constructor.
  const EmptyDiary({required this.title, this.icon, super.key});

  /// Headline.
  final String title;

  /// Icon in the shape, the logo if null.
  final IconData? icon;

  @override
  State<EmptyDiary> createState() => _EmptyDiaryState();
}

class _EmptyDiaryState extends State<EmptyDiary> {
  RoundedPolygon _shape = nextHeroShape();

  void _morph() => setState(() => _shape = nextHeroShape(_shape));

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return QPAnimateInEffect(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(2 * QPLayout.padding),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxTextWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: _shapeSize,
                    child: iconHeroCard(
                      context: context,
                      shape: _shape,
                      icon: widget.icon,
                      onTap: _morph,
                    ),
                  ),
                ),
                const SizedBox(height: QPLayout.padding),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    widget.title,
                    style: theme.textTheme.sporty.headlineLarge!.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: QPLayout.smallPadding),
                Text(
                  context.l10n.intro3,
                  style: theme.textTheme.bodyLarge!.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2 * QPLayout.padding),
                FilledButton.icon(
                  onPressed: () => showTodaysAddWeightDialog(context),
                  icon: const Icon(PhosphorIconsRegular.plus),
                  label: Text(context.l10n.addWeight),
                ),
                const SizedBox(height: QPLayout.smallPadding),
                TextButton(
                  onPressed: () => importBackup(context),
                  child: Text(context.l10n.import),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
