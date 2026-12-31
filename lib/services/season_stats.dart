import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../views/ai/race_analysis_data.dart' show DriverInfo, Json, OpenF1;
import '../core/lang.dart';

// Sezon istatistikleri. Yarış sonuçları ve grid Jolpica'dan; sıralama turları,
// puan gelişimi, pit, lastik, geçiş ve hız verileri OpenF1'den gelir.

int? _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v');
double? _num(Object? v) => v is num ? v.toDouble() : double.tryParse('$v');

/// Bir pilotun tek bir yarıştaki sonucu.
class RaceEntry {
  final int round;
  final String name, country, date, driverId, code, driverName, number;
  final String constructorId;

  /// 0: pit yolundan başladı.
  final int grid;

  /// Yarış dışı kaldıysa null.
  final int? position;
  final double points;
  final bool fastestLap;

  const RaceEntry({
    required this.round,
    required this.name,
    required this.country,
    required this.date,
    required this.driverId,
    required this.code,
    required this.driverName,
    required this.number,
    required this.constructorId,
    required this.grid,
    required this.position,
    required this.points,
    required this.fastestLap,
  });

  bool get out => position == null;

  static List<RaceEntry> parse(Json root) {
    final races = root['MRData']?['RaceTable']?['Races'] as List? ?? [];
    return [
      for (final r in races)
        for (final e in r['Results'] as List? ?? [])
          RaceEntry(
            round: _int(r['round']) ?? 0,
            name: '${r['raceName']}'.replaceAll('Grand Prix', 'GP'),
            country: '${r['Circuit']?['Location']?['country'] ?? ''}',
            date: '${r['date']}',
            driverId: '${e['Driver']?['driverId']}',
            code: '${e['Driver']?['code'] ?? ''}',
            driverName:
                '${e['Driver']?['givenName'] ?? ''} ${e['Driver']?['familyName'] ?? ''}'
                    .trim(),
            number: '${e['number']}',
            constructorId: '${e['Constructor']?['constructorId']}',
            grid: _int(e['grid']) ?? 0,
            // Yarışı bırakan pilota da sıra yazılabiliyor; "status" belirleyici.
            position: _finished('${e['status']}') ? _int(e['positionText']) : null,
            points: _num(e['points']) ?? 0,
            fastestLap: '${e['FastestLap']?['rank']}' == '1',
          ),
    ];
  }

  static bool _finished(String status) =>
      status == 'Finished' || status == 'Lapped' || status.startsWith('+');
}

/// Yarış sonuçlarının özeti.
class SeasonSummary {
  final int wins, podiums, inPoints, outs, fastestLaps;
  final double? avgGrid, avgFinish, avgGain;

  const SeasonSummary({
    required this.wins,
    required this.podiums,
    required this.inPoints,
    required this.outs,
    required this.fastestLaps,
    required this.avgGrid,
    required this.avgFinish,
    required this.avgGain,
  });

  factory SeasonSummary.of(List<RaceEntry> races) {
    double? avg(Iterable<num> v) =>
        v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;
    final done = races.where((r) => !r.out);
    int top(int n) => done.where((r) => r.position! <= n).length;
    return SeasonSummary(
      wins: top(1),
      podiums: top(3),
      inPoints: races.where((r) => r.points > 0).length,
      outs: races.where((r) => r.out).length,
      fastestLaps: races.where((r) => r.fastestLap).length,
      avgGrid: avg(races.where((r) => r.grid > 0).map((r) => r.grid)),
      avgFinish: avg(done.map((r) => r.position!)),
      avgGain: avg(done.where((r) => r.grid > 0).map((r) => r.grid - r.position!)),
    );
  }
}

/// Aynı takımdaki iki pilotun karşılaştırması (yalnızca birlikte yarıştıkları
/// hafta sonları).
class TeammateDuel {
  final RaceEntry a, b;
  final int raceA, raceB;
  final double pointsA, pointsB;
  final int qualiA, qualiB;

