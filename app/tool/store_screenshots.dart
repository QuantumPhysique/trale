// Composes the phone screenshots of the store listing: headlines and the
// artwork in tool/store/ around the shots captured by the store mode of
// integration_test/screenshots_test.dart.
//
// A test only because that renders widgets without a device. Run via
// `make store-screenshots`, or `make store-frames` to skip the capture.

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:quantumphysique/quantumphysique.dart';

/// Where the captured shots lie, one folder per language of the listing.
final String _shotsDir = Platform.environment['SCREENSHOT_DIR']!;

/// Where the artwork lies.
const String _artDir = 'tool/store';

/// Folder of the store listing of [language].
String _listingDir(String language) =>
    '../fastlane/metadata/android/$language/images/phoneScreenshots';

/// Size of a page; with [_pixelRatio], 1080 × 1920 px.
const Size _pageSize = Size(360, 640);

const double _pixelRatio = 3;

/// Space the stores leave between two pages, which what runs on from one to
/// the next passes behind.
const double _pageGap = 12;

/// Where the phones stand on their pages.
const Offset _phoneAt = Offset(34.5, 138);

/// Width of a phone.
const double _phoneWidth = 291;

/// Corner radius of a phone.
const double _phoneRadius = 40;

/// Colour of the headlines.
const Color _ink = Color(0xFF001C2B);

/// Theme of the app on most pages, which the artwork is drawn in too.
final ThemeData _theme = QPTheme(
  seedColor: QPCustomTheme.berry.seed,
  brightness: Brightness.light,
  schemeVariant: DynamicSchemeVariant.expressive,
).themeData;

/// A line of a headline: its baseline and its text, which ends in bold.
typedef _Line = ({double y, String plain, String bold});

/// What a page reads, by language of the listing.
typedef _Texts = ({
  List<_Line> trend,
  String cake,
  String onTrack,
  List<String> privacy,
  List<_Line> target,
  List<_Line> diary,
  String worthIt,
  List<_Line> goals,
  List<String> goalNames,
  List<_Line> model,
  String noCloud,
  List<_Line> looks,
  List<_Line> more,
  List<String> settings,
  List<String> thanks,
});

const Map<String, _Texts> _texts = <String, _Texts>{
  'en-US': (
    trend: <_Line>[
      (y: 67, plain: '', bold: 'State-of-the-art'),
      (y: 97, plain: 'weight prediction', bold: ''),
    ],
    cake: 'birthday cake',
    onTrack: 'still on track',
    privacy: <String>['Ads', 'Tracking', 'Privacy'],
    target: <_Line>[
      (y: 59, plain: 'Reach', bold: ''),
      (y: 99, plain: '', bold: 'your goal'),
    ],
    diary: <_Line>[
      (y: 59, plain: 'More than', bold: ''),
      (y: 97, plain: 'just ', bold: 'numbers'),
    ],
    worthIt: 'worth it!',
    goals: <_Line>[
      (y: 59, plain: 'Lose, gain', bold: ''),
      (y: 97, plain: 'or ', bold: 'maintain'),
    ],
    goalNames: <String>[
      'a little\nlighter',
      'a little\nstronger',
      'just\nright',
    ],
    model: <_Line>[
      (y: 59, plain: 'Learns from you,', bold: ''),
      (y: 97, plain: 'stays on ', bold: 'your phone'),
    ],
    noCloud: 'no cloud needed',
    looks: <_Line>[(y: 62, plain: 'Tailored to ', bold: 'your taste')],
    more: <_Line>[(y: 82, plain: '', bold: 'Uniquely yours')],
    settings: <String>['Language', 'Unit', 'Date settings'],
    thanks: <String>['Made with love', 'by two devs', 'in their free time'],
  ),
  'de': (
    trend: <_Line>[
      (y: 67, plain: '', bold: 'State-of-the-art'),
      (y: 97, plain: 'Gewichtsvorhersage', bold: ''),
    ],
    cake: 'Geburtstagskuchen',
    onTrack: 'weiter auf Kurs',
    privacy: <String>['Werbung', 'Tracking', 'Privatsphäre'],
    target: <_Line>[
      (y: 59, plain: 'Erreiche dein', bold: ''),
      (y: 99, plain: '', bold: 'Ziel'),
    ],
    diary: <_Line>[
      (y: 59, plain: 'Mehr als', bold: ''),
      (y: 97, plain: 'nur ', bold: 'Zahlen'),
    ],
    worthIt: 'war’s wert!',
    goals: <_Line>[
      (y: 59, plain: 'Abnehmen, zunehmen', bold: ''),
      (y: 97, plain: 'oder ', bold: 'halten'),
    ],
    goalNames: <String>[
      'ein bisschen\nleichter',
      'ein bisschen\nstärker',
      'genau\nrichtig',
    ],
    model: <_Line>[
      (y: 59, plain: 'Lernt von dir,', bold: ''),
      (y: 97, plain: 'bleibt ', bold: 'bei dir'),
    ],
    noCloud: 'ganz ohne Cloud',
    looks: <_Line>[
      (y: 44, plain: '', bold: 'Ganz nach deinem'),
      (y: 75, plain: '', bold: 'Geschmack'),
    ],
    more: <_Line>[(y: 82, plain: '', bold: 'Und vieles mehr')],
    settings: <String>['Sprache', 'Einheit', 'Datum'],
    thanks: <String>[
      'Mit Liebe gemacht',
      'von zwei Entwicklern',
      'in ihrer Freizeit',
    ],
  ),
};

