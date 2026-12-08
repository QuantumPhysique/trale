import 'package:hive_ce/hive.dart';
import 'package:trale/core/constants.dart';

part 'measurement.g.dart';

/// Class for weight event
@HiveType(typeId: 0)
class Measurement {
  /// constructor
  Measurement({
    required double weight,
    required this.date,
    this.isMeasured = false,
    String? note,
  }) : assert(weight.isFinite, 'weight must be a finite number'),
       assert(weight > 0, 'weight must be positive'),
       weight =
           (weight * weightRoundingFactor).roundToDouble() /
           weightRoundingFactor,
       note = switch (note?.trim()) {
         final String trimmed when trimmed.isNotEmpty => trimmed,
         _ => null,
       };

  /// Parses a [Measurement] from an entry written by [toJson].
  ///
  /// Throws a [FormatException] if the date or weight is missing or invalid,
  /// or the note is no text.
  factory Measurement.fromJson(Map<String, dynamic> json) {
    if (json case {
      'date': final String dateString,
      'weight_kg': final num weightKg,
    }) {
      final DateTime? date = DateTime.tryParse(dateString);
      final double weight = weightKg.toDouble();
      final Object? note = json['note'];
      if (date != null && weight.isFinite && weight > 0 && note is String?) {
        return Measurement(
          weight: weight,
          date: date,
          isMeasured: true,
          note: note,
        );
      }
    }
    throw FormatException('Invalid measurement in backup: $json');
  }

  /// weight of measurement in kg, rounded by [weightRoundingFactor]
  @HiveField(0)
  final double weight;

  /// date of measurement
  @HiveField(1)
  final DateTime date;

  /// Note of the user, trimmed, null if there is none.
  @HiveField(2)
  final String? note;

  /// to store if measured
  final bool isMeasured;

  /// copy with applying change
  Measurement apply({
    double? weight,
    DateTime? date,
    bool? isMeasured,
    String? note,
  }) => Measurement(
    weight: weight ?? this.weight,
    date: date ?? this.date,
    isMeasured: isMeasured ?? this.isMeasured,
    note: note ?? this.note,
  );

  /// implement sorting entries by date
  /// comparator method
  int compareTo(Measurement other) => date.compareTo(other.date);

  /// check if identical
  bool isIdentical(Measurement other) =>
      (weight == other.weight) &&
      (date.difference(other.date).inMinutes.abs() <= 1);

  /// return day in milliseconds since epoch neglecting the hours, minutes
  int get dayInMs => DateTime(
    date.year,
    date.month,
    date.day,
    12, // use 1h offset to ignore jumps
  ).millisecondsSinceEpoch;

  /// return date in milliseconds
  int get dateInMs => date.millisecondsSinceEpoch;

  /// Entry of the backup file.
  ///
  /// The date is truncated to millisecond precision so that backups always
  /// use the same number of fractional digits.
  Map<String, Object> toJson() => <String, Object>{
    'date': DateTime.fromMillisecondsSinceEpoch(
      date.millisecondsSinceEpoch,
      isUtc: date.isUtc,
    ).toIso8601String(),
    'weight_kg': weight,
    'note': ?note,
  };

  /// Parses a [Measurement] from a line of a legacy `.txt` backup.
  ///
  /// Throws a [FormatException] if the line is malformed or contains
  /// an invalid weight or date.
  static Measurement fromString({required String line}) {
    final List<String> parts = line.split(' ');
    if (parts.length != 2) {
      throw FormatException(
        'Invalid measurement format (expected "<date> <weight>"): $line',
      );
    }
    final DateTime? date = DateTime.tryParse(parts[0]);
    if (date == null) {
      throw FormatException('Invalid date in measurement: ${parts[0]}');
    }
    final double? weight = double.tryParse(parts[1]);
    if (weight == null || !weight.isFinite || weight <= 0) {
      throw FormatException('Invalid weight in measurement: ${parts[1]}');
    }
    return Measurement(weight: weight, date: date, isMeasured: true);
  }

  /// compare method to use default sort method on list
  static int compare(Measurement a, Measurement b) => a.compareTo(b);
}

/// Class wrapping measurement with its hive key
class SortedMeasurement {
  /// constructor
  SortedMeasurement({required this.key, required this.measurement});

  /// Measurement object
  final Measurement measurement;

  /// Hive key
  final dynamic key;

  /// implement sorting entries by date
  /// comparator method
  int compareTo(SortedMeasurement other) =>
      measurement.date.compareTo(other.measurement.date);

  /// compare method to use default sort method on list
  static int compare(SortedMeasurement a, SortedMeasurement b) =>
      a.compareTo(b);
}
