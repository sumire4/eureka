import 'package:flutter/cupertino.dart';
import '../lang.dart';

/// Ayarlar'dan seçilen vurgu rengi. Koyu tonlar siyah zeminde okunaklı
/// kalacak kadar parlaktır.
enum AppAccent {
  red('F1 Kırmızısı', Color(0xFFE10600), Color(0xFFFF453A)),
  orange('Papaya', Color(0xFFE86A00), Color(0xFFFF9F0A)),
  green('Yarış Yeşili', Color(0xFF1E8E4E), Color(0xFF30D158)),
  teal('Turkuaz', Color(0xFF008E8E), Color(0xFF40C8C0)),
  blue('Mavi', Color(0xFF0068D9), Color(0xFF409CFF)),
  indigo('Çivit', Color(0xFF4F46C8), Color(0xFF8583F2)),
  purple('Mor', Color(0xFF9332C4), Color(0xFFBF5AF2)),
  pink('Pembe', Color(0xFFD81B60), Color(0xFFFF6B9A));

  final String _label;
  final Color light, dark;
  const AppAccent(this._label, this.light, this.dark);

  String get label => tl(_label);

  CupertinoDynamicColor get color =>
      CupertinoDynamicColor.withBrightness(color: light, darkColor: dark);
}

/// Geçerli vurgu rengi; temaya bağlı olduğu için değişince ekran yenilenir.
Color accentOf(BuildContext context) => CupertinoTheme.of(context).primaryColor;
