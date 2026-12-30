// Puts the committed version of every image back whose new one looks the same.
//
// An emulator does not draw every pixel the same twice, so that without this
// each run would change most of the screenshots.
//
// Usage (from app/): dart run tool/keep_unchanged_shots.dart <folder>…

import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Largest difference of a colour channel, out of 255, that nobody can see.
const int _invisible = 2;

Uint8List _git(List<String> arguments) {
  final ProcessResult result = Process.runSync(
    'git',
    arguments,
    stdoutEncoding: null,
  );
  if (result.exitCode != 0) {
    throw ProcessException('git', arguments, '${result.stderr}');
  }
  return Uint8List.fromList(result.stdout as List<int>);
}

String _gitText(List<String> arguments) =>
    String.fromCharCodes(_git(arguments)).trim();

bool _looksSame(Uint8List before, Uint8List after) {
  final img.Image a = img.decodePng(before)!.convert(numChannels: 3);
  final img.Image b = img.decodePng(after)!.convert(numChannels: 3);
  if (a.width != b.width || a.height != b.height) {
    return false;
  }
  final Uint8List x = a.toUint8List();
  final Uint8List y = b.toUint8List();
  for (int i = 0; i < x.length; i++) {
    if ((x[i] - y[i]).abs() > _invisible) {
      return false;
    }
  }
  return true;
}

void main(List<String> folders) {
  final String root = _gitText(<String>['rev-parse', '--show-toplevel']);
  final List<String> changed = _gitText(<String>[
    'diff',
    '--name-only',
    '--diff-filter=M',
    'HEAD',
    '--',
    ...folders,
  ]).split('\n').where((String name) => name.endsWith('.png')).toList();
  int kept = 0;
  for (final String name in changed) {
    final File file = File('$root/$name');
    final Uint8List before = _git(<String>['show', 'HEAD:$name']);
    if (_looksSame(before, file.readAsBytesSync())) {
      file.writeAsBytesSync(before);
      kept++;
    }
  }
  stdout.writeln(
    '${changed.length - kept} images changed, $kept look the same',
  );
}
