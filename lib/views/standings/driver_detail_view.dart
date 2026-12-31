import 'package:flutter/cupertino.dart';

import '../../core/theme/accent.dart';
import '../../core/theme/app_surface.dart';
import '../../data/team_profiles.dart';
import '../../services/season_stats.dart';
import '../../services/standings_service.dart';
import '../../widgets/app_image.dart';
import '../profile/profile_view.dart' show legibleColor;
import '../search/career_widgets.dart';
import 'detail_widgets.dart';
import 'season_widgets.dart';
import '../../core/lang.dart';
import '../../widgets/favorite_button.dart';

/// Ergast uyruğu → (bayrak kodu, Türkçe ülke adı)
const nations = {
  'American': ('us', 'ABD'),
  'Argentine': ('ar', 'Arjantin'),
  'Argentinian': ('ar', 'Arjantin'),
  'Australian': ('au', 'Avustralya'),
  'Austrian': ('at', 'Avusturya'),
  'Belgian': ('be', 'Belçika'),
  'Brazilian': ('br', 'Brezilya'),
  'British': ('gb', 'Birleşik Krallık'),
  'Canadian': ('ca', 'Kanada'),
  'Chinese': ('cn', 'Çin'),
  'Colombian': ('co', 'Kolombiya'),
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
  'Polish': ('pl', 'Polonya'),
  'Russian': ('ru', 'Rusya'),
  'South African': ('za', 'Güney Afrika'),
  'Spanish': ('es', 'İspanya'),
  'Swedish': ('se', 'İsveç'),
  'Thai': ('th', 'Tayland'),
  'Venezuelan': ('ve', 'Venezuela'),
};

class DriverDetailView extends StatefulWidget {
  final DriverStanding driver;
  /// Boşsa Sıralamalar.
  final String? backTitle;
  const DriverDetailView(
      {super.key, required this.driver, this.backTitle});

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
    if (races.isEmpty) throw StateError(tx('Sonuç yok', 'No results'));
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
      if (overtakes != null) ('$overtakes', tx('Geçiş', 'Overtakes')),
      if (speed != null) ('${speed.kmh}', tx('En yüksek hız\n(km/sa)', 'Top speed\n(km/h)')),
      if (pit != null) (tx('${decimalTr(pit.best)} sn', '${decimalTr(pit.best)} s'), tx('En hızlı pit', 'Fastest stop')),
    ];
    return list.isEmpty ? null : list;
  }

  void _retry() => setState(() => _season = _load());

  String? get _birth {
    final b = widget.driver.birthDate;
    if (b == null) return null;
    final now = DateTime.now();
    final had = now.month > b.month || (now.month == b.month && now.day >= b.day);
    final age = now.year - b.year - (had ? 0 : 1);
    return '${fullDate(b)} (${tx('$age yaş', 'age $age')})';
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.driver;
    final team = teamProfileOf(d.constructorName);
    final color = legibleColor(context, team?.color ?? accentOf(context));
    final nation = nations[d.nationality];

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(d.fullName),
        previousPageTitle: widget.backTitle ?? tx('Sıralamalar', 'Standings'),
        trailing: FavoriteButton.driverId(d.driverId),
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
                        data: p,
                        color: color,
                        name: d.code.isEmpty ? d.fullName : d.code),
                  ),
                  SeasonSection(
                    title: tx('Takım Arkadaşına Karşı', 'Versus Team-mate'),
                    footer: tx('Birlikte yarıştıkları hafta sonları. "Yarış" '
                        'yalnızca ikisinin de bitirdiği yarışları sayar.',
                        'Weekends they raced together. "Race" only counts races both of them finished.'),
                    future: s.duel,
                    loadingHeight: 180,
                    builder: (_, duel) => DuelCard(duel: duel, color: color),
                  ),
                  SeasonSection(
                    title: tx('Pistte', 'On Track'),
                    footer: tx('Geçişlere rakiplerin pit stopları sırasında '
                        'kazanılan yerler de dahil olabilir.',
                        'Overtakes may include places gained while rivals were in the pits.'),
                    future: s.style,
                    builder: (_, stats) => StatGrid(stats),
                  ),
                  SeasonSection(
                    title: tx('Yarışlarda Lastik Kullanımı', 'Tyre Use in Races'),
                    future: s.tyres,
                    loadingHeight: 74,
                    builder: (_, laps) => TyreUsage(laps),
                  ),
                ],
                HistorySections((context, all) {
                  final h = all.driverById(d.driverId);
                  return h == null
                      ? const []
                      : careerSections(context, h, all, active: true);
                }),
                if (team != null)
                  TeamCarCard(
                    team: team,
                    teamName: d.constructorName,
                    color: color,
                    driverNumber: number,
                  ),
                InfoCard(title: tx('Pilot', 'Driver'), rows: [
                  if (nation != null) (tx('Ülke', 'Country'), nation.$2),
                  if (_birth != null) (tx('Doğum tarihi', 'Date of birth'), _birth!),
                  if (number.isNotEmpty) (tx('Yarış numarası', 'Race number'), number),
                  if (d.code.isNotEmpty) (tx('Yayın kısaltması', 'TV abbreviation'), d.code),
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
      ('${s.podiums}', tx('Podyum', 'Podiums')),
      (q == null ? '—' : '${q.first}', tx('Sıralama\nbirinciliği', 'Qualifying\nfirst places')),
      ('${s.fastestLaps}', tx('En hızlı tur', 'Fastest laps')),
      (avg(s.avgGrid), tx('Ortalama\nstart', 'Average\ngrid')),
      (avg(s.avgFinish), tx('Ortalama\nbitiş', 'Average\nfinish')),
      ('${s.outs}', tx('Yarış dışı', 'Retirements')),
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
