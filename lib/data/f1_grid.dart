import 'package:flutter/cupertino.dart';
import '../core/lang.dart';

/// Takım ve pilot listeleri (güncel kadro + eski takımlar ve efsaneler).
/// Sezon değiştiğinde yalnızca bu dosyayı güncellemek yeterli.
class F1Team {
  final String name;
  final Color color;
  final List<String> drivers;

  /// Yalnızca eski takımlarda dolu: "1958–1994".
  final String? years;
  const F1Team(this.name, this.color, this.drivers) : years = null;
  const F1Team.legacy(this.name, this.color, this.years) : drivers = const [];
}

/// Artık yarışmayan pilot. [team] en çok özdeşleştiği takım.
class F1LegacyDriver {
  final String name;
  final String team;
  final int from;
  final int to;
  final int titles;
  const F1LegacyDriver(this.name, this.team, this.from, this.to, [this.titles = 0]);

  String get subtitle =>
      tx('$team · $from–$to${titles > 0 ? ' · $titles× şampiyon' : ''}',
          '$team · $from–$to${titles > 0 ? ' · $titles× champion' : ''}');
}

/// 2026 kadrosu.
const List<F1Team> kF1Teams = [
  F1Team('McLaren', Color(0xFFFF8000), ['Lando Norris', 'Oscar Piastri']),
  F1Team('Ferrari', Color(0xFFE10600), ['Charles Leclerc', 'Lewis Hamilton']),
  F1Team('Red Bull Racing', Color(0xFF3671C6), ['Max Verstappen', 'Isack Hadjar']),
  F1Team('Mercedes', Color(0xFF27F4D2), ['George Russell', 'Andrea Kimi Antonelli']),
  F1Team('Aston Martin', Color(0xFF229971), ['Fernando Alonso', 'Lance Stroll']),
  F1Team('Alpine', Color(0xFFFF87BC), ['Pierre Gasly', 'Franco Colapinto']),
  F1Team('Williams', Color(0xFF64C4FF), ['Alexander Albon', 'Carlos Sainz']),
  F1Team('Racing Bulls', Color(0xFF6692FF), ['Liam Lawson', 'Arvid Lindblad']),
  F1Team('Haas', Color(0xFFB6BABD), ['Esteban Ocon', 'Oliver Bearman']),
  F1Team('Audi', Color(0xFFBB0A30), ['Nico Hülkenberg', 'Gabriel Bortoleto']),
  F1Team('Cadillac', Color(0xFF1E1E1E), ['Sergio Pérez', 'Valtteri Bottas']),
];

const List<F1Team> kLegacyTeams = [
  F1Team.legacy('AlphaTauri', Color(0xFF2B4562), '2020–2023'),
  F1Team.legacy('Alfa Romeo', Color(0xFF900000), '1950–2023'),
  F1Team.legacy('Sauber', Color(0xFF52E252), '1993–2025'),
  F1Team.legacy('Renault', Color(0xFFFFF500), '1977–2020'),
  F1Team.legacy('Racing Point', Color(0xFFF596C8), '2018–2020'),
  F1Team.legacy('Toro Rosso', Color(0xFF469BFF), '2006–2019'),
  F1Team.legacy('Force India', Color(0xFFF58020), '2008–2018'),
  F1Team.legacy('Marussia', Color(0xFFB02A30), '2012–2015'),
  F1Team.legacy('Lotus F1', Color(0xFFB8975A), '2012–2015'),
  F1Team.legacy('Caterham', Color(0xFF0B6B3A), '2012–2014'),
  F1Team.legacy('HRT', Color(0xFFB2945E), '2010–2012'),
  F1Team.legacy('Virgin Racing', Color(0xFFC82E37), '2010–2011'),
  F1Team.legacy('Brawn GP', Color(0xFFB8FD6E), '2009'),
  F1Team.legacy('BMW Sauber', Color(0xFF1C69D4), '2006–2009'),
  F1Team.legacy('Toyota', Color(0xFFEB0A1E), '2002–2009'),
  F1Team.legacy('Honda', Color(0xFFCC0000), '1964–2008'),
  F1Team.legacy('Super Aguri', Color(0xFFD9001B), '2006–2008'),
  F1Team.legacy('Spyker', Color(0xFFFF6A00), '2007'),
  F1Team.legacy('BAR', Color(0xFFA6192E), '1999–2005'),
  F1Team.legacy('Jordan', Color(0xFFFFD700), '1991–2005'),
  F1Team.legacy('Minardi', Color(0xFFE6C200), '1985–2005'),
  F1Team.legacy('Jaguar', Color(0xFF00594C), '2000–2004'),
  F1Team.legacy('Arrows', Color(0xFFFF7A00), '1978–2002'),
  F1Team.legacy('Benetton', Color(0xFF00A3E0), '1986–2001'),
  F1Team.legacy('Prost', Color(0xFF1F3C88), '1997–2001'),
  F1Team.legacy('Stewart', Color(0xFF8A95A5), '1997–1999'),
  F1Team.legacy('Tyrrell', Color(0xFF1D3F8F), '1970–1998'),
  F1Team.legacy('Ligier', Color(0xFF0055A4), '1976–1996'),
  F1Team.legacy('Team Lotus', Color(0xFF00693E), '1958–1994'),
  F1Team.legacy('Larrousse', Color(0xFF2E7D6B), '1987–1994'),
  F1Team.legacy('Brabham', Color(0xFF1E5AA8), '1962–1992'),
  F1Team.legacy('March', Color(0xFFD35400), '1970–1992'),
  F1Team.legacy('Toleman', Color(0xFF3D6FB6), '1981–1985'),
  F1Team.legacy('Shadow', Color(0xFF4A4A4A), '1973–1980'),
  F1Team.legacy('Wolf', Color(0xFFC9A227), '1977–1979'),
  F1Team.legacy('Hesketh', Color(0xFFB0B7BF), '1973–1978'),
  F1Team.legacy('BRM', Color(0xFF1B4D3E), '1951–1977'),
  F1Team.legacy('Matra', Color(0xFF2A52BE), '1967–1972'),
  F1Team.legacy('Cooper', Color(0xFF0F5132), '1950–1969'),
  F1Team.legacy('Vanwall', Color(0xFF005C3B), '1954–1960'),
  F1Team.legacy('Maserati', Color(0xFF9B1B30), '1950–1960'),
];

