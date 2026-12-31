import 'package:flutter/cupertino.dart';

/// Kart yüzeyi: açık modda beyaz, koyu modda iOS gri kartı.
/// Kartların tamamı bunu kullanır; böylece iki modda da tutarlı görünür.
BoxDecoration cardDecoration(BuildContext context, {double radius = 22}) {
  final isDark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
  return BoxDecoration(
    // Yüzen sayfada (elevated) iOS'taki gibi bir ton açılır.
    color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(context),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: isDark ? const Color(0x1FFFFFFF) : const Color(0x0F000000),
      width: 0.6,
    ),
    // Siyah zeminde gölge görünmez, boşuna çizdirmeyelim.
    boxShadow: isDark
        ? null
        : const [
            BoxShadow(
                color: Color(0x0A000000), blurRadius: 12, offset: Offset(0, 4)),
          ],
  );
}