/// Everything the pages of one language are made of.
class _Sources {
  const _Sources({
    required this.texts,
    required this.shots,
    required this.art,
    required this.logo,
  });

  final _Texts texts;

  /// The captured shots by name.
  final Map<String, ui.Image> shots;

  /// The artwork by name.
  final Map<String, ui.Picture> art;

  final PictureInfo logo;
}

/// Loads the fonts of the app, which tests replace by blocks, and those of the
/// headlines and the remarks.
Future<void> _loadFonts() async {
  final List<dynamic> manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json'))
          as List<dynamic>;
  for (final dynamic family in manifest) {
    final Map<String, dynamic> entry = family as Map<String, dynamic>;
    final FontLoader loader = FontLoader(entry['family'] as String);
    for (final dynamic font in entry['fonts'] as List<dynamic>) {
      loader.addFont(
        rootBundle.load((font as Map<String, dynamic>)['asset'] as String),
      );
    }
    await loader.load();
  }
  for (final String family in <String>['RobotoSerif', 'Caveat']) {
    final Uint8List font = File('$_artDir/$family-Bold.ttf').readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future<ByteData>.value(ByteData.sublistView(font)))).load();
  }
}

Future<_Sources> _loadSources(String language) async {
  final Map<String, ui.Image> shots = <String, ui.Image>{};
  for (final File file in Directory(
    '$_shotsDir/$language',
  ).listSync().whereType<File>()) {
    final ui.Codec codec = await ui.instantiateImageCodec(
      file.readAsBytesSync(),
    );
    shots[file.uri.pathSegments.last.split('.').first] =
        (await codec.getNextFrame()).image;
  }
  final Map<String, ui.Picture> art = <String, ui.Picture>{};
  for (final String name in <String>[
    'shapes',
    'confetti',
    'languages',
    'units',
    'dates',
  ]) {
    art[name] = (await vg.loadPicture(
      SvgStringLoader(File('$_artDir/$name.svg').readAsStringSync()),
      null,
    )).picture;
  }
  return _Sources(
    texts: _texts[language]!,
    shots: shots,
    art: art,
    logo: await vg.loadPicture(
      const SvgAssetLoader('assets/trale_icon.svg'),
      null,
    ),
  );
}

/// Draws a [picture] of the artwork, moved to the left by [skip].
class _ArtPainter extends CustomPainter {
  const _ArtPainter(this.picture, {this.skip = 0});

  final ui.Picture picture;
  final double skip;

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..clipRect(Offset.zero & size)
    ..translate(-skip, 0)
    ..drawPicture(picture);

  @override
  bool shouldRepaint(_ArtPainter oldDelegate) => false;
}

/// Draws a captured [shot].
class _ShotPainter extends CustomPainter {
  const _ShotPainter(this.shot);

  final ui.Image shot;

  @override
  void paint(Canvas canvas, Size size) => paintImage(
    canvas: canvas,
    rect: Offset.zero & size,
    image: shot,
    filterQuality: FilterQuality.medium,
  );

  @override
  bool shouldRepaint(_ShotPainter oldDelegate) => false;
}