  const TeammateDuel(this.a, this.b, this.raceA, this.raceB, this.pointsA,
      this.pointsB, this.qualiA, this.qualiB);

  TeammateDuel withQuali(int qa, int qb) =>
      TeammateDuel(a, b, raceA, raceB, pointsA, pointsB, qa, qb);

  /// [team]: takımın bütün yarış sonuçları. [driverId] verilmezse en çok
  /// yarışan iki pilot karşılaştırılır.
  static TeammateDuel? of(List<RaceEntry> team, [String? driverId]) {
    final pairs = pairsOf(team, driverId);
    if (pairs.isEmpty) return null;
    var ra = 0, rb = 0;
    double pa = 0, pb = 0;
    for (final (x, y) in pairs) {
      pa += x.points;
      pb += y.points;
      if (x.out || y.out) continue;
      x.position! < y.position! ? ra++ : rb++;
    }
    return TeammateDuel(pairs.last.$1, pairs.last.$2, ra, rb, pa, pb, 0, 0);
  }

  static List<(RaceEntry, RaceEntry)> pairsOf(List<RaceEntry> team,
      [String? driverId]) {
    final counts = <String, int>{};
    for (final e in team) {
      counts[e.driverId] = (counts[e.driverId] ?? 0) + 1;
    }
    final order = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    final me = driverId ?? order.firstOrNull;
    if (me == null) return [];

    final mine = {for (final e in team) if (e.driverId == me) e.round: e};
    final byMate = <String, List<(RaceEntry, RaceEntry)>>{};
    for (final e in team) {
      final m = mine[e.round];
      if (e.driverId != me && m != null) {
        (byMate[e.driverId] ??= []).add((m, e));
      }
    }
    if (byMate.isEmpty) return [];
    return byMate.values.reduce((a, b) => b.length > a.length ? b : a);
  }
}

class QualiSummary {
  final int first, q3, total;
  final double average;
  const QualiSummary(this.first, this.q3, this.total, this.average);
}

class PitSummary {
  final double best, typical;
  final int stops;
  const PitSummary(this.best, this.typical, this.stops);

  static PitSummary? of(Iterable<double> durations) {
    final v = durations.where((d) => d > 0).toList()..sort();
    if (v.isEmpty) return null;
    // Uzun arıza duruşları ortalamayı bozar; ortanca gerçeğe daha yakın.
    final mid = v.length ~/ 2;
    final median = v.length.isOdd ? v[mid] : (v[mid - 1] + v[mid]) / 2;
    return PitSummary(v.first, median, v.length);
  }
}

class TopSpeed {
  final int kmh;
  final String place;
  const TopSpeed(this.kmh, this.place);
}

/// Puan grafiği: kendi çizgisi ve şampiyona liderininki.
class PointsHistory {
  final List<double> own, leader;
  final bool isLeader;
  const PointsHistory(this.own, this.leader, this.isLeader);
}

/// Biten yarışları olan son sezonun OpenF1 seansları.
class SeasonIndex {
  final int year;
  final Map<int, Json> sessions;
  final List<int> raceKeys;
  const SeasonIndex(this.year, this.sessions, this.raceKeys);

  Map<String, String> get range => {
        'session_key>': '${sessions.keys.reduce(math.min)}',
        'session_key<': '${sessions.keys.reduce(math.max)}',
      };

  String nameOf(Object? key) => '${sessions[_int(key)]?['session_name'] ?? ''}';

  static SeasonIndex? build(int year, List<Json> rows, DateTime now) {
    final done = <int, Json>{
      for (final s in rows)
        if (s['is_cancelled'] != true &&
            (DateTime.tryParse('${s['date_end']}')?.isBefore(now) ?? false) &&
            const {'Race', 'Sprint', 'Qualifying'}.contains(s['session_name']))
          _int(s['session_key'])!: s,
    };
    final races = [
      for (final e in done.entries)
        if (e.value['session_name'] == 'Race') e.key,
    ]..sort((a, b) =>
        '${done[a]!['date_start']}'.compareTo('${done[b]!['date_start']}'));
    return races.isEmpty ? null : SeasonIndex(year, done, races);
  }
}

