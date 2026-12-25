import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Font family names declared in pubspec.yaml.
const String kQuran = 'AmiriQuran';
const String kNum = 'Amiri';
const String kTitle = 'ReemKufi';
const String kUi = 'Plex';

/// Egyptian Mamluk palette: ivory page, lapis ink, gold illumination.
class MC {
  final Color bg, surface, ink, muted, gold, line, hl, track, onbg, onfg;

  const MC({
    required this.bg,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.gold,
    required this.line,
    required this.hl,
    required this.track,
    required this.onbg,
    required this.onfg,
  });

  static const MC light = MC(
    bg: Color(0xFFF6F1E7),
    surface: Color(0xFFFFFDF8),
    ink: Color(0xFF1B2A4A),
    muted: Color(0xFF5C6478),
    gold: Color(0xFFB08D3C),
    line: Color(0xFFE7DEC9),
    hl: Color(0xFFE7DEC9),
    track: Color(0xFFEDE5D3),
    onbg: Color(0xFF1B2A4A),
    onfg: Color(0xFFF6F1E7),
  );

  static const MC dark = MC(
    bg: Color(0xFF0F1626),
    surface: Color(0xFF1A2440),
    ink: Color(0xFFF3EDE0),
    muted: Color(0xFFB4BCCB),
    gold: Color(0xFFC9A75A),
    line: Color(0xFF2E3B5E),
    hl: Color(0xFF22304C),
    track: Color(0xFF121B30),
    onbg: Color(0xFFC9A75A),
    onfg: Color(0xFF0F1626),
  );

  static MC of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

ThemeData buildTheme(Brightness b) {
  final c = b == Brightness.dark ? MC.dark : MC.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF1B2A4A),
    brightness: b,
  ).copyWith(
    primary: c.onbg,
    onPrimary: c.onfg,
    surface: c.surface,
    onSurface: c.ink,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.bg,
    fontFamily: kUi,
    splashFactory: InkRipple.splashFactory,
    sliderTheme: SliderThemeData(
      activeTrackColor: c.gold,
      thumbColor: c.gold,
      inactiveTrackColor: c.line,
    ),
  );
}

/// Arabic-Indic digits.
String ar(int n) {
  const d = '٠١٢٣٤٥٦٧٨٩';
  final s = n.toString();
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = int.tryParse(ch);
    b.write(i == null ? ch : d[i]);
  }
  return b.toString();
}

String ayatWord(int n) => n > 10 ? 'آية' : 'آيات';

/// Two overlapping squares — the Mamluk eight-point star.
class StarPainter extends CustomPainter {
  final Color color;
  final Color? dot;
  final double stroke;

  StarPainter({required this.color, this.dot, this.stroke = 1.3});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final s = math.min(size.width, size.height) * 0.6;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final r = Rect.fromCenter(center: Offset.zero, width: s, height: s);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.drawRect(r, p);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(r, p);
    canvas.restore();
    if (dot != null) {
      canvas.drawCircle(c, s * 0.17, Paint()..color = dot!);
    }
  }

  @override
  bool shouldRepaint(covariant StarPainter old) =>
      old.color != color || old.dot != dot || old.stroke != stroke;
}

class Star extends StatelessWidget {
  final double size;
  final Color? color;
  final Color? dot;
  final double stroke;

  const Star({super.key, this.size = 26, this.color, this.dot, this.stroke = 1.3});

  @override
  Widget build(BuildContext context) {
    final c = MC.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: StarPainter(color: color ?? c.gold, dot: dot, stroke: stroke),
      ),
    );
  }
}

/// Ayah end marker: a ring of gold dots around a disc holding the number.
class MarkerPainter extends CustomPainter {
  final Color gold;
  final Color fill;

  MarkerPainter({required this.gold, required this.fill});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final dotPaint = Paint()..color = gold;
    const n = 14;
    for (var k = 0; k < n; k++) {
      final a = k * 2 * math.pi / n;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * (r * 0.86),
        r * 0.1,
        dotPaint,
      );
    }
    canvas.drawCircle(c, r * 0.66, Paint()..color = fill);
    canvas.drawCircle(
      c,
      r * 0.66,
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, r * 0.06),
    );
  }

  @override
  bool shouldRepaint(covariant MarkerPainter old) =>
      old.gold != gold || old.fill != fill;
}

class AyahMarker extends StatelessWidget {
  final int n;
  final double size;
  final bool active;
  final void Function(Offset globalPosition)? onTap;

  const AyahMarker({
    super.key,
    required this.n,
    required this.size,
    this.active = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = MC.of(context);
    final digits = ar(n);
    final fs = size * (digits.length >= 3 ? 0.3 : 0.38);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: onTap == null ? null : (d) => onTap!(d.globalPosition),
      child: Semantics(
        button: true,
        label: 'تفسير الآية $n',
        child: SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: MarkerPainter(
              gold: c.gold,
              fill: active ? c.onbg : c.surface,
            ),
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(top: size * 0.06),
                child: Text(
                  digits,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: kNum,
                    fontWeight: FontWeight.w700,
                    fontSize: fs,
                    height: 1,
                    color: active ? c.onfg : c.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Octagon number badge used in lists.
class OctBadge extends StatelessWidget {
  final String text;

  const OctBadge(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = MC.of(context);
    Widget sq() => Container(
          width: 27,
          height: 27,
          decoration: BoxDecoration(border: Border.all(color: c.gold, width: 1)),
        );
    return SizedBox(
      width: 42,
      height: 42,
      child: Stack(
        alignment: Alignment.center,
        children: [
          sq(),
          Transform.rotate(angle: math.pi / 4, child: sq()),
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              text,
              style: TextStyle(
                fontFamily: kNum,
                fontWeight: FontWeight.w700,
                fontSize: text.length >= 3 ? 13 : 15,
                height: 1,
                color: c.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Circular progress ring with an eight-point star inside.
class RingPainter extends CustomPainter {
  final double value;
  final Color track;
  final Color fill;

  RingPainter({required this.value, required this.track, required this.fill});

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.07;
    final rect = Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    if (value > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * value.clamp(0.0, 1.0),
        false,
        Paint()
          ..color = fill
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant RingPainter old) =>
      old.value != value || old.track != track || old.fill != fill;
}
