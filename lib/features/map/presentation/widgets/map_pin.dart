import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../entries/domain/models/entry.dart';

/// Logical size of a pin (the same on the map and in the legend).
const Size kMapPinSize = Size(44, 56);

const Color _kBrandBlue = Color(0xFF1E88E5);
const Color _kBrandGreen = Color(0xFF26A69A);
const Color _kBadgeOrange = Color(0xFFFB8C00);

/// Icon used for each tag. Places without a known tag use [kGenericPinIcon].
const Map<String, IconData> kTagPinIcons = {
  'Shopping': Icons.shopping_cart,
  'Birding': Icons.flutter_dash,
  'Photography': Icons.photo_camera,
  'Travel': Icons.flight,
  'Personal': Icons.person,
  'Other': Icons.place,
};

const IconData kGenericPinIcon = Icons.place;

/// What a pin looks like: which tag icon, and whether it has the reminder
/// badge. [tag] is null for the generic pin.
@immutable
class PinStyle {
  const PinStyle({this.tag, this.hasReminderBadge = false});

  final String? tag;
  final bool hasReminderBadge;

  IconData get icon => kTagPinIcons[tag] ?? kGenericPinIcon;

  /// Every distinct pin: each tag and the generic pin, with and without badge.
  static List<PinStyle> get all => [
        for (final badge in const [false, true]) ...[
          PinStyle(hasReminderBadge: badge),
          for (final tag in kTagPinIcons.keys)
            PinStyle(tag: tag, hasReminderBadge: badge),
        ],
      ];

  @override
  bool operator ==(Object other) =>
      other is PinStyle &&
      other.tag == tag &&
      other.hasReminderBadge == hasReminderBadge;

  @override
  int get hashCode => Object.hash(tag, hasReminderBadge);

  @override
  String toString() => 'PinStyle($tag, badge: $hasReminderBadge)';
}

/// Chooses the pin for [entry]: the icon of its FIRST tag that is one of the
/// app's default tags, otherwise the generic pin.
PinStyle pinStyleFor(Entry entry, bool hasActiveReminder) {
  for (final tag in entry.tags) {
    if (kDefaultTags.contains(tag) && kTagPinIcons.containsKey(tag)) {
      return PinStyle(tag: tag, hasReminderBadge: hasActiveReminder);
    }
  }
  return PinStyle(hasReminderBadge: hasActiveReminder);
}

/// Draws a pin: brand-gradient teardrop, white circle with the icon, and an
/// optional orange reminder badge. The tip is at the bottom centre.
class MapPinPainter extends CustomPainter {
  const MapPinPainter(this.style);

  final PinStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / kMapPinSize.width,
        size.height / kMapPinSize.height);

    const center = Offset(22, 24);
    const radius = 18.0;
    const tip = Offset(22, 54);
    const distance = 30.0; // center to tip

    // Teardrop: circle plus two tangent lines meeting at the tip.
    final phi = math.acos(radius / distance);
    final start = math.pi / 2 - phi;
    final rightPoint =
        center + Offset(radius * math.sin(phi), radius * math.cos(phi));
    final body = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(rightPoint.dx, rightPoint.dy)
      ..arcTo(Rect.fromCircle(center: center, radius: radius), start,
          -(2 * math.pi - 2 * phi), false)
      ..close();

    canvas.drawShadow(body, const Color(0xFF000000), 2, false);
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_kBrandBlue, _kBrandGreen],
        ).createShader(const Rect.fromLTWH(4, 6, 36, 48)),
    );
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFFFFFFFF),
    );

    canvas.drawCircle(center, 11.5, Paint()..color = const Color(0xFFFFFFFF));
    _paintIcon(canvas, style.icon, center, 16, _kBrandBlue);

    if (style.hasReminderBadge) {
      const badgeCenter = Offset(36, 9);
      canvas.drawCircle(
          badgeCenter, 8, Paint()..color = const Color(0xFFFFFFFF));
      canvas.drawCircle(badgeCenter, 6.5, Paint()..color = _kBadgeOrange);
      _paintIcon(canvas, Icons.notifications_active, badgeCenter, 9,
          const Color(0xFFFFFFFF));
    }
    canvas.restore();
  }

  void _paintIcon(
      Canvas canvas, IconData icon, Offset center, double size, Color color) {
    final painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: size,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(MapPinPainter oldDelegate) => oldDelegate.style != style;
}

/// A pin as a widget (used by the legend). Uses the same painter as the map.
class MapPinView extends StatelessWidget {
  const MapPinView({super.key, required this.style, this.scale = 1});

  final PinStyle style;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(kMapPinSize.width * scale, kMapPinSize.height * scale),
      painter: MapPinPainter(style),
    );
  }
}

/// Draws [style] to PNG bytes at [pixelRatio] times its logical size.
Future<Uint8List> renderPinPng(PinStyle style, {double pixelRatio = 3}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final pixelSize = Size(
    kMapPinSize.width * pixelRatio,
    kMapPinSize.height * pixelRatio,
  );
  MapPinPainter(style).paint(canvas, pixelSize);
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    pixelSize.width.round(),
    pixelSize.height.round(),
  );
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  if (data == null) throw StateError('Could not render map pin');
  return data.buffer.asUint8List();
}