/// A phone, [_phoneWidth] wide, with something on its screen and a status bar
/// of its own.
class _Phone extends StatelessWidget {
  const _Phone({required this.child, required this.height})
    : statusColor = Colors.black,
      achieved = false;

  /// A phone that shows the whole [shot].
  _Phone.shot(
    ui.Image shot, {
    this.statusColor = Colors.black,
    this.achieved = false,
  }) : height = _phoneWidth * shot.height / shot.width,
       child = CustomPaint(painter: _ShotPainter(shot));

  final Widget child;
  final double height;
  final Color statusColor;

  /// Whether there is a trophy to show off.
  final bool achieved;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(_phoneRadius),
    child: SizedBox(
      width: _phoneWidth,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          child,
          Positioned(
            left: 24,
            right: 22,
            top: 10,
            child: Row(
              children: <Widget>[
                Text('8:00', style: TextStyle(fontSize: 8, color: statusColor)),
                const Spacer(),
                for (final IconData icon in <IconData>[
                  if (achieved) PhosphorIconsRegular.trophy,
                  PhosphorIconsRegular.personSimpleRun,
                  PhosphorIconsRegular.bowlFood,
                  PhosphorIconsRegular.heart,
                ])
                  Padding(
                    padding: const EdgeInsets.only(left: 2),
                    child: Icon(icon, size: 10, color: statusColor),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// A white glow around a phone, which sets it off from the page.
class _Glow extends StatelessWidget {
  const _Glow({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(_phoneRadius),
      boxShadow: const <BoxShadow>[
        BoxShadow(color: Colors.white, blurRadius: 8, spreadRadius: 1),
      ],
    ),
    child: child,
  );
}

/// Captured cards of the app, cut out with an edge in [color].
class _CutOut extends StatelessWidget {
  const _CutOut(
    this.shot, {
    required this.width,
    required this.radius,
    required this.color,
  });

  final ui.Image shot;

  /// Width without the edge.
  final double width;

  /// Corner radius within the edge.
  final double radius;

  final Color color;

  static const double _edge = 8;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius + _edge),
    ),
    child: Padding(
      padding: const EdgeInsets.all(_edge),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: ColoredBox(
          color: _theme.colorScheme.surface,
          child: CustomPaint(
            size: Size(width, width * shot.height / shot.width),
            painter: _ShotPainter(shot),
          ),
        ),
      ),
    ),
  );
}

/// The lines of a headline, each centred on its baseline.
class _Headline extends StatelessWidget {
  const _Headline(this.lines);

  final List<_Line> lines;

  @override
  Widget build(BuildContext context) => Stack(
    children: <Widget>[
      for (final _Line line in lines)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Baseline(
            baseline: line.y,
            baselineType: TextBaseline.alphabetic,
            child: SizedBox(
              width: double.infinity,
              child: Text.rich(
                TextSpan(
                  text: line.plain,
                  children: <InlineSpan>[
                    TextSpan(text: line.bold, style: _serif),
                  ],
                ),
                style: _plain,
                textAlign: TextAlign.center,
                softWrap: false,
              ),
            ),
          ),
        ),
    ],
  );
}

const TextStyle _plain = TextStyle(fontSize: 31, color: _ink, letterSpacing: 0);

final TextStyle _hand = TextStyle(
  fontFamily: 'Caveat',
  fontSize: 25,
  color: _theme.colorScheme.primary,
  height: 1,
  letterSpacing: 0,
);

const TextStyle _serif = TextStyle(
  fontFamily: 'RobotoSerif',
  fontSize: 28,
  color: _ink,
  letterSpacing: 0,
);

/// Something written by hand across a page: a [text] around [at], turned by
/// [angle] degrees, and an arrow from the first to the last of three points,
/// bent towards the second.
class _Remark extends StatelessWidget {
  const _Remark(
    this.text, {
    required this.at,
    this.angle = -4,
    this.arrow,
    this.icon,
  });

  final String text;
  final Offset at;
  final double angle;
  final (Offset, Offset, Offset)? arrow;

  /// Drawn after the text.
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: <Widget>[
      if (arrow case final (Offset, Offset, Offset) arrow)
        Positioned.fill(child: CustomPaint(painter: _ArrowPainter(arrow))),
      Positioned(
        left: at.dx - _pageSize.width / 2,
        top: at.dy - 50,
        width: _pageSize.width,
        height: 100,
        child: Transform.rotate(
          angle: angle * pi / 180,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: <Widget>[
              Text(text, textAlign: TextAlign.center, style: _hand),
              if (icon != null) Icon(icon, size: 28, color: _hand.color),
            ],
          ),
        ),
      ),
    ],
  );
}

