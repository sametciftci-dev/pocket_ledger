// Reads coverage/lcov.info, leaves out generated code, prints the line
// coverage with the least covered files, writes an SVG badge and fails if
// coverage is below the minimum.
//
//   flutter test --coverage
//   dart run tool/coverage.dart [--badge=coverage.svg] [--min=85]
import 'dart:io';

/// Files that are not counted, with the reason.
final _excluded = [
  // Generated code.
  RegExp(r'\.g\.dart$'),
  RegExp(r'\.freezed\.dart$'),
  RegExp(r'lib/l10n/app_localizations.*\.dart$'),
  // Table declarations: read by the code generator, never run.
  RegExp(r'lib/core/database/tables\.dart$'),
  // Open the platform database (file, or browser storage on the web); they
  // run in the app and the integration test, not in unit tests, which use
  // an in-memory database.
  RegExp(r'lib/core/database/connection(_native|_web)?\.dart$'),
];

void main(List<String> args) {
  String? option(String name) {
    for (final a in args) {
      if (a.startsWith('--$name=')) return a.substring(name.length + 3);
    }
    return null;
  }

  final minimum = double.parse(option('min') ?? '85');
  final badge = option('badge');

  final files = <String, (int, int)>{};
  String? current;
  var found = 0, hit = 0;
  for (final line in File('coverage/lcov.info').readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      current = line.substring(3).replaceAll(r'\', '/');
      found = hit = 0;
    } else if (line.startsWith('DA:')) {
      found++;
      if (!line.endsWith(',0')) hit++;
    } else if (line == 'end_of_record' && current != null) {
      if (!_excluded.any((r) => r.hasMatch(current!))) {
        files[current] = (found, hit);
      }
      current = null;
    }
  }

  final total = files.values.fold(0, (a, f) => a + f.$1);
  final covered = files.values.fold(0, (a, f) => a + f.$2);
  final percent = total == 0 ? 0.0 : covered * 100 / total;
  final label = '${percent.toStringAsFixed(1)}%';
  stdout.writeln('Line coverage: $label ($covered of $total lines)');

  final weakest = files.entries.where((e) => e.value.$2 < e.value.$1).toList()
    ..sort(
      (a, b) => (a.value.$2 / a.value.$1).compareTo(b.value.$2 / b.value.$1),
    );
  for (final e in weakest.take(5)) {
    final (f, h) = e.value;
    stdout.writeln('  ${(h * 100 / f).toStringAsFixed(0)}%  ${e.key}');
  }

  if (badge != null) {
    final color = percent >= 90
        ? '#2ea44f'
        : percent >= 80
        ? '#dbab09'
        : '#d73a49';
    File(badge).writeAsStringSync(_badge('coverage', label, color));
  }
  if (percent < minimum) {
    stderr.writeln('Coverage $label is below the minimum of $minimum%.');
    exit(1);
  }
}

String _badge(String left, String right, String color) {
  // Approximate text widths for the 11px Verdana used by badges.
  int width(String s) => 10 + s.length * 7;
  final lw = width(left), rw = width(right);
  return '''
<svg xmlns="http://www.w3.org/2000/svg" width="${lw + rw}" height="20" role="img" aria-label="$left: $right">
  <linearGradient id="s" x2="0" y2="100%"><stop offset="0" stop-color="#bbb" stop-opacity=".1"/><stop offset="1" stop-opacity=".1"/></linearGradient>
  <clipPath id="r"><rect width="${lw + rw}" height="20" rx="3" fill="#fff"/></clipPath>
  <g clip-path="url(#r)">
    <rect width="$lw" height="20" fill="#555"/>
    <rect x="$lw" width="$rw" height="20" fill="$color"/>
    <rect width="${lw + rw}" height="20" fill="url(#s)"/>
  </g>
  <g fill="#fff" text-anchor="middle" font-family="Verdana,Geneva,DejaVu Sans,sans-serif" font-size="11">
    <text x="${lw / 2}" y="14">$left</text>
    <text x="${lw + rw / 2}" y="14">$right</text>
  </g>
</svg>
''';
}
