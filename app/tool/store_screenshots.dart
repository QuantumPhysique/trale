// Composes the images of the store listing: the phone screenshots, which are
// headlines and the artwork in tool/store/ around the shots captured by the
// store mode of integration_test/screenshots_test.dart, the feature graphic, and
// the header of the README.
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

/// Where the images of the listing in [language] lie.
String _listingDir(String language) =>
    '../fastlane/metadata/android/$language/images';

/// Size of a page; with [_pixelRatio], 1080 × 1920 px.
const Size _pageSize = Size(360, 640);

const double _pixelRatio = 3;

/// Size of the feature graphic; with [_featurePixelRatio], the 1024 × 500 px
/// that Google Play insists on.
const Size _featureSize = Size(512, 250);

/// Size of the header of the README; with [_featurePixelRatio], the 1280 × 640
/// px that GitHub recommends for a social preview.
const Size _headerSize = Size(640, 320);

const double _featurePixelRatio = 2;

/// Space the stores leave between two pages, which what runs on from one to
/// the next passes behind.
const double _pageGap = 12;

/// Where the phones stand on their pages.
const Offset _phoneAt = Offset(34.5, 138);

/// Width of a phone.
const double _phoneWidth = 291;

/// Corner radius of a phone.
const double _phoneRadius = 40;

/// Colour behind everything.
const Color _paper = Color(0xFFFFE6E7);

/// Colour of the headlines.
const Color _ink = Color(0xFF001C2B);

/// Theme of the app on most pages, which the artwork is drawn in too.
final ThemeData _theme = QPTheme(
  seedColor: QPCustomTheme.berry.seed,
  brightness: Brightness.light,
  schemeVariant: DynamicSchemeVariant.expressive,
).themeData;

/// A small shape in a heap: its centre, its size, its colours and how far it is
/// turned.
typedef _SmallShape = (
  RoundedPolygon shape,
  Offset at,
  double size,
  _Tone tone,
  double angle,
  IconData? icon,
);

/// Colour of a small shape and of the icon on it.
enum _Tone {
  peach,
  lime,
  blue,
  teal,
  brown;

  Color get fill => switch (this) {
    peach => _theme.colorScheme.secondaryContainer,
    lime => _theme.colorScheme.tertiaryContainer,
    blue => _theme.colorScheme.primaryContainer,
    teal => _theme.colorScheme.primary,
    brown => _theme.colorScheme.secondary,
  };

  Color get icon => switch (this) {
    peach => _shade(_theme.colorScheme.secondary),
    lime => _shade(_theme.colorScheme.tertiary),
    blue => _shade(_theme.colorScheme.primary),
    teal => _theme.colorScheme.onPrimary,
    brown => _theme.colorScheme.onSecondary,
  };

  Color _shade(Color ink) => Color.lerp(fill, ink, 0.4)!;
}

/// Lays out small shapes. Where they lie comes from a simulation that threw
/// them into a glass and closed every gap to the same 4 px.
List<Widget> _scatter(List<_SmallShape> shapes) => <Widget>[
  for (final (
        RoundedPolygon shape,
        Offset at,
        double size,
        _Tone tone,
        double angle,
        IconData? icon,
      )
      in shapes)
    _Shape(
      shape,
      at: at,
      size: size,
      color: tone.fill,
      angle: angle,
      icon: icon,
      iconColor: tone.icon,
    ),
];

/// Colour of the quietest shapes.
final Color _peach = _theme.colorScheme.secondaryContainer;

/// A line of a headline: its baseline and its text, with *emphasis*.
typedef _Line = ({double y, String text});

/// What a page reads, by language of the listing.
typedef _Texts = ({
  List<_Line> trend,
  String cake,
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
  String diaryName,
});

