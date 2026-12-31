import 'package:eureka/core/theme/accent.dart';
import 'package:eureka/core/theme/ios_theme.dart';
import 'package:eureka/data/team_profiles.dart';
import 'package:eureka/services/profile_store.dart';
import 'package:eureka/services/season_stats.dart';
import 'package:eureka/views/profile/about_views.dart';
import 'package:eureka/views/profile/easter_egg_view.dart';
import 'package:eureka/views/profile/settings_view.dart';
import 'package:eureka/views/standings/season_widgets.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

RaceEntry entry(int round, String id, int grid, int? pos, double pts,
        {bool fl = false}) =>
    RaceEntry(
        round: round,
        name: 'Yarış $round GP',
        country: 'Italy',
        date: '2026-03-0$round',
        driverId: id,
        code: id.toUpperCase(),
        driverName: 'Pilot $id',
        number: id == 'a' ? '1' : '2',
        constructorId: 't',
        grid: grid,
        position: pos,
        points: pts,
        fastestLap: fl);

final races = [
  entry(1, 'a', 1, 1, 25, fl: true), entry(1, 'b', 4, 2, 18),
  entry(2, 'a', 0, 5, 10), entry(2, 'b', 2, 3, 15),
  entry(3, 'a', 3, null, 0), entry(3, 'b', 6, 12, 0),
];

Map<String, dynamic> session(int key, String name, int meeting, String date,
        {bool cancelled = false}) =>
    {
      'session_key': key,
      'session_name': name,
      'meeting_key': meeting,
      'date_start': '${date}T13:00:00+00:00',
      'date_end': '${date}T15:00:00+00:00',
      'is_cancelled': cancelled,
    };

