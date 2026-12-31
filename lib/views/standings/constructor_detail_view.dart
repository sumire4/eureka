import 'package:flutter/cupertino.dart';

import '../../core/theme/accent.dart';
import '../../core/theme/app_surface.dart';
import '../../data/team_profiles.dart';
import '../../services/season_stats.dart';
import '../../services/standings_service.dart';
import '../../views/ai/race_analysis_data.dart' show DriverInfo;
import '../../widgets/app_image.dart';
import '../profile/profile_view.dart' show legibleColor;
import '../search/career_widgets.dart';
import 'detail_widgets.dart';
import 'season_widgets.dart';
import '../../core/lang.dart';
import '../../widgets/favorite_button.dart';

class ConstructorDetailView extends StatefulWidget {
  final ConstructorStanding constructor;
  /// Boşsa Sıralamalar.
  final String? backTitle;
  const ConstructorDetailView(
      {super.key, required this.constructor, this.backTitle});

  @override
  State<ConstructorDetailView> createState() => _ConstructorDetailViewState();
}

/// Takım pilotunun bu takımla topladığı sezon toplamı.
class _TeamDriver {
  final RaceEntry last;
  final double points;
  final int races;
  final DriverInfo? info;
  const _TeamDriver(this.last, this.points, this.races, this.info);
}

class _TeamSeason {
  final List<RaceEntry> races;
  final Future<List<_TeamDriver>?> drivers;
  final Future<List<(String, String)>?> summary;
  final Future<PointsHistory?> points;
  final Future<TeammateDuel?> duel;
  const _TeamSeason(
      this.races, this.drivers, this.summary, this.points, this.duel);
}

class _ConstructorDetailViewState extends State<ConstructorDetailView> {
  final _stats = SeasonStats.instance;
  late final _team = teamProfileOf(widget.constructor.name);
  late Future<_TeamSeason> _season = _load();

  Future<T?> _quiet<T>(Future<T?> f) => f.then<T?>((v) => v, onError: (_) => null);

  Future<_TeamSeason> _load() async {
    final id = widget.constructor.constructorId;
    final races = await _stats.teamRaces(id);
    if (races.isEmpty) throw StateError(tx('Sonuç yok', 'No results'));
    final team = _team;
    return _TeamSeason(
      races,
      _drivers(races),
      _summary(races),
      team == null ? Future.value() : _quiet(_stats.teamPoints(team.openF1Name)),
      _quiet(_stats.duel(id)),
    );
  }

  Future<List<_TeamDriver>?> _drivers(List<RaceEntry> races) async {
    final info = await _quiet(_stats.lastRaceDrivers()) ?? {};
    final by = <String, List<RaceEntry>>{};
    for (final r in races) {
      (by[r.driverId] ??= []).add(r);
    }
    return [
      for (final l in by.values)
        _TeamDriver(l.last, l.fold(0, (a, r) => a + r.points), l.length,
            info[l.last.number]),
    ]..sort((a, b) => b.races.compareTo(a.races));
  }

