import 'package:flutter_test/flutter_test.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/unit_precision.dart';
import 'package:trale/core/units.dart';

void main() {
  group('TraleUnit.doubleToPrecision', () {
    test('rounds to unit default ticks', () {
      // kg: ticksPerStep = 10, so rounds to 0.1
      const TraleUnitPrecision p = TraleUnitPrecision.unitDefault;
      expect(TraleUnit.kg.doubleToPrecision(70.15, p), closeTo(70.2, 0.001));
      expect(TraleUnit.kg.doubleToPrecision(70.14, p), closeTo(70.1, 0.001));
    });

    test('rounds with double precision (0.05)', () {
      const TraleUnitPrecision p = TraleUnitPrecision.double;
      expect(TraleUnit.kg.doubleToPrecision(70.13, p), closeTo(70.15, 0.001));
      expect(TraleUnit.kg.doubleToPrecision(70.12, p), closeTo(70.10, 0.001));
    });
  });

  group('TraleUnit.weightToString', () {
    test('converts kg to lb', () {
      // 1 lb = 0.45359237 kg, so 45.359237 kg = 100 lb
      final String result = TraleUnit.lb.weightToString(
        45.359237,
        TraleUnitPrecision.unitDefault,
      );
      expect(result, '100.0 lb');
    });

    test('converts kg to st', () {
      // 1 st = 6.35029318 kg, so 63.5029318 kg = 10 st
      final String result = TraleUnit.st.weightToString(
        63.5029318,
        TraleUnitPrecision.unitDefault,
      );
      expect(result, '10.00 st');
    });

    test('drops only the zeros ending the decimals', () {
      String trimmed(double lb) => TraleUnit.lb.weightToString(
        lb * TraleUnit.lb.scaling,
        TraleUnitPrecision.unitDefault,
        trailingZeros: false,
      );
      expect(trimmed(100), '100 lb');
      expect(trimmed(180.5), '180.5 lb');
    });
  });

  group('TraleUnitHeight.heightToString', () {
    test('metric returns cm integer', () {
      expect(TraleUnitHeight.metric.heightToString(175.0), '175');
      expect(TraleUnitHeight.metric.heightToString(180.5), '180');
    });

    test('imperial returns feet and inches', () {
      // 175 cm = 68.8976 inches = 5'9"
      expect(TraleUnitHeight.imperial.heightToString(175.0), '5\'9"');
    });

    test('imperial handles exact foot boundary', () {
      // 12 inches = 1 foot, so when inches rounds to 12
      // 182.88 cm = 72 inches = 6'0"
      expect(TraleUnitHeight.imperial.heightToString(182.88), '6\'0"');
    });
  });

  group('TraleUnitHeight.parseHeight', () {
    test('metric parses numeric string', () {
      expect(TraleUnitHeight.metric.parseHeight('175'), 175.0);
      expect(TraleUnitHeight.metric.parseHeight('180.5'), 180.5);
    });

    test('imperial parses various formats', () {
      // 5'11" format
      final double? h1 = TraleUnitHeight.imperial.parseHeight('5\'11"');
      expect(h1, closeTo((5 * 12 + 11) * 2.54, 0.01));

      // 5'11 format (no trailing quote)
      final double? h2 = TraleUnitHeight.imperial.parseHeight('5\'11');
      expect(h2, closeTo((5 * 12 + 11) * 2.54, 0.01));

      // 5 11 format (space separated)
      final double? h3 = TraleUnitHeight.imperial.parseHeight('5 11');
      expect(h3, closeTo((5 * 12 + 11) * 2.54, 0.01));
    });

    test('imperial rejects inches >= 12', () {
      expect(TraleUnitHeight.imperial.parseHeight('5\'12"'), isNull);
    });

    test('imperial returns null for invalid input', () {
      expect(TraleUnitHeight.imperial.parseHeight('abc'), isNull);
    });
  });

  group('TraleUnit.parseWeight', () {
    const TraleUnitPrecision p = TraleUnitPrecision.unitDefault;

    test('parses a plain decimal', () {
      expect(TraleUnit.kg.parseWeight('75.4', p), closeTo(75.4, 0.001));
    });

    test('accepts comma as decimal separator', () {
      expect(TraleUnit.kg.parseWeight('75,4', p), closeTo(75.4, 0.001));
    });

    test('ignores surrounding whitespace', () {
      expect(TraleUnit.kg.parseWeight('  75.4 ', p), closeTo(75.4, 0.001));
    });

    test('returns null for non numeric input', () {
      expect(TraleUnit.kg.parseWeight('', p), isNull);
      expect(TraleUnit.kg.parseWeight('abc', p), isNull);
      expect(TraleUnit.kg.parseWeight('.', p), isNull);
    });

    test('snaps onto the tick grid of the unit', () {
      // kg: ticksPerStep = 10, so 0.1 steps
      expect(TraleUnit.kg.parseWeight('75.44', p), closeTo(75.4, 0.001));
      // st: ticksPerStep = 20, so 0.05 steps
      expect(TraleUnit.st.parseWeight('12.53', p), closeTo(12.55, 0.001));
    });

    test('snaps onto an explicit ruler grid', () {
      // A ruler with 0.1 steps cannot show 75.15, so it must not be returned
      // even when the precision setting would allow two decimals.
      expect(
        TraleUnit.kg.parseWeight('75.15', TraleUnitPrecision.double, grid: 10),
        closeTo(75.2, 0.001),
      );
    });

    test('holds input at the bottom of the ruler', () {
      expect(TraleUnit.kg.parseWeight('0', p), closeTo(minWeightKg, 0.001));
      expect(TraleUnit.lb.parseWeight('0', p), closeTo(minWeightKg, 0.001));
    });

    test('keeps values above the field width, as the ruler has no top', () {
      // The ruler scrolls past any weight, so typing must reach there too;
      // only the number of digits the field holds limits what can be typed.
      expect(TraleUnit.kg.parseWeight('9999', p), closeTo(9999, 0.001));
      expect(TraleUnit.lb.parseWeight('9999', p), closeTo(9999, 0.001));
    });
  });
}
