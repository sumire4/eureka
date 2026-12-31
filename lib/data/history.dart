import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

typedef _Json = Map<String, dynamic>;

/// Tamamlanmış sezonların kariyer ve pist geçmişi. Uygulamayla gelir, internet
/// gerektirmez. Sezon bitince `node tool/build_history.mjs` ile yenilenir.
class F1History {
  /// Verilerin kapsadığı son sezon.
  final int until;
  final Map<String, DriverHistory> drivers;
  final Map<String, TeamHistory> teams;
  final Map<String, CircuitHistory> circuits;

  F1History._(this.until, this.drivers, this.teams, this.circuits);

  factory F1History.parse(String source) {
    final j = json.decode(source) as _Json;
    Map<String, T> map<T>(String key, T Function(_Json) of) => {
          for (final e in (j[key] as _Json).entries)
            e.key: of(e.value as _Json),
        };
    return F1History._(
      j['until'] as int,
      map('drivers', DriverHistory._),
      map('teams', TeamHistory._),
      map('circuits', CircuitHistory._),
    );
  }

  static Future<F1History>? _cached;
  static Future<F1History> load() => _cached ??= rootBundle
      .loadString('assets/data/history.json')
      .then(F1History.parse);

  DriverHistory? driverById(String id) =>
      drivers.values.where((d) => d.id == id).firstOrNull;

  TeamHistory? teamById(String id) =>
      teams.values.where((t) => t.ids.contains(id)).firstOrNull;
}

/// "2008 Italian GP" biçiminde yarış.
String? _race(Object? v) => v is List
    ? '${v[0]} ${(v[1] as String).replaceAll('Grand Prix', 'GP')}'
    : null;

class CareerSeason {
  final int year;

  /// 0: sıralamaya girmedi.
  final int position;
  final double points;
  final int wins;

  /// Takım sezonlarında boş.
  final String team;
  CareerSeason._(List<dynamic> r)
      : year = r[0] as int,
        position = r[1] as int,
        points = (r[2] as num).toDouble(),
        wins = r[3] as int,
        team = r.length > 4 ? r[4] as String : '';
}

List<CareerSeason> _seasons(_Json j) => [
      for (final r in j['seasons'] as List) CareerSeason._(r as List),
    ];

List<(String, int)> _counts(Object? v) => [
      for (final r in (v as List? ?? const [])) (r[0] as String, r[1] as int),
    ];

class DriverHistory {
  final String id, nationality;
  final String? number, photo, wiki;
  final DateTime? born;
  final int races, wins, podiums, poles;
  final String? firstRace, lastRace, firstWin, lastWin;

  /// En çok kazandığı pist ve galibiyet sayısı.
  final (String, int)? bestTrack;
  final List<CareerSeason> seasons;

  DriverHistory._(_Json j)
      : id = j['id'] as String,
        nationality = j['nat'] as String? ?? '',
        number = j['number'] as String?,
        photo = j['photo'] as String?,
        wiki = j['wiki'] as String?,
        born = DateTime.tryParse(j['born'] as String? ?? ''),
        races = j['races'] as int,
        wins = j['wins'] as int,
        podiums = j['podiums'] as int,
        poles = j['poles'] as int,
        firstRace = _race(j['first']),
        lastRace = _race(j['last']),
        firstWin = _race(j['firstWin']),
        lastWin = _race(j['lastWin']),
        bestTrack = j['tracks'] == null
            ? null
            : (j['tracks'][0] as String, j['tracks'][1] as int),
        seasons = _seasons(j);

  Iterable<int> get titles =>
      seasons.where((s) => s.position == 1).map((s) => s.year);
}

class TeamHistory {
  final List<String> ids;
  final int races, wins, podiums, poles;
  final List<int> titles;

  /// Takımın pilotlar şampiyonları: (yıl, ad).
  final List<(int, String)> champions;
  final String? firstWin, lastWin;
  final List<(String, int)> topDrivers;
  final List<CareerSeason> seasons;

  TeamHistory._(_Json j)
      : ids = (j['ids'] as List).cast<String>(),
        races = j['races'] as int,
        wins = j['wins'] as int,
        podiums = j['podiums'] as int,
        poles = j['poles'] as int,
        titles = (j['titles'] as List).cast<int>(),
        champions = [
          for (final c in j['champions'] as List) (c[0] as int, c[1] as String)
        ],
        firstWin = _race(j['firstWin']),
        lastWin = _race(j['lastWin']),
        topDrivers = _counts(j['topDrivers']),
        seasons = _seasons(j);
}

class CircuitHistory {
  final int races, first, last;

  /// Son kazananlar, yeniden eskiye: (yıl, pilot, takım).
  final List<(int, String, String)> winners;
  final List<(String, int)> topDrivers, topTeams;

  CircuitHistory._(_Json j)
      : races = j['races'] as int,
        first = j['first'] as int,
        last = j['last'] as int,
        winners = [
          for (final w in j['winners'] as List)
            (w[0] as int, w[1] as String, w[2] as String)
        ],
        topDrivers = _counts(j['topDrivers']),
        topTeams = _counts(j['topTeams']);
}
