/// Pist verileri: favori pist seçimi ve yarış detay ekranı ortak kullanır.
class F1Circuit {
  final String name;
  final String country;
  final int firstGp;

  /// Güncel takvimdeki pistlerde dolu.
  final double? lengthKm;
  final int? laps;

  /// OpenF1 pist adıyla eşleştirme için küçük harfli anahtarlar.
  final List<String> keys;

  /// formula1.com pist haritası dosya adı.
  final String? map;

  const F1Circuit(this.name, this.country, this.firstGp,
      {this.lengthKm, this.laps, this.keys = const [], this.map});

  bool get isCurrent => lengthKm != null;

  /// Yarış mesafesi (yaklaşık, tur × uzunluk).
  double? get distanceKm =>
      lengthKm == null || laps == null ? null : lengthKm! * laps!;

  String? get mapUrl => map == null
      ? null
      : 'https://media.formula1.com/image/upload/f_auto,c_limit,w_1440,q_auto/f_auto/q_auto/content/dam/fom-website/2018-redesign-assets/Circuit%20maps%2016x9/${map}_Circuit.png';

  /// Önce pist adıyla, bulunamazsa yarış adıyla eşleştirir.
  static F1Circuit? find(String circuitName, [String meetingName = '']) {
    for (final text in [circuitName.toLowerCase(), meetingName.toLowerCase()]) {
      if (text.isEmpty) continue;
      for (final c in kCircuits) {
        if (c.keys.any(text.contains)) return c;
      }
    }
    return null;
  }
}