/// Draws the arrow of a [_Remark] in the stroke of its letters.
class _ArrowPainter extends CustomPainter {
  const _ArrowPainter(this.arrow);

  final (Offset, Offset, Offset) arrow;

  @override
  void paint(Canvas canvas, Size size) {
    final (Offset from, Offset bend, Offset to) = arrow;
    final double end = (to - bend).direction;
    final Path path = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(bend.dx, bend.dy, to.dx, to.dy);
    // Not quite even, as a hand draws them.
    for (final (double turn, double length) in const <(double, double)>[
      (2.55, 9),
      (-2.65, 10.5),
    ]) {
      final Offset barb = to + Offset.fromDirection(end + turn, length);
      path
        ..moveTo(barb.dx, barb.dy)
        ..lineTo(to.dx, to.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = _hand.color!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) => false;
}

/// How much there is of ads, tracking and privacy.
class _Shares extends StatelessWidget {
  const _Shares(this.names);

  final List<String> names;

  @override
  Widget build(BuildContext context) => Stack(
    children: <Widget>[
      for (final (int i, String name) in names.indexed)
        for (final bool share in <bool>[true, false])
          Positioned(
            top: 0,
            left: share ? 0 : 149,
            child: Baseline(
              baseline: 45 + 37.0 * i,
              baselineType: TextBaseline.alphabetic,
              child: SizedBox(
                width: share ? 120 : null,
                child: Text(
                  share ? (i == 2 ? '100%' : '0%') : name,
                  textAlign: share ? TextAlign.end : TextAlign.start,
                  softWrap: false,
                  style: switch ((i == 2, share)) {
                    (true, false) => _serif,
                    (final bool all, true) => _plain.copyWith(
                      fontFamily: 'packages/quantumphysique/RobotoMono',
                      fontVariations: <ui.FontVariation>[
                        ui.FontVariation('wght', all ? 700 : 200),
                      ],
                    ),
                    _ => _plain.copyWith(
                      fontVariations: const <ui.FontVariation>[
                        ui.FontVariation('wght', 300),
                      ],
                    ),
                  },
                ),
              ),
            ),
          ),
    ],
  );
}

/// A postcard from the makers, stamped with the logo of the app.
class _Postcard extends StatelessWidget {
  const _Postcard(this.lines, {required this.logo});

  final List<String> lines;
  final PictureInfo logo;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -5 * pi / 180,
    child: Container(
      width: 262,
      height: 136,
      decoration: BoxDecoration(
        color: _theme.colorScheme.surface,
        border: Border.all(color: _theme.colorScheme.primary, width: 8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 14,
            top: 14,
            child: Text(
              lines.join('\n'),
              softWrap: false,
              style: _hand.copyWith(height: 1.18),
            ),
          ),
          Positioned(
            right: 10,
            top: 10,
            child: CustomPaint(
              size: const Size(40, 45),
              painter: _StampPainter(logo),
            ),
          ),
          Positioned(
            right: 20,
            bottom: 16,
            child: Icon(PhosphorIconsBold.heart, size: 22, color: _hand.color),
          ),
        ],
      ),
    ),
  );
}

/// Draws a stamp with the [logo] of the app.
class _StampPainter extends CustomPainter {
  const _StampPainter(this.logo);

  final PictureInfo logo;

  @override
  void paint(Canvas canvas, Size size) {
    const double step = 5;
    final Path holes = Path();
    for (double x = 0; x <= size.width; x += step) {
      for (double y = 0; y <= size.height; y += step) {
        if (x == 0 || y == 0 || x == size.width || y == size.height) {
          holes.addOval(Rect.fromCircle(center: Offset(x, y), radius: 1.5));
        }
      }
    }
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        holes,
      ),
      Paint()..color = _theme.colorScheme.primaryContainer,
    );
    final double scale = size.width * 0.72 / logo.size.width;
    canvas
      ..translate(
        (size.width - logo.size.width * scale) / 2,
        (size.height - logo.size.height * scale) / 2,
      )
      ..scale(scale)
      ..drawPicture(logo.picture);
  }

  @override
  bool shouldRepaint(_StampPainter oldDelegate) => false;
}

