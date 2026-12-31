import 'package:flutter/painting.dart' show Alignment;

/// Popüler eski pilotların elle yazılmış tanıtımları.
/// Sayılar burada değil, history.json'da tutulur.
class Legend {
  final String about;

  /// (yıl, olay)
  final List<(String, String)> moments;

  /// Aramada da eşleşen lakaplar.
  final List<String> nicknames;
  const Legend(this.about, this.moments, [this.nicknames = const []]);
}

/// Sıra, arama sayfasındaki "Efsaneler" şeridinin sırasıdır.
const Map<String, Legend> kLegends = {
  'Michael Schumacher': Legend(
    'Yedi kez dünya şampiyonu. Benetton ile iki şampiyonluk kazandıktan sonra '
    'Ferrari\'ye geçti ve takıma 2000\'den 2004\'e kadar üst üste beş unvan '
    'getirdi. 2010\'da Mercedes ile pistlere dönüp üç sezon daha yarıştı.',
    [
      ('1991', 'Spa\'da Jordan ile ilk yarışına çıktı'),
      ('1994', 'Benetton ile ilk şampiyonluğunu kazandı'),
      ('2000', 'Ferrari\'nin 21 yıllık pilotlar şampiyonluğu hasretini bitirdi'),
      ('2002', 'Sezonun bütün yarışlarında podyuma çıktı'),
      ('2004', 'Bir sezonda 13 yarış kazanarak yedinci unvanını aldı'),
    ],
    ['Schumi'],
  ),
  'Sebastian Vettel': Legend(
    'Red Bull ile 2010\'dan 2013\'e kadar üst üste dört kez dünya şampiyonu '
    'oldu; ilk unvanını 23 yaşında, o güne kadarki en genç şampiyon olarak kazandı. '
    'Ardından Ferrari\'de altı, Aston Martin\'de iki sezon yarıştı.',
    [
      ('2008', 'Islak Monza\'da Toro Rosso\'ya ilk galibiyetini getirdi'),
      ('2010', 'Son yarışta, Abu Dabi\'de şampiyon oldu'),
      ('2013', 'Üst üste dokuz yarış kazandı'),
      ('2015', 'Ferrari ile ikinci yarışında, Malezya\'da kazandı'),
      ('2022', 'Abu Dabi\'de kariyerini noktaladı'),
    ],
    ['Seb'],
  ),
  'Kimi Räikkönen': Legend(
    'Az konuşması ve soğukkanlılığıyla "Buz Adam" diye anılır. 2007\'de '
    'Ferrari\'deki ilk sezonunda, son yarışta bir puan farkla şampiyon oldu. '
    'İki yıl ralliye ara verdikten sonra dönüp 2021\'e kadar yarıştı.',
    [
      ('2001', 'Yalnızca 23 otomobil yarışı deneyimiyle Sauber\'de başladı'),
      ('2003', 'McLaren ile Malezya\'da ilk galibiyetini aldı'),
      ('2007', 'Hamilton ve Alonso\'yu bir puanla geçip şampiyon oldu'),
      ('2012', 'Ralliden dönüp Lotus ile Abu Dabi\'de kazandı'),
      ('2018', 'ABD\'de, 113 yarış sonra yeniden kazandı'),
    ],
    ['Iceman', 'Buz Adam'],
  ),
  'Nico Rosberg': Legend(
    '1982 şampiyonu Keke Rosberg\'in oğlu. Mercedes\'te çocukluk arkadaşı '
    'Lewis Hamilton ile yıllarca şampiyonluk için çekişti; 2016\'da onu beş '
    'puanla geçip unvanı aldı ve beş gün sonra emekliliğini açıkladı.',
    [
      ('2006', 'Williams ile ilk yarışında puan aldı'),
      ('2012', 'Çin\'de ilk galibiyetini kazandı'),
      ('2013', 'Babasından 30 yıl sonra Monako\'yu kazandı'),
      ('2016', 'Dünya şampiyonu oldu ve zirvede bıraktı'),
    ],
  ),
  'Ayrton Senna': Legend(
    'Tek tur hızı ve yağmurdaki ustalığıyla tarihin en büyük pilotlarından '
    'sayılır. Üç şampiyonluğunu da McLaren ile kazandı; takım arkadaşı Alain '
    'Prost ile rekabeti spora damga vurdu. 1994\'te Imola\'da hayatını '
    'kaybetti.',
    [
      ('1984', 'Yağmurlu Monako\'da Toleman ile ikinci oldu'),
      ('1985', 'Portekiz\'de Lotus ile ilk galibiyetini aldı'),
      ('1988', 'McLaren ile ilk şampiyonluğunu kazandı'),
      ('1991', 'Brezilya\'daki evinde ilk kez kazandı'),
      ('1993', 'Monako\'da altıncı galibiyetiyle rekor kırdı'),
    ],
  ),
  'Alain Prost': Legend(
    'Hesaplı sürüşü nedeniyle "Profesör" lakabını aldı. Üçü McLaren, biri '
    'Williams ile olmak üzere dört kez dünya şampiyonu oldu.',
    [
      ('1981', 'Fransa\'da Renault ile ilk galibiyetini aldı'),
      ('1985', 'Fransa\'nın ilk Formula 1 dünya şampiyonu oldu'),
      ('1986', 'Son yarışta sürpriz yapıp unvanını korudu'),
      ('1993', 'Williams ile dördüncü şampiyonluğunu alıp bıraktı'),
    ],
    ['Profesör', 'The Professor'],
  ),
  'Mika Häkkinen': Legend(
    'McLaren ile 1998 ve 1999\'da üst üste şampiyon oldu. 1995\'te '
    'Adelaide\'deki ağır kazadan dönüp zirveye çıktı; Schumacher onu en saygı '
    'duyduğu rakibi olarak anlattı.',
    [
      ('1991', 'Lotus ile Formula 1\'e başladı'),
      ('1997', 'Jerez\'de ilk galibiyetini aldı'),
      ('1998', 'İlk dünya şampiyonluğunu kazandı'),
      ('2000', 'Spa\'da Zonta\'ya tur bindirirken Schumacher\'i geçti'),
    ],
    ['Uçan Finli'],
  ),
  'Jenson Button': Legend(
    'Yumuşak sürüşü ve değişken havadaki kararlarıyla tanınır. 2009\'da, '
    'sezondan hemen önce kurtarılan Brawn GP ile dünya şampiyonu oldu.',
    [
      ('2000', 'Williams ile 20 yaşında Formula 1\'e başladı'),
      ('2006', 'Macaristan\'da 14. sıradan ilk galibiyetine ulaştı'),
      ('2009', 'İlk yedi yarışın altısını kazanıp şampiyon oldu'),
      ('2011', 'Kanada\'da son sıradan gelip son turda kazandı'),
    ],
    ['JB'],
  ),
};

/// Portreler üstten kırpılır; yüzü aşağıda kalan fotoğraflar buraya yazılır.
Alignment photoAlignment(String name) => name == 'Nico Rosberg'
    ? const Alignment(0, 0.7)
    : Alignment.topCenter;
