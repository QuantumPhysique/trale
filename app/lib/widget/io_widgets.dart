import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter_auto_size_text/flutter_auto_size_text.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:share_plus/share_plus.dart';
import 'package:trale/core/backup.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_formatter.dart';
import 'package:trale/core/trale_notifier.dart';

/// Export backup
Future<bool> exportBackup(BuildContext context, {bool share = false}) async {
  final ScaffoldMessengerState sm = ScaffoldMessenger.of(context);
  final TraleNotifier traleNotifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final DateFormat formatter = DateFormat('yyyy-MM-dd');
  final String filename = 'trale_${formatter.format(DateTime.now())}';
  const String fileext = 'json';
  final Directory localPath = await getTemporaryDirectory();
  final String path = '${localPath.path}/$filename.$fileext';
  final File file = File(path);
  await file.writeAsString(
    Backup.current().toJsonString(),
    mode: FileMode.write,
  );

  bool success = false;
  if (share) {
    final ShareResult sharingResult = await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(path)],
        text: 'trale backup',
        title: 'trale backup',
      ),
    );
    success = sharingResult.status == ShareResultStatus.success;
  } else {
    final String? path = await FileSaver.instance.saveAs(
      name: filename,
      file: file,
      fileExtension: fileext,
      mimeType: MimeType.json,
    );
    success = path != null;
  }
  await file.delete();

  if (!context.mounted) {
    return success;
  }
  if (success) {
    sm.showSnackBar(
      SnackBar(
        content: Text(context.l10n.backupSuccess),
        behavior: SnackBarBehavior.floating,
        duration: QPTheme.of(context)!.snackbarDuration,
      ),
    );
    // set latest backup date
    traleNotifier.latestBackupDate = DateTime.now();
  }
  return success;
}

/// Parses measurements from text format lines.
List<Measurement> parseMeasurementsTxt(List<String?> lines) {
  final List<Measurement> newMeasurements = <Measurement>[];
  for (final String? line in lines) {
    // parse comments
    if ((line != null) && !line.startsWith('#')) {
      try {
        newMeasurements.add(Measurement.fromString(line: line));
      } on FormatException catch (e) {
        QPAppLogger.warning(
          'Skipping invalid measurement line',
          tag: 'Parser',
          error: e,
        );
      }
    }
  }
  return newMeasurements;
}

/// parse csv format
List<Measurement> parseMeasurementsCSV(
  List<String?> lines,
  int dateIdx,
  int weightIdx, {
  String separator = ',',
  bool hasHeader = true,
  String dateFormat = 'yyyy-MM-dd HH:mm',
}) {
  final List<Measurement> newMeasurements = <Measurement>[];
  if (hasHeader) {
    lines.removeAt(0);
  }
  final DateFormat format = DateFormat(dateFormat);
  for (final String? line in lines) {
    if (line == null) {
      continue;
    }
    final List<String> strings = line.split(separator);
    if (strings.length <= dateIdx || strings.length <= weightIdx) {
      QPAppLogger.warning(
        'Invalid column count in CSV line',
        tag: 'Parser',
        error: line,
      );
      continue;
    }
    // catch date and weight parsing errors, including out-of-bounds access
    try {
      // remove all quotes from date String
      final String dateString = strings[dateIdx].replaceAll('"', '');
      final DateTime date = format.parse(dateString);
      final double weight = double.parse(strings[weightIdx]);
      newMeasurements.add(
        Measurement(weight: weight, date: date, isMeasured: true),
      );
    } catch (e) {
      QPAppLogger.warning(
        'Failed to parse CSV date/weight',
        tag: 'Parser',
        error: line,
      );
      continue;
    }
  }

  return newMeasurements;
}

/// get indices of date and weight column
List<int>? openScaleIndices(List<String?> lines, {String separator = ','}) {
  if (lines.isEmpty || lines[0] == null) {
    return null;
  }
  final List<String> names = lines[0]!.split(separator);
  // return idx of value "weight" in names (case-insensitive, trim whitespace)
  final int weightIdx = names.indexWhere(
    (String name) => name.trim().toLowerCase().contains('weight'),
  );
  final int dateIdx = names.indexWhere(
    (String name) => name.trim().toLowerCase().contains('datetime'),
  );
  if (weightIdx == -1 || dateIdx == -1) {
    return null;
  }
  return <int>[dateIdx, weightIdx];
}