/// The tilted phone that runs on from the first page to the second, placed on
/// the second one.
Widget _tiltedPhone(_Sources sources, {required int page}) => Positioned(
  left: -71 + (1 - page) * (_pageSize.width + _pageGap),
  top: 227,
  child: Transform.rotate(
    angle: -16 * pi / 180,
    alignment: Alignment.topLeft,
    child: _Glow(child: _Phone.shot(sources.shots['log']!)),
  ),
);

/// The pages of the listing, without their background.
List<List<Widget>> _pages(_Sources sources) {
  final _Texts texts = sources.texts;
  final Map<String, ui.Image> shots = sources.shots;

  Widget phone(String shot, {bool achieved = false}) => Positioned(
    left: _phoneAt.dx,
    top: _phoneAt.dy,
    child: _Glow(child: _Phone.shot(shots[shot]!, achieved: achieved)),
  );

  return <List<Widget>>[
    <Widget>[
      phone('home'),
      _tiltedPhone(sources, page: 0),
      _Headline(texts.trend),
      _Remark(
        texts.cake,
        icon: PhosphorIconsBold.cake,
        at: const Offset(222, 370),
        arrow: const (Offset(268, 382), Offset(276, 408), Offset(258, 428)),
      ),
      _Remark(
        texts.onTrack,
        at: const Offset(145, 549),
        arrow: const (Offset(217, 547), Offset(262, 558), Offset(288, 537)),
      ),
    ],
    <Widget>[_tiltedPhone(sources, page: 1), _Shares(texts.privacy)],
    <Widget>[
      phone('stats', achieved: true),
      Positioned(
        left: 141,
        top: 302,
        child: _CutOut(
          shots['reached']!,
          width: 191,
          radius: 50,
          color: _theme.colorScheme.primary,
        ),
      ),
      Positioned.fill(
        child: CustomPaint(painter: _ArtPainter(sources.art['confetti']!)),
      ),
      _Headline(texts.target),
    ],
    <Widget>[
      phone('diary'),
      Positioned(
        left: 20,
        top: 552,
        child: _CutOut(
          shots['diary_card']!,
          width: 304,
          radius: 12,
          color: _theme.colorScheme.tertiaryContainer,
        ),
      ),
      _Headline(texts.diary),
      _Remark(
        texts.worthIt,
        at: const Offset(196, 520),
        arrow: const (Offset(200, 534), Offset(204, 560), Offset(182, 578)),
      ),
    ],
    <Widget>[
      for (final (int i, String shot) in const <String>[
        'lose',
        'gain',
        'keep',
      ].indexed)
        Positioned(
          left: const <double>[4, 165, 10][i],
          top: const <double>[113, 272, 419][i],
          child: Transform.rotate(
            angle: const <double>[-5, 4, -4][i] * pi / 180,
            child: _CutOut(
              shots[shot]!,
              width: 171,
              radius: 16,
              color: <Color>[
                _theme.colorScheme.primaryContainer,
                _theme.colorScheme.tertiaryContainer,
                _theme.colorScheme.secondaryContainer,
              ][i],
            ),
          ),
        ),
      _Headline(texts.goals),
      for (final (int i, String name) in texts.goalNames.indexed)
        _Remark(
          name,
          at: const <Offset>[
            Offset(276, 176),
            Offset(78, 382),
            Offset(280, 566),
          ][i],
          angle: const <double>[-5, 4, -4][i],
          arrow: const <(Offset, Offset, Offset)>[
            (Offset(232, 200), Offset(216, 218), Offset(194, 216)),
            (Offset(122, 396), Offset(142, 402), Offset(158, 388)),
            (Offset(248, 588), Offset(228, 604), Offset(206, 596)),
          ][i],
        ),
    ],
    <Widget>[
      phone('model'),
      Positioned(
        left: 22,
        top: 480,
        child: _CutOut(
          shots['model_card']!,
          width: 300,
          radius: 16,
          color: _theme.colorScheme.secondaryContainer,
        ),
      ),
      _Headline(texts.model),
      _Remark(
        texts.noCloud,
        icon: PhosphorIconsBold.cloudSlash,
        at: const Offset(222, 206),
      ),
    ],
    <Widget>[
      Positioned(
        left: _phoneAt.dx,
        top: 100,
        width: _phoneWidth,
        height: 600,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(_phoneRadius),
            boxShadow: const <BoxShadow>[
              BoxShadow(color: Colors.white, blurRadius: 6, spreadRadius: 1),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_phoneRadius),
            child: Stack(
              children: <Widget>[
                for (final (int column, List<String> names)
                    in const <List<String>>[
                      <String>['measurements', 'theme', 'about'],
                      <String>['home_plum', 'stats_fire', 'home_forest'],
                      <String>['stats_forest', 'settings', 'chart'],
                    ].indexed)
                  for (final (int row, String name) in names.indexed)
                    Positioned(
                      left: const <double>[-41, 87, 215][column],
                      top:
                          const <double>[-138, -22, -170][column] + 272.0 * row,
                      width: 116,
                      height: 260,
                      child: FittedBox(
                        child: _Phone.shot(
                          shots[name]!,
                          statusColor:
                              const <String>{
                                'home_plum',
                                'settings',
                                'stats_forest',
                              }.contains(name)
                              ? Colors.white
                              : Colors.black,
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
      _Headline(texts.looks),
    ],
    <Widget>[
      Positioned(
        left: _phoneAt.dx,
        top: _phoneAt.dy,
        child: _Phone(
          height: 600,
          child: ColoredBox(
            color: _theme.colorScheme.surface,
            child: Stack(
              children: <Widget>[
                for (final (
                      int i,
                      ({String art, double top, double height}) card,
                    )
                    in const <({String art, double top, double height})>[
                      (art: 'languages', top: 58, height: 243),
                      (art: 'units', top: 342, height: 67),
                      (art: 'dates', top: 450, height: 80),
                    ].indexed) ...<Widget>[
                  Positioned(
                    left: 11.5,
                    top: 0,
                    child: Baseline(
                      baseline: card.top - 10,
                      baselineType: TextBaseline.alphabetic,
                      child: Text(
                        texts.settings[i],
                        style: TextStyle(
                          color: _theme.colorScheme.primary,
                          fontSize: 23,
                          fontVariations: const <ui.FontVariation>[
                            ui.FontVariation('wght', 800),
                            ui.FontVariation('slnt', -10),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 11.5,
                    top: card.top,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CustomPaint(
                        size: Size(268, card.height),
                        painter: _ArtPainter(sources.art[card.art]!),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      _Headline(texts.more),
      Positioned(
        left: 88,
        top: 478,
        child: _Postcard(texts.thanks, logo: sources.logo),
      ),
    ],
  ];
}

/// The PNG of what [boundary] shows, without the alpha channel that dart:ui
/// always writes and the stores do not take.
Future<Uint8List> _toPng(RenderRepaintBoundary boundary) async {
  final ui.Image image = await boundary.toImage(pixelRatio: _pixelRatio);
  final ByteData bytes = (await image.toByteData())!;
  return img.encodePng(
    img.Image.fromBytes(
      width: image.width,
      height: image.height,
      bytes: bytes.buffer,
      numChannels: 4,
    ).convert(numChannels: 3),
    level: 9,
  );
}

void main() {
  testWidgets('compose the store screenshots', (WidgetTester tester) async {
    tester.view
      ..physicalSize = _pageSize * _pixelRatio
      ..devicePixelRatio = _pixelRatio;
    // Shadows are drawn as outlines in tests.
    debugDisableShadows = false;
    await tester.runAsync(_loadFonts);

    for (final String language in _texts.keys) {
      final _Sources sources = (await tester.runAsync(
        () => _loadSources(language),
      ))!;
      for (final (int index, List<Widget> page) in _pages(sources).indexed) {
        final GlobalKey key = GlobalKey();
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: RepaintBoundary(
              key: key,
              child: DefaultTextStyle(
                style: const TextStyle(
                  fontFamily: 'packages/quantumphysique/RobotoFlex',
                ),
                child: CustomPaint(
                  painter: _ArtPainter(
                    sources.art['shapes']!,
                    skip: index * (_pageSize.width + _pageGap),
                  ),
                  child: Stack(fit: StackFit.expand, children: page),
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(() async {
          File('${_listingDir(language)}/${index + 1}.png').writeAsBytesSync(
            await _toPng(
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary,
            ),
          );
        });
      }
    }
    debugDisableShadows = true;
  });
}
