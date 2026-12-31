import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';

import '../services/profile_store.dart';

/// Liquid Glass yüzeyi: arkasını bulanıklaştırıp canlandırır, kenarında ışık
/// kırılması gibi bir parlama çizer. Metin taşıdığı için Apple'ın "regular"
/// türü esas alındı. "Saydamlığı Azalt" açıksa yerine opak zemin çizilir.
class GlassBlur extends StatelessWidget {
  final double radius;
  final Widget child;
  const GlassBlur({super.key, required this.radius, required this.child});

  static const _saturation = 1.8;

  /// Doygunluk matrisi (Rec. 709 parlaklık katsayıları).
  static final _filter = ui.ImageFilter.compose(
    outer: ColorFilter.matrix(() {
      const s = _saturation, r = .2126 * (1 - s), g = .7152 * (1 - s), b = .0722 * (1 - s);
      return <double>[
        r + s, g, b, 0, 0, //
        r, g + s, b, 0, 0, //
        r, g, b + s, 0, 0, //
        0, 0, 0, 1, 0,
      ];
    }()),
    inner: ui.ImageFilter.blur(
        sigmaX: 14, sigmaY: 14, tileMode: TileMode.mirror),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ProfileStore.instance,
        child: child,
        builder: (context, child) => ProfileStore.instance.reduceTransparency
            ? ColoredBox(
                color: CupertinoColors.secondarySystemGroupedBackground
                    .resolveFrom(context),
                child: child,
              )
            : BackdropFilter(
                filter: _filter,
                child: CustomPaint(
                  foregroundPainter: _RimPainter(
                    radius: radius,
                    dark: CupertinoTheme.brightnessOf(context) ==
                        Brightness.dark,
                  ),
                  child: child,
                ),
              ),
      );
}

/// Sol üstten vuran ışığın camın kenarındaki yansıması.
class _RimPainter extends CustomPainter {
  final double radius;
  final bool dark;
  const _RimPainter({required this.radius, required this.dark});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    RRect inset(double by) => RRect.fromRectAndRadius(
        rect.deflate(by),
        Radius.circular(math.min(radius, size.shortestSide / 2) - by));

    Shader light(double strength) => LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, .3, .7, 1],
          colors: [
            for (final a in const [1.0, .22, .12, .7])
              Color.fromRGBO(255, 255, 255, a * strength),
          ],
        ).createShader(rect);

    canvas
      // Cam kalınlığı: içe doğru yumuşayan parıltı
      ..drawRRect(
          inset(2.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3)
            ..shader = light(dark ? .22 : .7))
      // Keskin kenar çizgisi
      ..drawRRect(
          inset(.6),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..shader = light(dark ? .6 : 1));
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.dark != dark || old.radius != radius;
}
