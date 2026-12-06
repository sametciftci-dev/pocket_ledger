// Draws the app icon and writes it in every size Android, iOS and the web
// use. Kept as code so the icon can be changed and regenerated without a
// design tool or an icon package. Not part of the test suite; run on macOS:
//
//     flutter test tool/app_icon/app_icon_test.dart
//
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _size = 1024.0;
const _brand = Color(0xFF2F57D6);

/// A pocket with three ledger lines. [scale] shrinks it around the centre,
/// for the adaptive and maskable icons, whose edges may be cut off.
void _paintPocket(Canvas canvas, {double scale = 1}) {
  canvas
    ..save()
    ..translate(_size / 2, _size / 2)
    ..scale(scale)
    ..translate(-_size / 2, -_size / 2);
  const l = _size * 0.25, r = _size * 0.75, t = _size * 0.24;
  const b = _size * 0.78, cx = _size / 2;
  final pocket = Path()
    ..moveTo(l, t + _size * 0.04)
    ..quadraticBezierTo(l, t, l + _size * 0.04, t)
    ..lineTo(r - _size * 0.04, t)
    ..quadraticBezierTo(r, t, r, t + _size * 0.04)
    ..lineTo(r, b - _size * 0.18)
    ..cubicTo(r, b - _size * 0.08, cx + _size * 0.10, b, cx, b)
    ..cubicTo(cx - _size * 0.10, b, l, b - _size * 0.08, l, b - _size * 0.18)
    ..close();
  canvas.drawPath(pocket, Paint()..color = const Color(0xFFFFFFFF));
  final line = Paint()
    ..color = _brand
    ..strokeWidth = _size * 0.045
    ..strokeCap = StrokeCap.round;
  const x = l + _size * 0.09;
  for (final (i, length) in const [0.32, 0.32, 0.18].indexed) {
    final y = t + _size * (0.13 + 0.11 * i);
    canvas.drawLine(Offset(x, y), Offset(x + _size * length, y), line);
  }
  canvas.restore();
}

/// The full icon: the pocket on the brand colour, edge to edge.
void _full(Canvas canvas) {
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, _size, _size),
    Paint()..color = _brand,
  );
  _paintPocket(canvas);
}

/// The pocket alone, smaller, for the Android adaptive icon's foreground:
/// the launcher masks the outer third and adds the background colour.
void _foreground(Canvas canvas) => _paintPocket(canvas, scale: 0.85);

/// Draws [paint] (made for [_size]) at [pixels] and writes a PNG.
Future<void> _write(
  String path,
  int pixels,
  void Function(Canvas) paint,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(pixels / _size);
  paint(canvas);
  final image = await recorder.endRecording().toImage(pixels, pixels);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

/// App Store icons must have no alpha channel. A round trip through JPEG
/// with macOS's `sips` drops it; the icon is opaque, so nothing changes.
Future<void> _dropAlpha(String path) async {
  final jpeg = '$path.jpg';
  for (final args in [
    ['-s', 'format', 'jpeg', '-s', 'formatOptions', '100', path, '--out', jpeg],
    ['-s', 'format', 'png', jpeg, '--out', path],
  ]) {
    final result = await Process.run('sips', args);
    if (result.exitCode != 0) throw Exception(result.stderr);
  }
  File(jpeg).deleteSync();
}

const _android = 'android/app/src/main/res';
const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};
const _ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';

void main() {
  testWidgets('draws the app icon', (tester) async {
    await tester.runAsync(() async {
      // Sources, kept for reference and for the README.
      await _write('assets/icon/app_icon.png', 1024, _full);
      await _write('assets/icon/app_icon_foreground.png', 1024, _foreground);

      // Web: favicon, manifest icons. The pocket sits well inside the
      // maskable safe zone, so the maskable icons are the full icon.
      await _write('web/favicon.png', 32, _full);
      for (final px in [192, 512]) {
        await _write('web/icons/Icon-$px.png', px, _full);
        await _write('web/icons/Icon-maskable-$px.png', px, _full);
      }

      // Android: a legacy icon (48 dp) and the adaptive foreground (108 dp)
      // per density; mipmap-anydpi-v26/ic_launcher.xml combines them.
      for (final MapEntry(key: density, value: scale) in _densities.entries) {
        await _write(
          '$_android/mipmap-$density/ic_launcher.png',
          (48 * scale).round(),
          _full,
        );
        await _write(
          '$_android/drawable-$density/ic_launcher_foreground.png',
          (108 * scale).round(),
          _foreground,
        );
      }

      // iOS: every size listed in the asset catalogue.
      final contents = jsonDecode(
        File('$_ios/Contents.json').readAsStringSync(),
      ) as Map<String, Object?>;
      for (final image in contents['images']! as List<Object?>) {
        if (image case {
          'filename': final String file,
          'size': final String size,
          'scale': final String scale,
        }) {
          final points = double.parse(size.split('x').first);
          final factor = double.parse(scale.replaceAll('x', ''));
          final path = '$_ios/$file';
          await _write(path, (points * factor).round(), _full);
          await _dropAlpha(path);
        }
      }
    });
  });
}
