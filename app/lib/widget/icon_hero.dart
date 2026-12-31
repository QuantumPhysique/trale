import 'dart:ui';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/widget/sinewave.dart';

/// Colors of the trale mark, in the lightness steps of the app icon.
extension TraleMarkColors on ColorScheme {
  static const double _secondaryOffset = 0.4;

  /// Color of the secondary bars: primary, lighter in light and darker in dark
  /// mode.
  Color get markSecondary {
    final HSLColor hsl = HSLColor.fromColor(primary);
    final double offset = brightness == Brightness.light
        ? _secondaryOffset
        : -_secondaryOffset;
    return hsl
        .withLightness(clampDouble(hsl.lightness + offset, 0, 1))
        .toColor();
  }
}

/// Maps the two colors of the trale mark to those of the theme.
class TraleMarkColorMapper implements ColorMapper {
  /// Constructor.
  const TraleMarkColorMapper({required this.primary, required this.secondary});

  static const Color _defaultPrimary = Color(0xFF00658B);
  static const Color _defaultSecondary = Color(0xFF57D2FF);

  /// Color of the bars forming the trend.
  final Color primary;

  /// Color of the bars around the trend.
  final Color secondary;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) => switch (color) {
    _defaultPrimary => primary,
    _defaultSecondary => secondary,
    _ => color,
  };
}

/// The trale mark in the colors of the theme.
class TraleMark extends StatelessWidget {
  /// Constructor.
  const TraleMark({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return SvgPicture(
      SvgAssetLoader(
        'assets/trale_icon.svg',
        colorMapper: TraleMarkColorMapper(
          primary: colors.primary,
          secondary: colors.markSecondary,
        ),
      ),
    );
  }
}

/// Logo of the about page: the mark beside the name with an animated wave, the
/// slogan and three words on chips.
class IconHero extends StatelessWidget {
  /// Constructor.
  const IconHero({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<String> words = <String>[
      context.l10n.aboutSimple,
      context.l10n.aboutStylish,
      context.l10n.aboutSecure,
    ];
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double markSize = (constraints.maxWidth - QPLayout.space) / 3;
        return ClipRRect(
          borderRadius: BorderRadius.circular(QPLayout.borderRadius),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: QPLayout.space,
              children: <Widget>[
                _HeroTile(
                  color: colors.surfaceBright,
                  child: SizedBox.square(
                    dimension: markSize,
                    child: const Padding(
                      padding: EdgeInsets.all(QPLayout.smallPadding),
                      child: TraleMark(),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    spacing: QPLayout.space,
                    children: <Widget>[
                      Expanded(
                        child: _HeroTile(
                          color: colors.surfaceBright,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Text(
                                'trale',
                                style: textTheme.sporty.displaySmall?.onSurface(
                                  context,
                                ),
                              ),
                              const FractionallySizedBox(
                                widthFactor: 0.5,
                                child: SineWave.thin(),
                              ),
                              Text(
                                context.l10n.aboutSlogan,
                                style: textTheme.titleMedium?.onSurface(
                                  context,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: QPLayout.space,
                          children: <Widget>[
                            for (final String word in words)
                              Expanded(
                                child: _HeroTile(
                                  color: colors.secondaryContainer,
                                  child: Padding(
                                    padding: const EdgeInsets.all(
                                      QPLayout.smallPadding,
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        word,
                                        style: textTheme.titleMedium
                                            ?.onSecondaryContainer(context),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroTile extends StatelessWidget {
  const _HeroTile({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: color, shape: QPLayout.innerBorderShape),
    child: Center(child: child),
  );
}
