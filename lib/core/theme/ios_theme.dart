import 'package:flutter/cupertino.dart';

import '../../services/profile_store.dart';

class AppIosTheme {
  static const Color f1Red = Color(0xFFE10600);

  /// Metin renkleri dinamik (CupertinoColors.label) olduğu için açık ve koyu
  /// modda otomatik doğru rengi alır. Sabit siyah kullanmıyoruz.
  static const CupertinoTextThemeData _textTheme = CupertinoTextThemeData(
    navTitleTextStyle: TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.4,
      color: CupertinoColors.label,
    ),
    navLargeTitleTextStyle: TextStyle(
      fontSize: 34,
      fontWeight: FontWeight.bold,
      letterSpacing: -0.8,
      color: CupertinoColors.label,
    ),
  );

  /// Seçilen moda göre tema üretir.
  /// [AppThemeMode.system] için brightness null bırakılır; Cupertino cihazın
  /// açık/koyu ayarını kendisi izler.
  static CupertinoThemeData themeFor(AppThemeMode mode) {
    final Brightness? brightness = switch (mode) {
      AppThemeMode.system => null,
      AppThemeMode.light => Brightness.light,
      AppThemeMode.dark => Brightness.dark,
    };

    return CupertinoThemeData(
      brightness: brightness,
      primaryColor: f1Red,
      barBackgroundColor: CupertinoColors.systemBackground,
      scaffoldBackgroundColor: CupertinoColors.systemGroupedBackground,
      textTheme: _textTheme,
    );
  }
}
