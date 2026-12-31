import '../data/english.dart';

/// Arayüz dili. Haber içerikleri kaynağın dilinde kalır.
enum AppLanguage {
  tr('🇹🇷', 'Türkçe'),
  en('🇬🇧', 'English');

  final String flag, label;
  const AppLanguage(this.flag, this.label);
}

/// Seçili dil; ProfileStore yönetir.
AppLanguage appLanguage = AppLanguage.tr;

bool get isEnglish => appLanguage == AppLanguage.en;

/// Seçili dildeki metin.
String tx(String tr, String en) => isEnglish ? en : tr;

/// Veri dosyalarındaki ve sabitlerdeki Türkçe metnin seçili dildeki karşılığı.
String tl(String tr) => isEnglish ? kEnglish[tr] ?? tr : tr;

const _monthsTr = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

List<String> get shortMonths => isEnglish ? _monthsEn : _monthsTr;

/// Haber tarihleri "10 Eki 2026" biçiminde saklanır.
String newsDate(String stored) {
  final p = stored.split(' ');
  final month = p.length == 3 ? _monthsTr.indexOf(p[1]) : -1;
  return month < 0 ? stored : '${p[0]} ${shortMonths[month]} ${p[2]}';
}

/// Pazartesiden başlar.
List<String> get shortDays => isEnglish
    ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
    : const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

/// 03.07.1987 / 3 Jul 1987
String fullDate(DateTime d) => isEnglish
    ? '${d.day} ${shortMonths[d.month - 1]} ${d.year}'
    : '${'${d.day}'.padLeft(2, '0')}.${'${d.month}'.padLeft(2, '0')}.${d.year}';

/// 11,2 / 11.2
String decimalText(String fixed) => isEnglish ? fixed : fixed.replaceAll('.', ',');

/// %11,2 / 11.2%
String percentText(String value) => isEnglish ? '$value%' : '%$value';

/// 3. / P3
String placeText(Object position) => isEnglish ? 'P$position' : '$position.';
