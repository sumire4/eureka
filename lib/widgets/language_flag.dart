import 'package:flutter/cupertino.dart';

import '../core/lang.dart';

/// Düz dikdörtgen dil bayrağı; emoji olmadığı için her cihazda aynı görünür.
class LanguageFlag extends StatelessWidget {
  final AppLanguage language;
  final double height;
  const LanguageFlag(this.language, {super.key, this.height = 18});

  @override
  Widget build(BuildContext context) => Semantics(
        label: language.label,
        image: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(height * 0.14),
          child: CustomPaint(
            size: Size(height * 1.5, height),
            painter: switch (language) {
              AppLanguage.tr => const _TurkeyPainter(),
              AppLanguage.en => const _UnionJackPainter(),
            },
          ),
        ),
      );
}

/// Ay ve yıldızın yeri ile boyutu Türk Bayrağı Kanunu'ndaki ölçülerdendir.
class _TurkeyPainter extends CustomPainter {
  const _TurkeyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final g = size.height, y = g / 2;
    final red = Paint()..color = const Color(0xFFE30A17);
    final white = Paint()..color = const Color(0xFFFFFFFF);
    canvas.drawRect(Offset.zero & size, red);
    canvas.drawCircle(Offset(g * 0.5, y), g * 0.25, white);
    canvas.drawCircle(Offset(g * 0.5625, y), g * 0.2, red);
    // Yıldızın bir ucu aya bakar.
    final center = Offset(g * (0.3625 + 1 / 3 + 0.125), y);
    final star = Path()..fillType = PathFillType.nonZero;
    for (var i = 0; i < 5; i++) {
      final p = center + Offset.fromDirection(3.14159265 * (1 + i * 0.8), g * 0.125);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(star..close(), white);
  }

  @override
  bool shouldRepaint(_TurkeyPainter old) => false;
}

class _UnionJackPainter extends CustomPainter {
  const _UnionJackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final c = Offset(w / 2, h / 2);
    Paint line(int color, double width) => Paint()
      ..color = Color(color)
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * width;
    void diagonals(Paint p) {
      canvas.drawLine(Offset.zero, Offset(w, h), p);
      canvas.drawLine(Offset(w, 0), Offset(0, h), p);
    }

    void cross(Paint p) {
      canvas.drawLine(Offset(c.dx, 0), Offset(c.dx, h), p);
      canvas.drawLine(Offset(0, c.dy), Offset(w, c.dy), p);
    }

    const red = 0xFFC8102E, white = 0xFFFFFFFF;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF012169));
    diagonals(line(white, 0.2));
    // Kırmızı çaprazlar her kolda beyazın bir yanına kayıktır.
    canvas.save();
    canvas.clipPath(Path()
      ..addPolygon([c, Offset(w, c.dy), Offset(w, h)], true)
      ..addPolygon([c, Offset(c.dx, h), Offset(0, h)], true)
      ..addPolygon([c, Offset(0, c.dy), Offset.zero], true)
      ..addPolygon([c, Offset(c.dx, 0), Offset(w, 0)], true));
    diagonals(line(red, 0.133));
    canvas.restore();
    cross(line(white, 1 / 3));
    cross(line(red, 0.2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_UnionJackPainter old) => false;
}