/// Parses an OpenScale CSV export, supporting both formats:
///
/// * **Legacy** – a single combined `dateTime` column
///   (`dateTime,weight,fat,…`)
/// * **New** – separate `DATE` and `TIME` columns
///   (`DATE,TIME,…,WEIGHT,…`)
///
/// Column matching is case-insensitive and whitespace-tolerant.
/// Returns `null` when the header cannot be identified as an OpenScale export,
/// so the caller can fall through to another parser (e.g. Withings).
List<Measurement>? parseOpenScaleCSV(
  List<String?> lines, {
  String separator = ',',
}) {
  if (lines.isEmpty || lines[0] == null) {
    return null;
  }
  final List<String> names = lines[0]!
      .split(separator)
      .map((String n) => n.trim().toLowerCase())
      .toList();

  final int weightIdx = names.indexWhere((String n) => n == 'weight');
  if (weightIdx == -1) {
    return null;
  }

  // New format: separate DATE and TIME columns.
  final int dateColIdx = names.indexWhere((String n) => n == 'date');
  final int timeColIdx = names.indexWhere((String n) => n == 'time');
  if (dateColIdx != -1 && timeColIdx != -1) {
    return _parseOpenScaleSplitDatetime(
      lines,
      dateColIdx: dateColIdx,
      timeColIdx: timeColIdx,
      weightIdx: weightIdx,
      separator: separator,
    );
  }

  // Legacy format: combined dateTime column.
  final int dateTimeIdx = names.indexWhere(
    (String n) => n.contains('datetime'),
  );
  if (dateTimeIdx != -1) {
    // parseMeasurementsCSV mutates the list via removeAt(0) — pass a copy.
    return parseMeasurementsCSV(
      List<String?>.from(lines),
      dateTimeIdx,
      weightIdx,
      separator: separator,
    );
  }

  return null;
}

// Parses the new OpenScale format where date and time are in separate columns.
// DATE: "2026-04-23", TIME: "20:30:13.974"
// Combined into ISO-8601 "2026-04-23T20:30:13.974", parsed by DateTime.parse.
List<Measurement> _parseOpenScaleSplitDatetime(
  List<String?> lines, {
  required int dateColIdx,
  required int timeColIdx,
  required int weightIdx,
  String separator = ',',
}) {
  final List<Measurement> result = <Measurement>[];
  // Row 0 is the header; data starts at row 1.
  for (int i = 1; i < lines.length; i++) {
    final String? line = lines[i];
    if (line == null) {
      continue;
    }
    final List<String> cols = line.split(separator);
    if (cols.length <= dateColIdx ||
        cols.length <= timeColIdx ||
        cols.length <= weightIdx) {
      continue;
    }
    try {
      // Build ISO-8601: "2026-04-23T20:30:13.974"
      final String iso =
          '${cols[dateColIdx].trim()}T${cols[timeColIdx].trim()}';
      final DateTime date = DateTime.parse(iso);
      final double weight = double.parse(cols[weightIdx].trim());
      result.add(Measurement(weight: weight, date: date, isMeasured: true));
    } catch (e) {
      QPAppLogger.warning(
        'Failed to parse OpenScale split-datetime row',
        tag: 'Parser',
        error: line,
      );
    }
  }
  return result;
}

