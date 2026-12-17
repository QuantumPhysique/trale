part of '../preferences.dart';

/// Extension grouping unit_prefs settings on [Preferences].
extension UnitPrefsExtension on Preferences {
  /// get unit mode
  TraleUnit get unit => prefs.getString('unit')!.toTraleUnit()!;

  /// set unit mode
  set unit(TraleUnit unit) => prefs.setString('unit', unit.name);

  /// get unit precision
  TraleUnitPrecision get unitPrecision =>
      prefs.getString('unitPrecision')!.toTraleUnitPrecision()!;

  /// set unit mode
  set unitPrecision(TraleUnitPrecision precision) =>
      prefs.setString('unitPrecision', precision.name);

  /// get height unit mode
  TraleUnitHeight get heightUnit =>
      prefs.getString('heightUnit')!.toTraleUnitHeight()!;

  /// set height unit mode
  set heightUnit(TraleUnitHeight heightUnit) =>
      prefs.setString('heightUnit', heightUnit.name);

  /// get interpolation strength mode
  InterpolStrength get interpolStrength =>
      prefs.getString('interpolStrength')!.toInterpolStrength()!;

  /// set interpolation strength mode
  set interpolStrength(InterpolStrength strength) =>
      prefs.setString('interpolStrength', strength.name);

  /// Whether the curve comes from the physiological model instead of the
  /// Gaussian interpolation.
  bool get physiologicalModel => prefs.getBool('physiologicalModel')!;

  /// set whether the curve comes from the physiological model
  set physiologicalModel(bool enabled) =>
      prefs.setBool('physiologicalModel', enabled);

  /// Whether the physiological model's strength follows the phase instead of
  /// [interpolStrength].
  bool get autoStrength => prefs.getBool('autoStrength')!;

  /// set whether the physiological model's strength follows the phase
  set autoStrength(bool enabled) => prefs.setBool('autoStrength', enabled);

  /// The amplitudes and the scale error learned from the user's diary, null
  /// before the first refit.
  SmoothingState? get smoothingState {
    final double? week = prefs.getDouble('smoothingWeekAmplitude');
    if (week == null) {
      return null;
    }
    return SmoothingState(
      weekAmplitude: week,
      waterAmplitude: prefs.getDouble('smoothingWaterAmplitude')!,
      scaleErrorKg: prefs.getDouble('smoothingScaleErrorKg')!,
    );
  }

  /// set the amplitudes and the scale error learned from the user's diary
  set smoothingState(SmoothingState? state) {
    if (state == null) {
      prefs.remove('smoothingWeekAmplitude');
      prefs.remove('smoothingWaterAmplitude');
      prefs.remove('smoothingScaleErrorKg');
      return;
    }
    prefs.setDouble('smoothingWeekAmplitude', state.weekAmplitude);
    prefs.setDouble('smoothingWaterAmplitude', state.waterAmplitude);
    prefs.setDouble('smoothingScaleErrorKg', state.scaleErrorKg);
  }

  /// Days with measurements at the last refit of [smoothingState].
  int get smoothingFittedDays => prefs.getInt('smoothingFittedDays')!;

  /// set the days with measurements at the last refit
  set smoothingFittedDays(int days) =>
      prefs.setInt('smoothingFittedDays', days);

  /// The rates the automatic strength read on the user's measured days, in
  /// order.
  List<KnownRate> get knownRates => <KnownRate>[
    for (final String entry in prefs.getStringList('knownRates')!)
      KnownRate(
        date: DateTime.parse(entry.split(' ')[0]),
        weight: double.parse(entry.split(' ')[1]),
        rate: double.parse(entry.split(' ')[2]),
      ),
  ];

  /// set the rates the automatic strength read on the measured days
  set knownRates(List<KnownRate> rates) =>
      prefs.setStringList('knownRates', <String>[
        for (final KnownRate known in rates)
          <Object>[
            known.date.toIso8601String().substring(0, 10),
            known.weight,
            known.rate,
          ].join(' '),
      ]);
}