  Future<List<(String, String)>?> _summary(List<RaceEntry> races) async {
    final s = SeasonSummary.of(races);
    final byRound = <int, int>{};
    for (final r in races) {
      if (!r.out && r.position! <= 2) {
        byRound[r.round] = (byRound[r.round] ?? 0) + 1;
      }
    }
    // Pilot takım değiştirmiş olabilir; pit verisi asıl ikiliden alınır.
    final last = races.where((r) => r.round == races.last.round);
    final pit = await _quiet(_stats.pits([for (final r in last) r.number]));
    return [
      ('${s.podiums}', tx('Podyum', 'Podiums')),
      ('${byRound.values.where((n) => n == 2).length}', tx('Duble\n(1-2 bitiş)', 'One-two\nfinishes')),
      ('${s.outs}', tx('Yarış dışı', 'Retirements')),
      if (pit != null) ...[
        (tx('${decimalTr(pit.best)} sn', '${decimalTr(pit.best)} s'), tx('En hızlı pit', 'Fastest stop')),
        (tx('${decimalTr(pit.typical)} sn', '${decimalTr(pit.typical)} s'), tx('Tipik pit', 'Typical stop')),
        ('${s.fastestLaps}', tx('En hızlı tur', 'Fastest laps')),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.constructor;
    final team = _team;
    final color = legibleColor(context, team?.color ?? accentOf(context));

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(c.name),
        previousPageTitle: widget.backTitle ?? tx('Sıralamalar', 'Standings'),
        trailing: FavoriteButton.constructor(c.name),
      ),
      child: SafeArea(
        bottom: false,
        child: FutureBuilder<_TeamSeason>(
          future: _season,
          builder: (context, snap) {
            final s = snap.data;
            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(top: 12, bottom: 48),
              children: [
                _Header(name: c.name, team: team, color: color),
                StandingMetrics(
                    position: c.position, points: c.points, wins: c.wins),
                if (snap.hasError)
                  SeasonError(onRetry: () => setState(() => _season = _load()))
                else if (s == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: CupertinoActivityIndicator(radius: 14),
                  )
                else ...[
                  SeasonSection(
                    title: tx('Pilotlar', 'Drivers'),
                    footer: tx('Bu takımla yarışlardan toplanan puanlar; sprintler '
                        'dahil değildir.',
                        'Points scored in races with this team; sprints are not included.'),
                    future: s.drivers,
                    loadingHeight: 128,
                    builder: (_, list) => _Drivers(list, color),
                  ),
                  SeasonSection(
                    title: tx('Yarış Yarış', 'Race by Race'),
                    future: Future.value(s.races),
                    builder: (_, races) => RaceStrip(races: races, color: color),
                  ),
                  SeasonSection(
                    title: tx('Sezon Özeti', 'Season Summary'),
                    future: s.summary,
                    loadingHeight: 134,
                    builder: (_, stats) => StatGrid(stats),
                  ),
                  SeasonSection(
                    title: tx('Puan Gelişimi', 'Points Progress'),
                    future: s.points,
                    loadingHeight: 196,
                    builder: (_, p) => PointsChart(
                        data: p, color: color, name: team!.openF1Name),
                  ),
                  SeasonSection(
                    title: tx('Takım İçi Mücadele', 'Team-mate Battle'),
                    footer: tx('Birlikte yarıştıkları hafta sonları. "Yarış" '
                        'yalnızca ikisinin de bitirdiği yarışları sayar.',
                        'Weekends they raced together. "Race" only counts races both of them finished.'),
                    future: s.duel,
                    loadingHeight: 180,
                    builder: (_, duel) => DuelCard(duel: duel, color: color),
                  ),
                ],
                HistorySections((context, all) {
                  final h = all.teamById(c.constructorId);
                  return h == null
                      ? const []
                      : teamHistorySections(context, h, all, active: true);
                }),
                if (team != null) ...[
                  TeamCarCard(
                    team: team,
                    teamName: c.name,
                    color: color,
                    driverNumber: s?.races.last.number,
                  ),
                  InfoCard(title: tx('Takım', 'Team'), rows: [
                    (tx('Merkez', 'Base'), tl(team.base)),
                    team.boss,
                    team.technical,
                    (tx('Güç ünitesi', 'Power unit'), team.powerUnit),
                    (tx('İlk yarış', 'First race'), team.firstEntry),
                    (tx('Takımlar şampiyonluğu', 'Constructors\' titles'), '${team.constructorTitles}'),
                    (tx('Pilotlar şampiyonluğu', 'Drivers\' titles'), '${team.driverTitles}'),
                  ]),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String name;
  final TeamProfile? team;
  final Color color;
  const _Header({required this.name, required this.team, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(context),
        child: Row(
          children: [
            Container(
              width: 68,
              height: 68,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: CupertinoColors.white,
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2.5),
              ),
              child: AppImage(
                team?.logo ?? '',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) =>
                    Icon(CupertinoIcons.flag_fill, color: color, size: 28),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5)),
                  if (team != null) ...[
                    const SizedBox(height: 3),
                    Text(tl(team!.base),
                        style: TextStyle(
                            fontSize: 14,
                            color: CupertinoColors.secondaryLabel
                                .resolveFrom(context))),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
}

class _Drivers extends StatelessWidget {
  final List<_TeamDriver> drivers;
  final Color color;
  const _Drivers(this.drivers, this.color);

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Column(
      children: [
        for (var i = 0; i < drivers.length; i++) ...[
          if (i > 0)
            Container(
                height: 0.5,
                margin: const EdgeInsets.only(left: 70),
                color: CupertinoColors.separator.resolveFrom(context)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.18)),
                  clipBehavior: Clip.antiAlias,
                  child: (drivers[i].info?.headshot ?? '').isEmpty
                      ? Icon(CupertinoIcons.person_fill, color: color, size: 24)
                      : AppImage(drivers[i].info!.headshot, fit: BoxFit.cover),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(drivers[i].last.driverName,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                      Text(
                          tx('#${drivers[i].last.number} · ${drivers[i].races} yarış',
                              '#${drivers[i].last.number} · ${drivers[i].races} races'),
                          style: TextStyle(fontSize: 13, color: secondary)),
                    ],
                  ),
                ),
                Text(tx('${pointsTr(drivers[i].points)} puan',
                    '${pointsTr(drivers[i].points)} pts'),
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