/// Imports a file the user picks; false when nothing was imported.
Future<bool> importBackup(BuildContext context) async {
  final PlatformFile? pickerResult = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: <String>['json', 'txt', 'csv'],
  );
  if (!context.mounted) {
    return false;
  }
  final ScaffoldMessengerState sm = ScaffoldMessenger.of(context);
  final TraleNotifier traleNotifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );
  final MeasurementDatabase db = MeasurementDatabase();

  final bool pickedSuccess = pickerResult != null && pickerResult.path != null;
  bool accepted = false;

  if (pickedSuccess) {
    // get file extension of the file
    final String ext = pickerResult.extension ?? '';
    final File file = File(pickerResult.path!);
    final String content;
    try {
      content = file.readAsStringSync();
    } on Exception catch (e) {
      QPAppLogger.warning(
        'Failed to read import file',
        tag: 'Import',
        error: e,
      );
      sm.showSnackBar(
        SnackBar(
          content: Text(context.l10n.importFileError),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return false;
    }

    final List<String> lines = const LineSplitter().convert(content);
    final List<Measurement> newMeasurements = <Measurement>[];
    Backup? backup;
    if (ext == 'json') {
      try {
        backup = Backup.parse(content);
        newMeasurements.addAll(backup.measurements);
      } on FormatException catch (e) {
        QPAppLogger.warning('Invalid backup', tag: 'Import', error: e);
      }
    } else if (ext == 'txt') {
      newMeasurements.addAll(parseMeasurementsTxt(lines));
    } else if (ext == 'csv') {
      // Try OpenScale format first (both legacy dateTime and new DATE+TIME).
      final List<Measurement>? openScaleMeasurements = parseOpenScaleCSV(
        List<String?>.from(lines),
      );
      if (openScaleMeasurements != null) {
        newMeasurements.addAll(openScaleMeasurements);
      } else {
        // Fall back to Withings CSV format.
        newMeasurements.addAll(parseMeasurementsCSV(lines, 0, 1));
      }
    }

    final bool hasSettings = backup?.hasSettings ?? false;
    bool restoreSettings = hasSettings;

    // guard: nothing was parsed — show descriptive error and bail out
    if (newMeasurements.isEmpty && !hasSettings) {
      sm.showSnackBar(
        SnackBar(
          content: Text(context.l10n.importNoMeasurements),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return false;
    }

    // show loaded measurements
    accepted =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext context) => StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) => QPDialog(
              title: context.l10n.import,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.start,
                children: <Widget>[
                  if (newMeasurements.isNotEmpty) ...<Widget>[
                    SizedBox(
                      width: double.maxFinite,
                      height: MediaQuery.of(context).size.height / 4,
                      child: Scrollbar(
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: newMeasurements.length,
                          itemBuilder: (BuildContext context, int index) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                  horizontal: QPLayout.padding,
                                ),
                                child: AutoSizeText(
                                  MeasurementFormatter.fromContext(
                                    context,
                                  ).measureToString(
                                    newMeasurements[index],
                                    ws: 8,
                                  ),
                                  style: Theme.of(
                                    context,
                                  ).textTheme.monospace.bodyLarge,
                                  maxLines: 1,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const Divider(height: 2 * QPLayout.padding),
                  ],
                  Text(
                    context.l10n.importDialog,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  if (hasSettings)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.l10n.restoreSettings),
                      value: restoreSettings,
                      onChanged: (bool value) =>
                          setState(() => restoreSettings = value),
                    ),
                ],
              ),
              actions: <Widget>[
                QPDialogAction(
                  onPressed: () => Navigator.pop(context, false),
                  icon: PhosphorIconsRegular.x,
                  label: context.l10n.abort,
                ),
                QPDialogAction(
                  onPressed: () => Navigator.pop(context, true),
                  icon: PhosphorIconsRegular.download,
                  label: context.l10n.yes,
                  isPrimary: true,
                ),
              ],
            ),
          ),
        ) ??
        false;

    if (!context.mounted) {
      return true;
    }
    if (accepted) {
      if (backup != null && restoreSettings) {
        await backup.restoreSettings();
        await db.reinit();
        traleNotifier.notify;
      }
      final int measurementCounts = await db.insertMeasurementList(
        newMeasurements,
      );
      if (!context.mounted) {
        return true;
      }
      sm.showSnackBar(
        SnackBar(
          content: Text(context.l10n.importSuccess(count: measurementCounts)),
          behavior: SnackBarBehavior.floating,
          duration: QPTheme.of(context)!.snackbarDuration,
        ),
      );
    }
  }

  if (!context.mounted) {
    return true;
  }
  if (!pickedSuccess || !accepted) {
    sm.showSnackBar(
      SnackBar(
        content: Text(context.l10n.importingAbort),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  return accepted;
}
