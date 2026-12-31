import 'package:flutter/cupertino.dart';

import '../../core/theme/accent.dart';
import '../../core/theme/app_surface.dart';
import '../../data/team_profiles.dart';
import '../../services/season_stats.dart';
import '../../services/standings_service.dart';
import '../../widgets/app_image.dart';
import '../profile/profile_view.dart' show legibleColor;
import 'detail_widgets.dart';
import 'season_widgets.dart';

/// Ergast uyruğu → (bayrak kodu, Türkçe ülke adı)
const _nations = {
  'American': ('us', 'ABD'),
  'Argentine': ('ar', 'Arjantin'),
  'Argentinian': ('ar', 'Arjantin'),
  'Australian': ('au', 'Avustralya'),
  'Brazilian': ('br', 'Brezilya'),
  'British': ('gb', 'Birleşik Krallık'),
  'Canadian': ('ca', 'Kanada'),
  'Chinese': ('cn', 'Çin'),
  'Danish': ('dk', 'Danimarka'),
  'Dutch': ('nl', 'Hollanda'),
  'Finnish': ('fi', 'Finlandiya'),
  'French': ('fr', 'Fransa'),
  'German': ('de', 'Almanya'),
  'Italian': ('it', 'İtalya'),
  'Japanese': ('jp', 'Japonya'),
  'Mexican': ('mx', 'Meksika'),
  'Monegasque': ('mc', 'Monako'),
  'New Zealander': ('nz', 'Yeni Zelanda'),
  'Spanish': ('es', 'İspanya'),
  'Swedish': ('se', 'İsveç'),
  'Thai': ('th', 'Tayland'),
};

class DriverDetailView extends StatefulWidget {
  final DriverStanding driver;
  const DriverDetailView({super.key, required this.driver});

  @override
  State<DriverDetailView> createState() => _DriverDetailViewState();
}

class _DriverDetailViewState extends State<DriverDetailView> {
  final _stats = SeasonStats.instance;
  late Future<_DriverSeason> _season = _load();

  /// Yarış sonuçları, pilotun bu sezonki numarasını da verir; diğer bölümler
  /// ona bağlıdır ve sırayla yüklenir.
  Future<_DriverSeason> _load() async {
    final races = await _stats.driverRaces(widget.driver.driverId);
    if (races.isEmpty) throw StateError('Sonuç yok');
    final n = races.last.number;
    return _DriverSeason(
      races: races,
      quali: _quiet(_stats.quali(n)),
      points: _quiet(_stats.driverPoints(n)),
      duel: _quiet(_stats.duel(races.last.constructorId, widget.driver.driverId)),
      style: _style(n),
      tyres: _quiet(_stats.tyres(n)),
    );
  }

  /// Bir bölüm yüklenemezse yalnızca o bölüm gizlenir.
  Future<T?> _quiet<T>(Future<T?> f) => f.then<T?>((v) => v, onError: (_) => null);

  Future<List<(String, String)>?> _style(String n) async {
    final overtakes = await _quiet(_stats.overtakes(n));
    final speed = await _quiet(_stats.topSpeed(n));
    final pit = await _quiet(_stats.pits([n]));
    final list = [
      if (overtakes != null) ('$overtakes', 'Geçiş'),
      if (speed != null) ('${speed.kmh}', 'En yüksek hız\n(km/sa)'),
      if (pit != null) ('${decimalTr(pit.best)} sn', 'En hızlı pit'),
    ];
    return list.isEmpty ? null : list;
  }

  void _retry() => setState(() => _season = _load());

