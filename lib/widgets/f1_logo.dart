import 'package:flutter/cupertino.dart';

/// Formula 1 logosu (vektör; simple-icons, CC0). Genişliğin dörtte biri boyundadır.
class F1Logo extends StatelessWidget {
  final double width;
  const F1Logo({super.key, this.width = 48});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Formula 1',
        child: CustomPaint(
          size: Size(width, width / 4),
          painter: const _F1LogoPainter(),
        ),
      );
}

class _F1LogoPainter extends CustomPainter {
  const _F1LogoPainter();

  static final _path = Path()
    ..moveTo(9.6, 11.24)
    ..relativeLineTo(7.91, 0)
    ..lineTo(19.75, 9)
    ..lineTo(9.39, 9)
    ..relativeCubicTo(-2.85, 0, -3.62, .34, -5.17, 1.81)
    ..cubicTo(2.71, 12.3, 0, 15, 0, 15)
    ..relativeLineTo(3.38, 0)
    ..relativeCubicTo(.77, -.75, 2.2, -2.13, 2.85, -2.75)
    ..relativeCubicTo(.92, -.87, 1.37, -1.01, 3.37, -1.01)
    ..close()
    ..moveTo(20.39, 9)
    ..relativeLineTo(-6, 6)
    ..lineTo(18, 15)
    ..relativeLineTo(6, -6)
    ..close()
    ..moveTo(17.14, 11.61)
    ..lineTo(9.88, 11.61)
    ..relativeCubicTo(-2.22, 0, -2.6, .12, -3.55, 1.07)
    ..cubicTo(5.44, 13.57, 4, 15, 4, 15)
    ..relativeLineTo(3.15, 0)
    ..relativeLineTo(.75, -.75)
    ..relativeCubicTo(.49, -.49, .75, -.55, 1.78, -.55)
    ..relativeLineTo(5.37, 0)
    ..relativeLineTo(2.09, -2.09)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 24)
      ..translate(0, -9)
      ..drawPath(_path, Paint()..color = const Color(0xFFE10600));
  }

  @override
  bool shouldRepaint(_F1LogoPainter oldDelegate) => false;
}