const Map<String, _Texts> _texts = <String, _Texts>{
  'en-US': (
    trend: <_Line>[
      (y: 67, text: '*State-of-the-art*'),
      (y: 97, text: 'weight prediction'),
    ],
    cake: 'just cake!',
    privacy: <String>['Ads', 'Tracking', 'Privacy'],
    target: <_Line>[(y: 59, text: 'Reach'), (y: 99, text: '*your goal*')],
    diary: <_Line>[(y: 59, text: 'More than'), (y: 97, text: 'just *numbers*')],
    worthIt: 'worth it!',
    goals: <_Line>[
      (y: 59, text: '*Lose*, *gain*'),
      (y: 97, text: 'or *maintain*'),
    ],
    goalNames: <String>[
      'a little\nlighter',
      'a little\nstronger',
      'just\nright',
    ],
    model: <_Line>[
      (y: 59, text: 'Learns from you,'),
      (y: 97, text: 'stays on *your phone*'),
    ],
    noCloud: 'no cloud needed',
    looks: <_Line>[(y: 62, text: 'Tailored to *your taste*')],
    more: <_Line>[(y: 82, text: '*Uniquely yours*')],
    settings: <String>['Language', 'Unit', 'Date settings'],
    diaryName: 'body weight diary',
  ),
  'de': (
    trend: <_Line>[
      (y: 67, text: '*State-of-the-art*'),
      (y: 97, text: 'Gewichtsvorhersage'),
    ],
    cake: 'nur Kuchen!',
    privacy: <String>['Werbung', 'Tracking', 'Privatsphäre'],
    target: <_Line>[(y: 59, text: 'Erreiche dein'), (y: 99, text: '*Ziel*')],
    diary: <_Line>[(y: 59, text: 'Mehr als'), (y: 97, text: 'nur *Zahlen*')],
    worthIt: 'war’s wert!',
    goals: <_Line>[
      (y: 59, text: '*Abnehmen*, *zunehmen*'),
      (y: 97, text: 'oder *halten*'),
    ],
    goalNames: <String>[
      'ein bisschen\nleichter',
      'ein bisschen\nstärker',
      'genau\nrichtig',
    ],
    model: <_Line>[
      (y: 59, text: 'Lernt von dir,'),
      (y: 97, text: 'bleibt *bei dir*'),
    ],
    noCloud: 'ganz ohne Cloud',
    looks: <_Line>[
      (y: 44, text: '*Ganz nach deinem*'),
      (y: 75, text: '*Geschmack*'),
    ],
    more: <_Line>[(y: 82, text: '*Und vieles mehr*')],
    settings: <String>['Sprache', 'Einheit', 'Datum'],
    diaryName: 'Gewichtstagebuch',
  ),
};

/// Everything the pages of one language are made of.
class _Sources {
  const _Sources({required this.texts, required this.shots, required this.art});

  final _Texts texts;

  /// The captured shots by name.
  final Map<String, ui.Image> shots;

  /// The artwork by name.
  final Map<String, ui.Picture> art;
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
  final Uint8List hand = File('$_artDir/Caveat-Bold.ttf').readAsBytesSync();
  await (FontLoader(
    'Caveat',
  )..addFont(Future<ByteData>.value(ByteData.sublistView(hand)))).load();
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
  return _Sources(texts: _texts[language]!, shots: shots, art: art);
}

/// Draws a [picture] of the artwork.
class _ArtPainter extends CustomPainter {
  const _ArtPainter(this.picture);

  final ui.Picture picture;

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..clipRect(Offset.zero & size)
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
    this.edge = 8,
  });

  final ui.Image shot;

  /// Width without the edge.
  final double width;

  /// Corner radius within the edge.
  final double radius;

  final Color color;

  /// Width of the edge.
  final double edge;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius + edge),
    ),
    child: Padding(
      padding: EdgeInsets.all(edge),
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

/// A shape of Material 3 Expressive around [at], turned by [angle] degrees,
/// with an [icon] on it.
class _Shape extends StatelessWidget {
  const _Shape(
    this.shape, {
    required this.at,
    required this.size,
    required this.color,
    this.angle = 0,
    this.icon,
    this.iconColor,
  });

  final RoundedPolygon shape;
  final Offset at;
  final double size;
  final Color color;
  final double angle;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) => Positioned.fromRect(
    rect: Rect.fromCircle(center: at, radius: size / 2),
    child: Transform.rotate(
      angle: angle * pi / 180,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: color,
          shape: MaterialShapeBorder(shape: shape),
        ),
        child: icon == null
            ? null
            : Icon(icon, size: size * 0.46, color: iconColor),
      ),
    ),
  );
}