  String? get _birth {
    final b = widget.driver.birthDate;
    if (b == null) return null;
    final now = DateTime.now();
    final had = now.month > b.month || (now.month == b.month && now.day >= b.day);
    String two(int v) => '$v'.padLeft(2, '0');
    return '${two(b.day)}.${two(b.month)}.${b.year} (${now.year - b.year - (had ? 0 : 1)} yaş)';
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.driver;
    final team = teamProfileOf(d.constructorName);
    final color = legibleColor(context, team?.color ?? accentOf(context));
    final nation = _nations[d.nationality];

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(d.fullName),
        previousPageTitle: 'Sıralamalar',
      ),
      child: SafeArea(
        bottom: false,
        child: FutureBuilder<_DriverSeason>(
          future: _season,
          builder: (context, snap) {
            final s = snap.data;
            final number = s?.races.last.number ?? d.driverNumber;
            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(top: 12, bottom: 48),
              children: [
                _Header(
                    driver: d, number: number, color: color, nation: nation),
                StandingMetrics(
                    position: d.position, points: d.points, wins: d.wins),
                if (snap.hasError)
                  SeasonError(onRetry: _retry)
                else if (s == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: CupertinoActivityIndicator(radius: 14),
                  )
                else ...[
                  SeasonSection(
                    title: 'Yarış Yarış',
                    future: Future.value(s.races),
                    builder: (_, races) => RaceStrip(races: races, color: color),
                  ),
                  SeasonSection(
                    title: 'Sezon Özeti',
                    future: s.summary,
                    loadingHeight: 134,
                    builder: (_, stats) => StatGrid(stats),
                  ),
                  SeasonSection(
                    title: 'Puan Gelişimi',
                    future: s.points,
                    loadingHeight: 196,
                    builder: (_, p) => PointsChart(
                        data: p,
                        color: color,
                        name: d.code.isEmpty ? d.fullName : d.code),
                  ),
                  SeasonSection(
                    title: 'Takım Arkadaşına Karşı',
                    footer: 'Birlikte yarıştıkları hafta sonları. "Yarış" '
                        'yalnızca ikisinin de bitirdiği yarışları sayar.',
                    future: s.duel,
                    loadingHeight: 180,
                    builder: (_, duel) => DuelCard(duel: duel, color: color),
                  ),
                  SeasonSection(
                    title: 'Pistte',
                    footer: 'Geçişlere rakiplerin pit stopları sırasında '
                        'kazanılan yerler de dahil olabilir.',
                    future: s.style,
                    builder: (_, stats) => StatGrid(stats),
                  ),
                  SeasonSection(
                    title: 'Yarışlarda Lastik Kullanımı',
                    future: s.tyres,
                    loadingHeight: 74,
                    builder: (_, laps) => TyreUsage(laps),
                  ),
                ],
                if (team != null)
                  TeamCarCard(
                    team: team,
                    teamName: d.constructorName,
                    color: color,
                    driverNumber: number,
                  ),
                InfoCard(title: 'Pilot', rows: [
                  if (nation != null) ('Ülke', nation.$2),
                  if (_birth != null) ('Doğum tarihi', _birth!),
                  if (number.isNotEmpty) ('Yarış numarası', number),
                  if (d.code.isNotEmpty) ('Yayın kısaltması', d.code),
                ]),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DriverSeason {
  final List<RaceEntry> races;
  final Future<QualiSummary?> quali;
  final Future<PointsHistory?> points;
  final Future<TeammateDuel?> duel;
  final Future<List<(String, String)>?> style;
  final Future<Map<String, int>?> tyres;

  _DriverSeason({
    required this.races,
    required this.quali,
    required this.points,
    required this.duel,
    required this.style,
    required this.tyres,
  });

  late final Future<List<(String, String)>> summary = quali.then((q) {
    final s = SeasonSummary.of(races);
    String avg(double? v) => v == null ? '—' : decimalTr(v);
    return [
      ('${s.podiums}', 'Podyum'),
      (q == null ? '—' : '${q.first}', 'Sıralama\nbirinciliği'),
      ('${s.fastestLaps}', 'En hızlı tur'),
      (avg(s.avgGrid), 'Ortalama\nstart'),
      (avg(s.avgFinish), 'Ortalama\nbitiş'),
      ('${s.outs}', 'Yarış dışı'),
    ];
  });
}

class _Header extends StatelessWidget {
  final DriverStanding driver;
  final String number;
  final Color color;
  final (String, String)? nation;
  const _Header(
      {required this.driver,
      required this.number,
      required this.color,
      required this.nation});

  @override
  Widget build(BuildContext context) {
    final placeholder = Icon(CupertinoIcons.person_fill,
        size: 46, color: CupertinoColors.systemGrey3.resolveFrom(context));
    final photo = driver.headshotUrl ?? '';
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(context),
      child: Row(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.18),
              border: Border.all(color: color, width: 2.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: photo.isEmpty
                ? placeholder
                : AppImage(photo,
                    fit: BoxFit.cover, errorBuilder: (_, _, _) => placeholder),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(driver.fullName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 21,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5)),
                const SizedBox(height: 3),
                Text(driver.constructorName,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: color)),
                const SizedBox(height: 7),
                Row(
                  children: [
                    if (nation != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: AppImage(
                            'https://flagcdn.com/w40/${nation!.$1}.png',
                            width: 21,
                            height: 14,
                            fit: BoxFit.cover),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (number.isNotEmpty)
                      Text('#$number',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: CupertinoColors.secondaryLabel
                                  .resolveFrom(context))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