const List<F1Circuit> kCircuits = [
  // 2026–2027 takvimleri
  F1Circuit('Albert Park', 'Avustralya', 1996, lengthKm: 5.278, laps: 58, keys: ['melbourne', 'albert park', 'australian'], map: 'Australia'),
  F1Circuit('Şanghay', 'Çin', 2004, lengthKm: 5.451, laps: 56, keys: ['shanghai', 'chinese'], map: 'China'),
  F1Circuit('Suzuka', 'Japonya', 1987, lengthKm: 5.807, laps: 53, keys: ['suzuka', 'japanese'], map: 'Japan'),
  F1Circuit('Bahreyn (Sakhir)', 'Bahreyn', 2004, lengthKm: 5.412, laps: 57, keys: ['sakhir', 'bahrain'], map: 'Bahrain'),
  F1Circuit('Cidde', 'Suudi Arabistan', 2021, lengthKm: 6.174, laps: 50, keys: ['jeddah', 'saudi'], map: 'Saudi_Arabia'),
  F1Circuit('Miami', 'ABD', 2022, lengthKm: 5.412, laps: 57, keys: ['miami'], map: 'Miami'),
  F1Circuit('Gilles Villeneuve', 'Kanada', 1978, lengthKm: 4.361, laps: 70, keys: ['montreal', 'montréal', 'canadian'], map: 'Canada'),
  F1Circuit('Monako', 'Monako', 1950, lengthKm: 3.337, laps: 78, keys: ['monte carlo', 'monaco'], map: 'Monaco'),
  F1Circuit('Barcelona-Catalunya', 'İspanya', 1991, lengthKm: 4.657, laps: 66, keys: ['catalunya', 'barcelona'], map: 'Spain'),
  F1Circuit('Algarve (Portimão)', 'Portekiz', 2020, lengthKm: 4.653, laps: 66, keys: ['algarve', 'portim', 'portuguese']),
  F1Circuit('Red Bull Ring', 'Avusturya', 1970, lengthKm: 4.326, laps: 71, keys: ['spielberg', 'red bull ring', 'austrian'], map: 'Austria'),
  F1Circuit('Silverstone', 'Birleşik Krallık', 1950, lengthKm: 5.891, laps: 52, keys: ['silverstone', 'british'], map: 'Great_Britain'),
  F1Circuit('Spa-Francorchamps', 'Belçika', 1950, lengthKm: 7.004, laps: 44, keys: ['francorchamps', 'belgian'], map: 'Belgium'),
  F1Circuit('Hungaroring', 'Macaristan', 1986, lengthKm: 4.381, laps: 70, keys: ['hungaroring', 'hungarian'], map: 'Hungary'),
  F1Circuit('Zandvoort', 'Hollanda', 1952, lengthKm: 4.259, laps: 72, keys: ['zandvoort', 'dutch'], map: 'Netherlands'),
  F1Circuit('Monza', 'İtalya', 1950, lengthKm: 5.793, laps: 53, keys: ['monza', 'italian'], map: 'Italy'),
  F1Circuit('Madring', 'İspanya', 2026, lengthKm: 5.416, laps: 57, keys: ['madring', 'madrid', 'spanish']),
  F1Circuit('Bakü', 'Azerbaycan', 2016, lengthKm: 6.003, laps: 51, keys: ['baku', 'azerbaijan'], map: 'Baku'),
  F1Circuit('İstanbul Park', 'Türkiye', 2005, lengthKm: 5.338, laps: 58, keys: ['istanbul', 'turkish'], map: 'Turkey'),
  F1Circuit('Sepang', 'Malezya', 1999, lengthKm: 5.543, laps: 56, keys: ['kuala lumpur', 'sepang']),
  F1Circuit('Marina Bay', 'Singapur', 2008, lengthKm: 4.927, laps: 62, keys: ['singapore', 'marina bay'], map: 'Singapore'),
  F1Circuit('Circuit of the Americas', 'ABD', 2012, lengthKm: 5.513, laps: 56, keys: ['austin', 'americas', 'united states'], map: 'USA'),
  F1Circuit('Hermanos Rodríguez', 'Meksika', 1963, lengthKm: 4.304, laps: 71, keys: ['mexico', 'mexican', 'hermanos'], map: 'Mexico'),
  F1Circuit('Interlagos', 'Brezilya', 1973, lengthKm: 4.309, laps: 71, keys: ['interlagos', 'são paulo', 'sao paulo'], map: 'Brazil'),
  F1Circuit('Las Vegas', 'ABD', 2023, lengthKm: 6.201, laps: 50, keys: ['las vegas'], map: 'Las_Vegas'),
  F1Circuit('Lusail', 'Katar', 2021, lengthKm: 5.419, laps: 57, keys: ['lusail', 'qatar'], map: 'Qatar'),
  F1Circuit('Yas Marina', 'Abu Dabi', 2009, lengthKm: 5.281, laps: 58, keys: ['yas marina', 'abu dhabi'], map: 'Abu_Dhabi'),

  // Klasikler
  F1Circuit('Imola', 'İtalya', 1980, keys: ['imola', 'emilia'], map: 'Emilia_Romagna'),
  F1Circuit('Nürburgring', 'Almanya', 1951),
  F1Circuit('Hockenheimring', 'Almanya', 1970),
  F1Circuit('Magny-Cours', 'Fransa', 1991),
  F1Circuit('Paul Ricard', 'Fransa', 1971),
  F1Circuit('Mugello', 'İtalya', 2020),
  F1Circuit('Estoril', 'Portekiz', 1984),
  F1Circuit('Jerez', 'İspanya', 1986),
  F1Circuit('Valencia', 'İspanya', 2008),
  F1Circuit('Jarama', 'İspanya', 1968),
  F1Circuit('Indianapolis', 'ABD', 2000),
  F1Circuit('Watkins Glen', 'ABD', 1961),
  F1Circuit('Long Beach', 'ABD', 1976),
  F1Circuit('Fuji', 'Japonya', 1976),
  F1Circuit('Buddh', 'Hindistan', 2011),
  F1Circuit('Yeongam', 'Güney Kore', 2010),
  F1Circuit('Soçi', 'Rusya', 2014),
  F1Circuit('Adelaide', 'Avustralya', 1985),
  F1Circuit('Kyalami', 'Güney Afrika', 1967),
  F1Circuit('Brands Hatch', 'Birleşik Krallık', 1964),
  F1Circuit('Aintree', 'Birleşik Krallık', 1955),
  F1Circuit('Buenos Aires', 'Arjantin', 1953),
  F1Circuit('Jacarepaguá', 'Brezilya', 1978),
  F1Circuit('Zolder', 'Belçika', 1973),
  F1Circuit('Dijon-Prenois', 'Fransa', 1974),
  F1Circuit('Reims', 'Fransa', 1950),
  F1Circuit('Anderstorp', 'İsveç', 1973),
];