const List<F1LegacyDriver> kLegacyDrivers = [
  // 2010 ve sonrası
  F1LegacyDriver('Yuki Tsunoda', 'Racing Bulls', 2021, 2025),
  F1LegacyDriver('Jack Doohan', 'Alpine', 2024, 2025),
  F1LegacyDriver('Daniel Ricciardo', 'Red Bull Racing', 2011, 2024),
  F1LegacyDriver('Kevin Magnussen', 'Haas', 2014, 2024),
  F1LegacyDriver('Zhou Guanyu', 'Sauber', 2022, 2024),
  F1LegacyDriver('Logan Sargeant', 'Williams', 2023, 2024),
  F1LegacyDriver('Nyck de Vries', 'AlphaTauri', 2022, 2023),
  F1LegacyDriver('Mick Schumacher', 'Haas', 2021, 2022),
  F1LegacyDriver('Nicholas Latifi', 'Williams', 2020, 2022),
  F1LegacyDriver('Antonio Giovinazzi', 'Alfa Romeo', 2017, 2021),
  F1LegacyDriver('Daniil Kvyat', 'Toro Rosso', 2014, 2020),
  F1LegacyDriver('Pastor Maldonado', 'Williams', 2011, 2015),
  F1LegacyDriver('Jules Bianchi', 'Marussia', 2013, 2014),
  // 1990'lar ve 2000'ler
  F1LegacyDriver('Sebastian Vettel', 'Red Bull Racing', 2007, 2022, 4),
  F1LegacyDriver('Kimi Räikkönen', 'Ferrari', 2001, 2021, 1),
  F1LegacyDriver('Robert Kubica', 'BMW Sauber', 2006, 2021),
  F1LegacyDriver('Romain Grosjean', 'Lotus F1', 2009, 2020),
  F1LegacyDriver('Jenson Button', 'Brawn GP', 2000, 2017, 1),
  F1LegacyDriver('Felipe Massa', 'Ferrari', 2002, 2017),
  F1LegacyDriver('Nico Rosberg', 'Mercedes', 2006, 2016, 1),
  F1LegacyDriver('Kamui Kobayashi', 'Sauber', 2009, 2014),
  F1LegacyDriver('Mark Webber', 'Red Bull Racing', 2002, 2013),
  F1LegacyDriver('Heikki Kovalainen', 'McLaren', 2007, 2013),
  F1LegacyDriver('Michael Schumacher', 'Ferrari', 1991, 2012, 7),
  F1LegacyDriver('Rubens Barrichello', 'Ferrari', 1993, 2011),
  F1LegacyDriver('Jarno Trulli', 'Toyota', 1997, 2011),
  F1LegacyDriver('Nick Heidfeld', 'BMW Sauber', 2000, 2011),
  F1LegacyDriver('Giancarlo Fisichella', 'Renault', 1996, 2009),
  F1LegacyDriver('David Coulthard', 'McLaren', 1994, 2008),
  F1LegacyDriver('Ralf Schumacher', 'Williams', 1997, 2007),
  F1LegacyDriver('Jacques Villeneuve', 'Williams', 1996, 2006, 1),
  F1LegacyDriver('Juan Pablo Montoya', 'Williams', 2001, 2006),
  F1LegacyDriver('Eddie Irvine', 'Ferrari', 1993, 2002),
  F1LegacyDriver('Mika Häkkinen', 'McLaren', 1991, 2001, 2),
  F1LegacyDriver('Damon Hill', 'Williams', 1992, 1999, 1),
  // 1970'ler ve 1980'ler
  F1LegacyDriver('Ayrton Senna', 'McLaren', 1984, 1994, 3),
  F1LegacyDriver('Alain Prost', 'McLaren', 1980, 1993, 4),
  F1LegacyDriver('Nigel Mansell', 'Williams', 1980, 1995, 1),
  F1LegacyDriver('Nelson Piquet', 'Brabham', 1978, 1991, 3),
  F1LegacyDriver('Niki Lauda', 'Ferrari', 1971, 1985, 3),
  F1LegacyDriver('Jean Alesi', 'Ferrari', 1989, 2001),
  F1LegacyDriver('Gerhard Berger', 'Ferrari', 1984, 1997),
  F1LegacyDriver('Riccardo Patrese', 'Williams', 1977, 1993),
  F1LegacyDriver('René Arnoux', 'Renault', 1978, 1989),
  F1LegacyDriver('Keke Rosberg', 'Williams', 1978, 1986, 1),
  F1LegacyDriver('Alan Jones', 'Williams', 1975, 1986, 1),
  F1LegacyDriver('Gilles Villeneuve', 'Ferrari', 1977, 1982),
  F1LegacyDriver('Jody Scheckter', 'Ferrari', 1972, 1980, 1),
  F1LegacyDriver('Emerson Fittipaldi', 'Team Lotus', 1970, 1980, 2),
  F1LegacyDriver('James Hunt', 'McLaren', 1973, 1979, 1),
  F1LegacyDriver('Ronnie Peterson', 'Team Lotus', 1970, 1978),
  F1LegacyDriver('François Cevert', 'Tyrrell', 1970, 1973),
  // 1950'ler ve 1960'lar
  F1LegacyDriver('Mario Andretti', 'Team Lotus', 1968, 1982, 1),
  F1LegacyDriver('Jacky Ickx', 'Ferrari', 1966, 1979),
  F1LegacyDriver('Graham Hill', 'BRM', 1958, 1975, 2),
  F1LegacyDriver('Denny Hulme', 'McLaren', 1965, 1974, 1),
  F1LegacyDriver('Jackie Stewart', 'Tyrrell', 1965, 1973, 3),
  F1LegacyDriver('John Surtees', 'Ferrari', 1960, 1972, 1),
  F1LegacyDriver('Jochen Rindt', 'Team Lotus', 1964, 1970, 1),
  F1LegacyDriver('Jack Brabham', 'Brabham', 1955, 1970, 3),
  F1LegacyDriver('Bruce McLaren', 'McLaren', 1958, 1970),
  F1LegacyDriver('Jim Clark', 'Team Lotus', 1960, 1968, 2),
  F1LegacyDriver('Phil Hill', 'Ferrari', 1958, 1964, 1),
  F1LegacyDriver('Stirling Moss', 'Vanwall', 1951, 1961),
  F1LegacyDriver('Juan Manuel Fangio', 'Mercedes', 1950, 1958, 5),
  F1LegacyDriver('Mike Hawthorn', 'Ferrari', 1952, 1958, 1),
  F1LegacyDriver('Alberto Ascari', 'Ferrari', 1950, 1955, 2),
  F1LegacyDriver('Giuseppe Farina', 'Alfa Romeo', 1950, 1955, 1),
];

/// Takım adına göre renk; bulunamazsa uygulama kırmızısı.
Color teamColor(String teamName) {
  for (final t in kF1Teams.followedBy(kLegacyTeams)) {
    if (t.name == teamName) return t.color;
  }
  return const Color(0xFFE10600);
}

/// Pilotun takımı (liste ve rozet gösterimi için).
String? teamOfDriver(String driver) {
  for (final t in kF1Teams) {
    if (t.drivers.contains(driver)) return t.name;
  }
  for (final d in kLegacyDrivers) {
    if (d.name == driver) return d.team;
  }
  return null;
}
