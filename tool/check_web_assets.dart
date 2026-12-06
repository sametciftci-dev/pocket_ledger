// Checks that the SQLite WebAssembly module and the drift worker in web/
// match the versions of the sqlite3 and drift packages in pubspec.lock,
// and that the files are the ones recorded (SHA-256).
//
// The Dart bindings and the WASM module must come from the same sqlite3
// release; a mismatch fails at runtime in the browser, not at build time.
// After upgrading either package, download the matching files, update
// web/web_assets.json and run:
//
//   dart run tool/check_web_assets.dart
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

void main() {
  final manifest = jsonDecode(
    File('web/web_assets.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final lock = File('pubspec.lock').readAsStringSync();
  var ok = true;

  for (final MapEntry(key: file, value: spec) in manifest.entries) {
    if (file.startsWith('_') || spec is! Map<String, Object?>) continue;
    final package = spec['package']! as String;
    final expected = spec['version']! as String;
    final locked = RegExp(
      '\\n  $package:\\n(?:    .*\\n)*?    version: "([^"]+)"',
    ).firstMatch(lock)?.group(1);
    final digest = sha256.convert(File('web/$file').readAsBytesSync());

    var fileOk = true;
    if (locked != expected) {
      stderr.writeln(
        'web/$file is for $package $expected, but pubspec.lock has $locked.',
      );
      fileOk = false;
    }
    if ('$digest' != spec['sha256']) {
      stderr.writeln('web/$file does not match its recorded SHA-256.');
      fileOk = false;
    }
    ok &= fileOk;
    if (fileOk) stdout.writeln('web/$file: $package $expected, checksum ok');
  }
  if (!ok) exit(1);
}