/// The shapes behind the pages, which run on from one page to the next, moved
/// to the left by [skip].
List<Widget> _backdrop({required double skip}) {
  final ColorScheme colors = _theme.colorScheme;
  return <Widget>[
    for (final (
          RoundedPolygon shape,
          Offset at,
          double size,
          Color color,
          double angle,
        )
        in <(RoundedPolygon, Offset, double, Color, double)>[
          (MaterialShapes.sunny, const Offset(6, 560), 128, _peach, 8),
          (
            MaterialShapes.softBurst,
            const Offset(362, 150),
            124,
            colors.tertiaryContainer,
            10,
          ),
          (MaterialShapes.clover4Leaf, const Offset(716, 22), 96, _peach, 20),
          (
            MaterialShapes.cookie7Sided,
            const Offset(722, 292),
            136,
            colors.primaryContainer,
            12,
          ),
          (
            MaterialShapes.cookie4Sided,
            const Offset(728, 540),
            120,
            _peach,
            24,
          ),
          (
            MaterialShapes.gem,
            const Offset(1106, 128),
            112,
            colors.tertiaryContainer,
            -14,
          ),
          (MaterialShapes.sunny, const Offset(1108, 560), 120, _peach, 0),
          (
            MaterialShapes.cookie12Sided,
            const Offset(1484, 152),
            128,
            colors.primaryContainer,
            0,
          ),
          (
            MaterialShapes.pentagon,
            const Offset(1482, 470),
            130,
            colors.tertiaryContainer,
            18,
          ),
          (
            MaterialShapes.clover8Leaf,
            const Offset(1850, 262),
            112,
            colors.primaryContainer,
            0,
          ),
          (
            MaterialShapes.cookie6Sided,
            const Offset(1846, 540),
            136,
            colors.tertiaryContainer,
            10,
          ),
          (MaterialShapes.cookie9Sided, const Offset(2230, 44), 128, _peach, 0),
          (
            MaterialShapes.ghostish,
            const Offset(2226, 300),
            118,
            colors.primaryContainer,
            -24,
          ),
          (
            MaterialShapes.softBurst,
            const Offset(2594, 18),
            124,
            colors.tertiaryContainer,
            0,
          ),
          (MaterialShapes.sunny, const Offset(2598, 330), 116, _peach, 10),
          (
            MaterialShapes.cookie7Sided,
            const Offset(2602, 560),
            136,
            colors.primaryContainer,
            0,
          ),
          (
            MaterialShapes.triangle,
            const Offset(2946, 44),
            88,
            colors.primaryContainer,
            30,
          ),
          (
            MaterialShapes.clover4Leaf,
            const Offset(2944, 260),
            110,
            _peach,
            16,
          ),
        ])
      _Shape(
        shape,
        at: at.translate(-skip, 0),
        size: size,
        color: color,
        angle: angle,
      ),
  ];
}

/// The red pen, for the day with cake only.
const Color _red = Color(0xFFF0654A);

