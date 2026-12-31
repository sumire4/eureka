import 'dart:ui' show Color;

/// 2026 takım künyeleri (31 Aralık 2026 itibarıyla).
/// Kadro veya araç değiştiğinde yalnızca bu dosyayı güncellemek yeterli.
class TeamProfile {
  /// formula1.com görsel adresindeki takım adı.
  final String slug;

  /// OpenF1'in kullandığı takım adı.
  final String openF1Name;
  final Color color;
  final String car, powerUnit, base, firstEntry;

  /// Görev adı → kişi.
  final (String, String) boss, technical;
  final int constructorTitles, driverTitles;

  const TeamProfile({
    required this.slug,
    required this.openF1Name,
    required this.color,
    required this.car,
    required this.powerUnit,
    required this.base,
    required this.firstEntry,
    required this.boss,
    required this.technical,
    this.constructorTitles = 0,
    this.driverTitles = 0,
  });

  static const _images =
      'https://media.formula1.com/image/upload/c_lfill,w_800/q_auto/v1740000000/common/f1/2026';

  String get carImage => '$_images/$slug/2026${slug}carright.webp';
  String get logo => '$_images/$slug/2026${slug}logo.webp';
}

const _mercedesPu = 'Mercedes-AMG F1 M17';
const _ferrariPu = 'Ferrari 067/6';
const _redBullPu = 'Red Bull Ford DM01';

/// Anahtar, takım adında aranan parçadır. Sıra önemli: "Racing Bulls" ve
/// "RB F1 Team", "Red Bull"dan önce gelmeli.
const List<(List<String>, TeamProfile)> _profiles = [
  (
    ['racing bulls', 'rb f1', 'cash app'],
    TeamProfile(
      slug: 'racingbulls',
      openF1Name: 'Racing Bulls',
      color: Color(0xFF6C98FF),
      car: 'VCARB 03',
      powerUnit: _redBullPu,
      base: 'Faenza, İtalya',
      firstEntry: '2024 Bahreyn GP (2006\'dan beri Toro Rosso / AlphaTauri)',
      boss: ('Takım Patronu', 'Alan Permane'),
      technical: ('Teknik Başkan', 'Tim Goss'),
    ),
  ),
  (
    ['red bull'],
    TeamProfile(
      slug: 'redbullracing',
      openF1Name: 'Red Bull Racing',
      color: Color(0xFF4781D7),
      car: 'RB22',
      powerUnit: _redBullPu,
      base: 'Milton Keynes, İngiltere',
      firstEntry: '2005 Avustralya GP',
      boss: ('Takım Patronu', 'Laurent Mekies'),
      technical: ('Teknik Direktör', 'Pierre Waché'),
      constructorTitles: 6,
      driverTitles: 8,
    ),
  ),
  (
    ['mercedes'],
    TeamProfile(
      slug: 'mercedes',
      openF1Name: 'Mercedes',
      color: Color(0xFF00D7B6),
      car: 'W17',
      powerUnit: _mercedesPu,
      base: 'Brackley, İngiltere',
      firstEntry: '1954 Fransa GP',
      boss: ('Takım Patronu', 'Toto Wolff'),
      technical: ('Teknik Direktör', 'James Allison'),
      constructorTitles: 9,
      driverTitles: 10,
    ),
  ),
  (
    ['ferrari'],
    TeamProfile(
      slug: 'ferrari',
      openF1Name: 'Ferrari',
      color: Color(0xFFED1131),
      car: 'SF-26',
      powerUnit: _ferrariPu,
      base: 'Maranello, İtalya',
      firstEntry: '1950 Monako GP',
      boss: ('Takım Patronu', 'Benedetto Vigna (geçici)'),
      technical: ('Teknik Direktör', 'Loïc Serra'),
      constructorTitles: 16,
      driverTitles: 15,
    ),
  ),
  (
    ['mclaren'],
    TeamProfile(
      slug: 'mclaren',
      openF1Name: 'McLaren',
      color: Color(0xFFF47600),
      car: 'MCL40',
      powerUnit: _mercedesPu,
      base: 'Woking, İngiltere',
      firstEntry: '1966 Monako GP',
      boss: ('Takım Patronu', 'Andrea Stella'),
      technical: ('Teknik Başkan', 'Rob Marshall'),
      constructorTitles: 10,
      driverTitles: 13,
    ),
  ),
  (
    ['aston'],
    TeamProfile(
      slug: 'astonmartin',
      openF1Name: 'Aston Martin',
      color: Color(0xFF229971),
      car: 'AMR26',
      powerUnit: 'Honda RA626H',
      base: 'Silverstone, İngiltere',
      firstEntry: '1959 Hollanda GP',
      boss: ('Takım Patronu', 'Jonathan Wheatley'),
      technical: ('Teknik Ortak', 'Adrian Newey'),
    ),
  ),
  (
    ['alpine'],
    TeamProfile(
      slug: 'alpine',
      openF1Name: 'Alpine',
      color: Color(0xFF00A1E8),
      car: 'A526',
      powerUnit: _mercedesPu,
      base: 'Enstone, İngiltere',
      firstEntry: '2021 Bahreyn GP',
      boss: ('Genel Direktör', 'Steve Nielsen'),
      technical: ('Teknik Direktör', 'David Sanchez'),
    ),
  ),
  (
    ['williams'],
    TeamProfile(
      slug: 'williams',
      openF1Name: 'Williams',
      color: Color(0xFF1868DB),
      car: 'FW48',
      powerUnit: _mercedesPu,
      base: 'Grove, İngiltere',
      firstEntry: '1977 İspanya GP',
      boss: ('Takım Patronu', 'James Vowles'),
      technical: ('Teknik Başkan', 'Pat Fry'),
      constructorTitles: 9,
      driverTitles: 7,
    ),
  ),
  (
    ['haas'],
    TeamProfile(
      slug: 'haasf1team',
      openF1Name: 'Haas F1 Team',
      color: Color(0xFF9C9FA2),
      car: 'VF-26',
      powerUnit: _ferrariPu,
      base: 'Kannapolis, ABD',
      firstEntry: '2016 Avustralya GP',
      boss: ('Takım Patronu', 'Ayao Komatsu'),
      technical: ('Teknik Direktör', 'Andrea De Zordo'),
    ),
  ),
  (
    ['audi', 'sauber'],
    TeamProfile(
      slug: 'audi',
      openF1Name: 'Audi',
      color: Color(0xFFF50537),
      car: 'R26',
      powerUnit: 'Audi AFR 26 Hybrid',
      base: 'Hinwil, İsviçre',
      firstEntry: '2026 Avustralya GP',
      boss: ('Takım Patronu', 'Mattia Binotto'),
      technical: ('Teknik Direktör', 'James Key'),
    ),
  ),
  (
    ['cadillac'],
    TeamProfile(
      slug: 'cadillac',
      openF1Name: 'Cadillac',
      color: Color(0xFF909090),
      car: 'MAC-26',
      powerUnit: _ferrariPu,
      base: 'Fishers, ABD',
      firstEntry: '2026 Avustralya GP',
      boss: ('Takım Patronu', 'Marcin Budkowski'),
      technical: ('Teknik Başkan', 'Nick Chester'),
    ),
  ),
];

/// Takım künyesi; tanınmayan takımda null.
TeamProfile? teamProfileOf(String name) {
  final lower = name.toLowerCase();
  for (final (keys, profile) in _profiles) {
    if (keys.any(lower.contains)) return profile;
  }
  return null;
}