class SeasonStats {
  SeasonStats._();
  static final instance = SeasonStats._();

  final _api = OpenF1.instance;
  final _jolpica = <String, (DateTime, Json)>{};

  void clearCache() {
    _jolpica.clear();
    _api.clearCache();
  }

  Future<SeasonIndex> season() async {
    final now = DateTime.now().toUtc();
    for (final year in [now.year, now.year - 1]) {
      final rows = await _api.get('sessions', {'year': '$year'});
      final index = SeasonIndex.build(year, rows, now);
      if (index != null) return index;
    }
    throw StateError(tx('Tamamlanmış yarış yok', 'No completed races'));
  }

  Future<List<RaceEntry>> _results(String path) async {
    final year = (await season()).year;
    final url =
        'https://api.jolpi.ca/ergast/f1/$year/$path/results.json?limit=100';
    final hit = _jolpica[url];
    if (hit != null &&
        DateTime.now().difference(hit.$1) < const Duration(minutes: 10)) {
      return RaceEntry.parse(hit.$2);
    }
    final res =
        await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('Jolpica ${res.statusCode}');
    final root = Json.from(json.decode(utf8.decode(res.bodyBytes)));
    _jolpica[url] = (DateTime.now(), root);
    return RaceEntry.parse(root);
  }

  Future<List<RaceEntry>> driverRaces(String id) => _results('drivers/$id');
  Future<List<RaceEntry>> teamRaces(String id) => _results('constructors/$id');

  /// Sezonun bütün seans sonuçları; tek istek bütün pilotlara yeter (~40 KB).
  Future<List<Json>> _allResults(SeasonIndex s) =>
      _api.get('session_result', s.range);

  Future<QualiSummary?> quali(String number) async {
    final s = await season();
    final rows = (await _allResults(s)).where((r) =>
        '${r['driver_number']}' == number &&
        _int(r['position']) != null &&
        s.nameOf(r['session_key']) == 'Qualifying');
    if (rows.isEmpty) return null;
    final pos = rows.map((r) => _int(r['position'])!).toList();
    return QualiSummary(
      pos.where((p) => p == 1).length,
      rows.where((r) {
        final d = r['duration'];
        return d is List && d.length > 2 && d[2] != null;
      }).length,
      pos.length,
      pos.reduce((a, b) => a + b) / pos.length,
    );
  }

  Future<TeammateDuel?> duel(String constructorId, [String? driverId]) async {
    final team = await teamRaces(constructorId);
    final duel = TeammateDuel.of(team, driverId);
    if (duel == null) return null;
    final s = await season();
    final rows = await _allResults(s);
    return withQuali(duel, TeammateDuel.pairsOf(team, driverId), s, rows);
  }

  static TeammateDuel withQuali(TeammateDuel duel,
      List<(RaceEntry, RaceEntry)> pairs, SeasonIndex s, List<Json> rows) {
    // Yarış tarihi → hafta sonu → sıralama turu.
    final meetingByDate = {
      for (final k in s.raceKeys)
        '${s.sessions[k]!['date_start']}'.split('T').first:
            s.sessions[k]!['meeting_key'],
    };
    final position = <(Object?, String), int>{
      for (final r in rows)
        if (s.nameOf(r['session_key']) == 'Qualifying' &&
            _int(r['position']) != null)
          (r['meeting_key'], '${r['driver_number']}'): _int(r['position'])!,
    };
    var qa = 0, qb = 0;
    for (final (x, y) in pairs) {
      final meeting = meetingByDate[x.date];
      final a = position[(meeting, x.number)], b = position[(meeting, y.number)];
      if (meeting == null || a == null || b == null) continue;
      a < b ? qa++ : qb++;
    }
    return duel.withQuali(qa, qb);
  }