void main() {
  final season = SeasonIndex.build(
      2026,
      [
        session(10, 'Qualifying', 1, '2026-02-28'),
        session(11, 'Race', 1, '2026-03-01'),
        session(20, 'Qualifying', 2, '2026-03-01'),
        session(21, 'Race', 2, '2026-03-02'),
        session(31, 'Race', 3, '2026-03-03', cancelled: true),
        session(41, 'Race', 4, '2026-12-30'),
      ],
      DateTime.utc(2026, 6))!;

  test('iptal edilen ve henüz yapılmayan yarışlar sezona katılmaz', () {
    expect(season.raceKeys, [11, 21]);
    expect(SeasonIndex.build(2027, [], DateTime.utc(2027)), isNull);
  });

  test('sezon özeti; pit startı ve yarış dışı ortalamayı bozmaz', () {
    final s = SeasonSummary.of(races.where((r) => r.driverId == 'a').toList());
    expect(
        (s.wins, s.podiums, s.inPoints, s.outs, s.fastestLaps), (1, 1, 2, 1, 1));
    expect(s.avgGrid, 2);
    expect(s.avgFinish, 3);
  });

  test('yarışı bırakan pilot sıra almış olsa da yarış dışı sayılır', () {
    Map<String, dynamic> result(String status) => {
          'number': '12', 'positionText': '16', 'points': '0', 'grid': '3',
          'status': status, 'Driver': {'driverId': 'x', 'code': 'X'},
          'Constructor': {'constructorId': 't'},
        };
    final list = RaceEntry.parse({
      'MRData': {
        'RaceTable': {
          'Races': [
            {
              'round': '7', 'raceName': 'Barcelona Grand Prix',
              'date': '2026-06-14',
              'Circuit': {'Location': {'country': 'Spain'}},
              'Results': [result('Retired'), result('Lapped')],
            }
          ]
        }
      }
    });
    expect(list[0].position, isNull);
    expect(list[1].position, 16);
    expect(list[0].name, 'Barcelona GP');
  });

  test('takım arkadaşı: yarış, sıralama ve puan', () {
    Map<String, dynamic> quali(int s, int m, int n, Object? p) => {
          'session_key': s, 'meeting_key': m, 'driver_number': n, 'position': p,
        };
    final duel = SeasonStats.withQuali(TeammateDuel.of(races, 'b')!,
        TeammateDuel.pairsOf(races, 'b'), season, [
      quali(10, 1, 1, 1), quali(10, 1, 2, 4),
      quali(20, 2, 1, 9), quali(20, 2, 2, 2),
      quali(21, 2, 2, 8), // yarış satırı sayılmaz
      quali(20, 2, 6, 'RT'), // OpenF1 sıra yerine metin gönderebiliyor
    ]);
    expect((duel.raceA, duel.raceB), (1, 1));
    expect((duel.qualiA, duel.qualiB), (1, 1));
    expect((duel.pointsA, duel.pointsB), (33, 35));
  });

  test('puan gelişimi ve pit özeti', () {
    Map<String, dynamic> row(int s, int n, double p, int pos) => {
          'session_key': s, 'driver_number': n, 'points_current': p,
          'position_current': pos,
        };
    final p = SeasonStats.pointsFrom([
      row(11, 1, 25, 1), row(11, 2, 18, 2),
      row(21, 1, 35, 1), row(21, 2, 33, 2),
    ], season, 'driver_number', '2')!;
    expect(p.own, [18, 33]);
    expect(p.leader, [25, 35]);
    expect(p.isLeader, isFalse);
    final pit = PitSummary.of([2.5, 0, 2.2, 15.3])!;
    expect((pit.best, pit.typical, pit.stops), (2.2, 2.5, 3));
  });

  test('takım adları doğru künyeyle eşleşir', () {
    const names = {
      'Mercedes': 'W17', 'Ferrari': 'SF-26', 'Red Bull': 'RB22',
      'McLaren': 'MCL40', 'RB F1 Team': 'VCARB 03', 'Racing Bulls': 'VCARB 03',
      'Alpine F1 Team': 'A526', 'Haas F1 Team': 'VF-26', 'Audi': 'R26',
      'Williams': 'FW48', 'Aston Martin': 'AMR26', 'Cadillac F1 Team': 'MAC-26',
    };
    names.forEach((n, car) => expect(teamProfileOf(n)?.car, car, reason: n));
    expect(teamProfileOf('Bilinmeyen'), isNull);
  });

  group('ekranlar', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      PackageInfo.setMockInitialValues(
          appName: 'Eureka', packageName: 'x', version: '1.1.1',
          buildNumber: '2', buildSignature: '');
    });

    void phone(WidgetTester t) {
      t.view.physicalSize = const Size(360 * 3, 780 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
    }

    Widget app(Widget home, {double text = 1}) => CupertinoApp(
        theme: AppIosTheme.themeFor(AppThemeMode.light),
        builder: (c, child) => MediaQuery(
            data:
                MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)),
            child: child!),
        home: home);

    for (final text in [1.0, 1.4]) {
      testWidgets('sezon kartları taşmadan çizilir (yazı x$text)', (t) async {
        phone(t);
        await t.pumpWidget(app(
            CupertinoPageScaffold(
              child: SingleChildScrollView(child: Column(children: [
                RaceStrip(races: races, color: CupertinoColors.systemBlue),
                const StatGrid([
                  ('14', 'Podyum'), ('2,2 sn', 'En hızlı pit'),
                  ('357', 'En yüksek hız\n(km/s)'), ('5', 'Yarış dışı'),
                ]),
                const PointsChart(
                    data: PointsHistory([18, 33], [25, 35], false),
                    color: CupertinoColors.systemBlue,
                    name: 'BBB'),
                DuelCard(
                    duel: TeammateDuel.of(races, 'a')!,
                    color: CupertinoColors.systemBlue),
                const TyreUsage({'SOFT': 10, 'HARD': 30, 'WET': 2}),
              ])),
            ),
            text: text));
        expect(t.takeException(), isNull);
        expect(find.textContaining('bitiremedi'), findsOneWidget);
        // Çubuklar gerçekten yer kaplıyor (3 karşılaştırma × 2 + 3 lastik).
        double bars(Type card) => find
            .descendant(of: find.byType(card), matching: find.byType(ColoredBox))
            .evaluate()
            .map((e) => e.size!.height)
            .reduce((a, b) => a < b ? a : b);
        expect(bars(DuelCard), 6);
        expect(bars(TyreUsage), 12);
        await t.tap(find.text('1').first);
        await t.pump(const Duration(milliseconds: 200));
        expect(find.text('Yarış 1 GP'), findsOneWidget);
        expect(find.textContaining('en hızlı tur'), findsOneWidget);
      });
    }

    testWidgets('build yazısına 7 dokunuş gizli ekranı açar', (t) async {
      phone(t);
      await t.pumpWidget(app(const CupertinoPageScaffold(
          child: BuildNumberLabel(version: '1.1.1', build: '2'))));
      final label = find.textContaining('Build 2');
      for (var i = 0; i < 6; i++) {
        await t.tap(label);
      }
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(EasterEggView), findsNothing);
      await t.tap(label);
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(EasterEggView), findsOneWidget);
    });

    testWidgets('ayarlar uçtan uca kayar; vurgu rengi kaydedilir', (t) async {
      phone(t);
      final semantics = t.ensureSemantics();
      final store = ProfileStore.instance;
      await t.pumpWidget(app(const SettingsView(), text: 1.2));
      await t.pump();
      await t.tap(find.bySemanticsLabel('Mavi'));
      await t.pump(const Duration(milliseconds: 300));
      expect(store.accent, AppAccent.blue);
      expect(store.toBackup()['settings.accent'], 'blue');
      await t.scrollUntilVisible(find.text('Açık Kaynak Lisansları'), 300,
          scrollable: find.byType(Scrollable).first);
      expect(t.takeException(), isNull);
      await store.resetSettings();
      expect(store.accent, AppAccent.red);
      await t.pump(const Duration(milliseconds: 300));
      semantics.dispose();
    });

    testWidgets('veri ve gizlilik sayfası çizilir', (t) async {
      phone(t);
      await t.pumpWidget(app(const DataSourcesView(), text: 1.2));
      expect(t.takeException(), isNull);
    });
  });
}