/// Draws a ring as a pen does, its end past its start.
class _RingPainter extends CustomPainter {
  const _RingPainter({this.width = 3});

  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final Path ring = Path();
    for (int i = 0; i <= 80; i++) {
      final double turn = -2.2 + 2 * pi * 1.09 * i / 80;
      final double reach = 0.5 + 0.045 * i / 80 + 0.012 * sin(3 * turn);
      final Offset at = Offset(
        size.width * (0.5 + reach * cos(turn)),
        size.height * (0.5 + reach * sin(turn) * 0.95),
      );
      i == 0 ? ring.moveTo(at.dx, at.dy) : ring.lineTo(at.dx, at.dy);
    }
    canvas.drawPath(
      ring,
      Paint()
        ..color = _red
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => false;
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
                  children: <InlineSpan>[
                    for (final (int i, String text)
                        in line.text.split('*').indexed)
                      TextSpan(text: text, style: i.isOdd ? _sporty : null),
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

final TextStyle _sporty = _theme.textTheme.sporty.displayLarge!.copyWith(
  color: _ink,
  fontSize: 33,
  letterSpacing: 0,
);

/// Something written by hand across a page: a [text] around [at], turned by
/// [angle] degrees, and an arrow from the first to the last of three points,
/// bent towards the second.
class _Remark extends StatelessWidget {
  const _Remark(
    this.text, {
    required this.at,
    this.size = 25,
    this.angle = -4,
    this.arrow,
    this.icon,
  });

  final String text;
  final Offset at;
  final double size;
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
              Text(
                text,
                textAlign: TextAlign.center,
                style: _hand.copyWith(fontSize: size),
              ),
              if (icon != null)
                Icon(icon, size: size * 1.12, color: _hand.color),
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
                    (true, false) => _sporty,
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

/// The tilted phone that runs on from the first page to the second, placed on
/// the second one.
Widget _tiltedPhone(_Sources sources, {required int page}) => Positioned(
  left: -63 + (1 - page) * (_pageSize.width + _pageGap),
  top: 213,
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
        at: const Offset(228, 398),
        arrow: const (Offset(276, 410), Offset(284, 426), Offset(268, 440)),
      ),
      const Positioned(
        left: 238,
        top: 443,
        child: CustomPaint(size: Size(25, 24), painter: _RingPainter()),
      ),
    ],
    <Widget>[_tiltedPhone(sources, page: 1), _Shares(texts.privacy)],
    <Widget>[
      phone('stats', achieved: true),
      // Covers the numbers of the cards behind it whole or not at all.
      _Shape(
        MaterialShapes.cookie9Sided,
        at: const Offset(239, 446),
        size: 236,
        color: _theme.colorScheme.primaryContainer,
      ),
      Positioned(
        left: 131,
        top: 338,
        child: CustomPaint(
          size: const Size.square(216),
          painter: _ShotPainter(shots['reached']!),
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
        left: 26,
        top: 556,
        child: _CutOut(
          shots['diary_card']!,
          width: 296,
          radius: 12,
          edge: 6,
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
        bottom: 81,
        child: _CutOut(
          shots['model_card']!,
          width: 300,
          radius: 16,
          color: _theme.colorScheme.secondaryContainer,
        ),
      ),
      _Headline(texts.model),
      _Remark(texts.noCloud, at: const Offset(222, 206)),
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
                        style: _sporty.copyWith(
                          color: _theme.colorScheme.primary,
                          fontSize: 25,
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
    ],
  ];
}

/// The name of the app, on a baseline that starts at [at], and below it the
/// [diaryName].
List<Widget> _title(String diaryName, Offset at) => <Widget>[
  for (final (String text, Offset start, TextStyle style)
      in <(String, Offset, TextStyle)>[
        (
          'trale',
          at,
          _theme.textTheme.sporty.displayLarge!.copyWith(
            color: _ink,
            fontSize: 100,
            letterSpacing: 0,
          ),
        ),
        (diaryName, at + const Offset(5, 30), _plain.copyWith(fontSize: 24)),
      ])
    Positioned(
      left: start.dx,
      top: 0,
      child: Baseline(
        baseline: start.dy,
        baselineType: TextBaseline.alphabetic,
        child: Text(text, softWrap: false, style: style),
      ),
    ),
];

/// Draws a [trend] over the [measurements] on its band, in the colours of the
/// chart of the app and in the shapes that it can draw them in.
class _TrendPainter extends CustomPainter {
  const _TrendPainter({
    required this.trend,
    required this.measurements,
    required this.band,
    required this.dot,
  });

  final List<Offset> trend;
  final List<Offset> measurements;

  /// Height of the band.
  final double band;

  /// Size of a measurement.
  final double dot;

  static final List<RoundedPolygon> _shapes = <RoundedPolygon>[
    MaterialShapes.cookie6Sided,
    MaterialShapes.clover4Leaf,
    MaterialShapes.gem,
    MaterialShapes.cookie4Sided,
    MaterialShapes.pentagon,
    MaterialShapes.triangle,
    MaterialShapes.pill,
    MaterialShapes.softBurst,
    MaterialShapes.diamond,
    MaterialShapes.sunny,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final ColorScheme colors = _theme.colorScheme;
    final Path curve = Path()..moveTo(trend.first.dx, trend.first.dy);
    // Catmull-Rom: every point is left in the direction of its neighbours.
    for (int i = 0; i < trend.length - 1; i++) {
      final Offset from = trend[i];
      final Offset to = trend[i + 1];
      final Offset leave = from + (to - trend[max(0, i - 1)]) / 6;
      final Offset reach =
          to - (trend[min(trend.length - 1, i + 2)] - from) / 6;
      curve.cubicTo(leave.dx, leave.dy, reach.dx, reach.dy, to.dx, to.dy);
    }
    canvas.drawPath(
      curve,
      Paint()
        ..color = colors.secondaryContainer
        ..style = PaintingStyle.stroke
        ..strokeWidth = band,
    );
    final Color measurement = Color.lerp(
      colors.secondaryContainer,
      colors.primary,
      0.7,
    )!;
    for (final (int i, Offset at) in measurements.indexed) {
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(i * 0.7)
        ..drawPath(
          MaterialShapeBorder(
            shape: _shapes[i % _shapes.length],
          ).getOuterPath(Rect.fromCircle(center: Offset.zero, radius: dot / 2)),
          Paint()..color = measurement,
        )
        ..restore();
    }
    canvas.drawPath(
      curve,
      Paint()
        ..color = colors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(_TrendPainter oldDelegate) => false;
}

/// The feature graphic: the app, next to a heap of shapes.
List<Widget> _feature(_Sources sources) => <Widget>[
  ..._scatter(<_SmallShape>[
    (
      MaterialShapes.circle,
      const Offset(249.1, 237.1),
      18.3,
      _Tone.peach,
      0,
      null,
    ),
    (
      MaterialShapes.softBurst,
      const Offset(47.6, 233.6),
      26,
      _Tone.teal,
      8,
      null,
    ),
    (
      MaterialShapes.diamond,
      const Offset(114.7, 239.2),
      18,
      _Tone.peach,
      69,
      null,
    ),
    (
      MaterialShapes.clover4Leaf,
      const Offset(188.9, 232.9),
      27.8,
      _Tone.lime,
      -2,
      null,
    ),
    (MaterialShapes.fan, const Offset(271.3, 237.2), 17.8, _Tone.blue, 2, null),
    (
      MaterialShapes.oval,
      const Offset(85.4, 232),
      37.3,
      _Tone.lime,
      32,
      PhosphorIconsBold.egg,
    ),
    (
      MaterialShapes.cookie9Sided,
      const Offset(17.5, 233.2),
      27.8,
      _Tone.lime,
      0,
      PhosphorIconsBold.bowlFood,
    ),
    (
      MaterialShapes.cookie12Sided,
      const Offset(79.4, 199.1),
      32.8,
      _Tone.blue,
      2,
      PhosphorIconsBold.scales,
    ),
    (
      MaterialShapes.cookie6Sided,
      const Offset(158.9, 233.3),
      28.3,
      _Tone.peach,
      -24,
      PhosphorIconsBold.trendDown,
    ),
    (
      MaterialShapes.verySunny,
      const Offset(130.8, 218.4),
      33,
      _Tone.blue,
      9,
      PhosphorIconsBold.carrot,
    ),
    (
      MaterialShapes.slanted,
      const Offset(43, 201.2),
      34.9,
      _Tone.peach,
      78,
      null,
    ),
    (
      MaterialShapes.pentagon,
      const Offset(168.6, 203.8),
      33,
      _Tone.blue,
      24,
      PhosphorIconsBold.orangeSlice,
    ),
    (
      MaterialShapes.cookie7Sided,
      const Offset(259.5, 207.4),
      38.8,
      _Tone.lime,
      -19,
      PhosphorIconsBold.barbell,
    ),
    (
      MaterialShapes.triangle,
      const Offset(17.2, 208.7),
      23.2,
      _Tone.blue,
      15,
      null,
    ),
    (
      MaterialShapes.square,
      const Offset(220.7, 231.3),
      29.2,
      _Tone.blue,
      -3,
      PhosphorIconsBold.mountains,
    ),
    (
      MaterialShapes.sunny,
      const Offset(113.2, 189.8),
      31.9,
      _Tone.brown,
      -5,
      PhosphorIconsBold.heart,
    ),
    (
      MaterialShapes.bun,
      const Offset(207, 193.3),
      41,
      _Tone.peach,
      -14,
      PhosphorIconsBold.bicycle,
    ),
    (
      MaterialShapes.clamShell,
      const Offset(144.1, 194.6),
      20.5,
      _Tone.peach,
      82,
      null,
    ),
  ]),
  for (final (
        String shot,
        Color statusColor,
        Offset at,
        double width,
        double angle,
      )
      in const <(String, Color, Offset, double, double)>[
        ('home_plum', Colors.white, Offset(376, 46), 132, 9),
        ('home', Colors.black, Offset(272, 24), 146, -5),
      ])
    Positioned(
      left: at.dx,
      top: at.dy,
      width: width,
      child: Transform.rotate(
        angle: angle * pi / 180,
        child: FittedBox(
          child: _Glow(
            child: _Phone.shot(sources.shots[shot]!, statusColor: statusColor),
          ),
        ),
      ),
    ),
  ..._title(sources.texts.diaryName, const Offset(34, 98)),
];

/// The header of the README: how the app came about, with a trend that leads
/// into the app.
List<Widget> _header(_Sources sources) => <Widget>[
  ..._scatter(<_SmallShape>[
    (
      MaterialShapes.cookie9Sided,
      const Offset(250.6, 299.2),
      33.5,
      _Tone.lime,
      -11,
      PhosphorIconsBold.avocado,
    ),
    (
      MaterialShapes.clover4Leaf,
      const Offset(405.6, 300),
      33,
      _Tone.peach,
      0,
      null,
    ),
    (
      MaterialShapes.clover8Leaf,
      const Offset(156, 302.9),
      27.6,
      _Tone.peach,
      -17,
      PhosphorIconsBold.personSimpleRun,
    ),
    (
      MaterialShapes.cookie7Sided,
      const Offset(356.1, 299.9),
      33.3,
      _Tone.blue,
      -9,
      PhosphorIconsBold.egg,
    ),
    (
      MaterialShapes.triangle,
      const Offset(381.1, 311.1),
      18.3,
      _Tone.lime,
      1,
      null,
    ),
    (
      MaterialShapes.oval,
      const Offset(236.1, 271.3),
      29.6,
      _Tone.blue,
      -5,
      PhosphorIconsBold.bowlFood,
    ),
    (
      MaterialShapes.pill,
      const Offset(319, 301.2),
      34,
      _Tone.lime,
      38,
      PhosphorIconsBold.bicycle,
    ),
    (
      MaterialShapes.verySunny,
      const Offset(218, 302.5),
      28.6,
      _Tone.peach,
      16,
      PhosphorIconsBold.orangeSlice,
    ),
    (
      MaterialShapes.gem,
      const Offset(186.3, 300.6),
      29.3,
      _Tone.blue,
      -60,
      null,
    ),
    (
      MaterialShapes.slanted,
      const Offset(284.1, 303),
      28,
      _Tone.peach,
      84,
      null,
    ),
    (
      MaterialShapes.softBurst,
      const Offset(53.7, 300.3),
      32.3,
      _Tone.peach,
      -6,
      PhosphorIconsBold.pizza,
    ),
    (
      MaterialShapes.puffy,
      const Offset(130.7, 292.9),
      20.1,
      _Tone.blue,
      18,
      null,
    ),
    (
      MaterialShapes.cookie6Sided,
      const Offset(85.6, 302.6),
      28.2,
      _Tone.lime,
      -1,
      PhosphorIconsBold.scales,
    ),
    (
      MaterialShapes.oval,
      const Offset(19.3, 306.3),
      26.9,
      _Tone.teal,
      46,
      null,
    ),
    (
      MaterialShapes.square,
      const Offset(378.9, 272.3),
      31.5,
      _Tone.lime,
      41,
      PhosphorIconsBold.fish,
    ),
    (
      MaterialShapes.semiCircle,
      const Offset(204.1, 279.1),
      27.9,
      _Tone.lime,
      -176,
      null,
    ),
    (MaterialShapes.fan, const Offset(113.4, 305), 22, _Tone.peach, 0, null),
    (
      MaterialShapes.slanted,
      const Offset(307.4, 267.1),
      32,
      _Tone.blue,
      80,
      null,
    ),
    (
      MaterialShapes.cookie6Sided,
      const Offset(271.8, 270.4),
      35.1,
      _Tone.brown,
      14,
      PhosphorIconsBold.heart,
    ),
    (
      MaterialShapes.pentagon,
      const Offset(342, 267.7),
      33.8,
      _Tone.peach,
      7,
      PhosphorIconsBold.sneakerMove,
    ),
    (
      MaterialShapes.cookie6Sided,
      const Offset(605.5, 302),
      31.6,
      _Tone.lime,
      -30,
      null,
    ),
    (
      MaterialShapes.bun,
      const Offset(616.9, 267.3),
      35.1,
      _Tone.peach,
      11,
      PhosphorIconsBold.ruler,
    ),
    (
      MaterialShapes.clover4Leaf,
      const Offset(622.3, 232.8),
      27.3,
      _Tone.lime,
      13,
      PhosphorIconsBold.barbell,
    ),
    (
      MaterialShapes.clamShell,
      const Offset(626, 208.8),
      21.1,
      _Tone.blue,
      12,
      null,
    ),
    (
      MaterialShapes.ghostish,
      const Offset(592.9, 213.9),
      35.3,
      _Tone.peach,
      24,
      null,
    ),
    (
      MaterialShapes.oval,
      const Offset(615.4, 186),
      30.6,
      _Tone.peach,
      42,
      PhosphorIconsBold.mountains,
    ),
    (
      MaterialShapes.gem,
      const Offset(619.4, 154),
      35,
      _Tone.blue,
      25,
      PhosphorIconsBold.carrot,
    ),
    (
      MaterialShapes.pill,
      const Offset(617, 118.6),
      36.2,
      _Tone.peach,
      33,
      PhosphorIconsBold.pepper,
    ),
    (
      MaterialShapes.cookie4Sided,
      const Offset(619.8, 82.9),
      36.8,
      _Tone.lime,
      1,
      PhosphorIconsBold.trendDown,
    ),
    (
      MaterialShapes.clover8Leaf,
      const Offset(612.2, 46.3),
      36.5,
      _Tone.peach,
      0,
      null,
    ),
    (
      MaterialShapes.square,
      const Offset(629.8, 296.7),
      10.8,
      _Tone.blue,
      3,
      null,
    ),
    (
      MaterialShapes.cookie6Sided,
      const Offset(598.1, 244.7),
      10.1,
      _Tone.blue,
      28,
      null,
    ),
  ]),
  const Positioned.fill(
    child: CustomPaint(
      painter: _TrendPainter(
        trend: <Offset>[
          Offset(-20, 238),
          Offset(30, 240),
          Offset(70, 237),
          Offset(130, 222),
          Offset(200, 197),
          Offset(270, 178),
          Offset(330, 171),
          Offset(372, 184),
          Offset(420, 225),
        ],
        measurements: <Offset>[
          Offset(13, 259),
          Offset(25, 264),
          Offset(34, 257),
          Offset(44, 242),
          Offset(56, 253),
          Offset(65, 238),
          Offset(76, 230),
          Offset(88, 221),
          Offset(119, 223),
          Offset(128, 211),
          Offset(138, 205),
          Offset(151, 196),
          Offset(181, 196),
          Offset(190, 189),
          Offset(201, 208),
          Offset(224, 185),
          Offset(231, 202),
          Offset(253, 167),
          Offset(264, 180),
          Offset(286, 190),
          Offset(294, 165),
          Offset(306, 173),
          Offset(315, 163),
          Offset(325, 168),
          Offset(337, 181),
          Offset(346, 208),
          Offset(357, 169),
          Offset(367, 196),
          Offset(378, 186),
          Offset(388, 194),
          Offset(400, 201),
        ],
        band: 48,
        dot: 13.5,
      ),
    ),
  ),
  ..._title(sources.texts.diaryName, const Offset(40, 102)),
  Positioned(
    left: 412,
    top: 47,
    width: 190,
    child: FittedBox(child: _Glow(child: _Phone.shot(sources.shots['home']!))),
  ),
  const Positioned(
    left: 542,
    top: 243,
    child: CustomPaint(size: Size(22, 21), painter: _RingPainter(width: 2.4)),
  ),
  _Remark(sources.texts.cake, size: 21, at: const Offset(552, 220)),
  const _Remark(
    'gyms closed',
    size: 24,
    at: Offset(108, 180),
    arrow: (Offset(52, 184), Offset(36, 188), Offset(43, 209)),
  ),
  const _Remark(
    'so we built\ntrale',
    size: 24,
    at: Offset(358, 108),
    arrow: (Offset(385, 128), Offset(389, 144), Offset(369, 158)),
  ),
];

/// Writes [children] to [file], as a PNG without the
/// alpha channel that dart:ui always writes and the stores do not take.
Future<void> _compose(
  WidgetTester tester,
  String file, {
  required List<Widget> children,
  required Size size,
  required double pixelRatio,
}) async {
  tester.view
    ..physicalSize = size * pixelRatio
    ..devicePixelRatio = pixelRatio;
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
          child: ColoredBox(
            color: _paper,
            child: Stack(fit: StackFit.expand, children: children),
          ),
        ),
      ),
    ),
  );
  await tester.runAsync(() async {
    final ui.Image image =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: pixelRatio);
    final ByteData bytes = (await image.toByteData())!;
    File(file).writeAsBytesSync(
      img.encodePng(
        img.Image.fromBytes(
          width: image.width,
          height: image.height,
          bytes: bytes.buffer,
          numChannels: 4,
        ).convert(numChannels: 3),
        level: 9,
      ),
    );
  });
}

void main() {
  testWidgets('compose the images of the store listing', (
    WidgetTester tester,
  ) async {
    // Shadows are drawn as outlines in tests.
    debugDisableShadows = false;
    await tester.runAsync(_loadFonts);

    for (final String language in _texts.keys) {
      final _Sources sources = (await tester.runAsync(
        () => _loadSources(language),
      ))!;
      for (final (int index, List<Widget> page) in _pages(sources).indexed) {
        await _compose(
          tester,
          '${_listingDir(language)}/phoneScreenshots/${index + 1}.png',
          children: <Widget>[
            ..._backdrop(skip: index * (_pageSize.width + _pageGap)),
            ...page,
          ],
          size: _pageSize,
          pixelRatio: _pixelRatio,
        );
      }
      await _compose(
        tester,
        '${_listingDir(language)}/featureGraphic.png',
        children: _feature(sources),
        size: _featureSize,
        pixelRatio: _featurePixelRatio,
      );
    }
    final _Sources sources = (await tester.runAsync(
      () => _loadSources('en-US'),
    ))!;
    await _compose(
      tester,
      '../.github/readme_header.png',
      children: _header(sources),
      size: _headerSize,
      pixelRatio: _featurePixelRatio,
    );
    debugDisableShadows = true;
  });
}