  Future<PointsHistory?> driverPoints(String number) =>
      _points('championship_drivers', 'driver_number', number);

  Future<PointsHistory?> teamPoints(String openF1Name) =>
      _points('championship_teams', 'team_name', openF1Name);

  Future<PointsHistory?> _points(String endpoint, String field, String id) async {
    final s = await season();
    return pointsFrom(await _api.get(endpoint, s.range), s, field, id);
  }

  static PointsHistory? pointsFrom(
      List<Json> rows, SeasonIndex s, String field, String id) {
    final byId = <String, Map<int, double>>{};
    String? leader;
    for (final r in rows) {
      final key = _int(r['session_key']);
      final points = _num(r['points_current']);
      if (key == null || points == null) continue;
      (byId['${r[field]}'] ??= {})[key] = points;
      if (key == s.raceKeys.last && r['position_current'] == 1) {
        leader = '${r[field]}';
      }
    }
    List<double> line(String? who) {
      var last = 0.0;
      return [
        for (final k in s.raceKeys) last = byId[who]?[k] ?? last,
      ];
    }

    if (byId[id] == null || s.raceKeys.length < 2) return null;
    return PointsHistory(line(id), line(leader), leader == id);
  }

  Future<PitSummary?> pits(List<String> numbers) async {
    final s = await season();
    final rows =
        await _api.get('pit', {...s.range, 'driver_number': numbers});
    return PitSummary.of(rows
        .where((r) => s.nameOf(r['session_key']) == 'Race')
        .map((r) => _num(r['stop_duration']) ?? 0));
  }

  /// Yarışlarda yapılan geçiş sayısı.
  Future<int?> overtakes(String number) async {
    final s = await season();
    final rows = await _api
        .get('overtakes', {...s.range, 'overtaking_driver_number': number});
    final n = rows.where((r) => s.nameOf(r['session_key']) == 'Race').length;
    return n == 0 ? null : n;
  }

  /// Yarışlarda hamur başına atılan tur.
  Future<Map<String, int>?> tyres(String number) async {
    final s = await season();
    final rows = await _api.get('stints', {...s.range, 'driver_number': number});
    final laps = <String, int>{};
    for (final r in rows) {
      final from = _int(r['lap_start']), to = _int(r['lap_end']);
      if (s.nameOf(r['session_key']) != 'Race' || from == null || to == null) {
        continue;
      }
      final c = '${r['compound'] ?? ''}'.toUpperCase();
      if (!const {'SOFT', 'MEDIUM', 'HARD', 'INTERMEDIATE', 'WET'}.contains(c)) {
        continue;
      }
      laps[c] = (laps[c] ?? 0) + math.max(0, to - from + 1);
    }
    return laps.isEmpty ? null : laps;
  }

  /// Hız tuzağındaki en yüksek değer.
  Future<TopSpeed?> topSpeed(String number) async {
    final s = await season();
    // Bütün turlar yerine yalnızca hızlı olanlar istenir.
    for (final min in [340, 320]) {
      final rows = await _api.get('laps',
          {...s.range, 'driver_number': number, 'st_speed>': '$min'});
      if (rows.isEmpty) continue;
      final top = rows.reduce((a, b) =>
          (_int(b['st_speed']) ?? 0) > (_int(a['st_speed']) ?? 0) ? b : a);
      final meeting = s.sessions.values
          .where((x) => x['meeting_key'] == top['meeting_key'])
          .firstOrNull;
      return TopSpeed(_int(top['st_speed'])!, '${meeting?['location'] ?? ''}');
    }
    return null;
  }

  /// Son yarıştaki pilot kartları (fotoğraf için).
  Future<Map<String, DriverInfo>> lastRaceDrivers() async {
    final s = await season();
    final rows =
        await _api.get('drivers', {'session_key': '${s.raceKeys.last}'});
    return {
      for (final r in rows) '${r['driver_number']}': DriverInfo.fromJson(r),
    };
  }
}
