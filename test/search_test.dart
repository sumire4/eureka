import 'dart:io';

import 'package:eureka/core/theme/ios_theme.dart';
import 'package:eureka/data/f1_circuits.dart';
import 'package:eureka/data/f1_grid.dart';
import 'package:eureka/data/history.dart';
import 'package:eureka/data/legends.dart';
import 'package:eureka/data/team_profiles.dart';
import 'package:eureka/services/profile_store.dart';
import 'package:eureka/views/search/profile_pages.dart';
import 'package:eureka/views/search/search_index.dart';
import 'package:eureka/views/search/search_view.dart';
import 'package:eureka/widgets/liquid_bottom_bar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ui_test.dart' show phone;

Widget app(Widget home,
        {double text = 1, AppThemeMode mode = AppThemeMode.light}) =>
    CupertinoApp(
      theme: AppIosTheme.themeFor(mode),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(text)),
          child: child!),
      home: home,
    );

void main() {
  final h =
      F1History.parse(File('assets/data/history.json').readAsStringSync());

  group('arama', () {
    String first(String q) => searchF1(q).first.$2.first.name;
    test('Türkçe harf, lakap ve kısmi ad', () {
      expect(first('raikkonen'), 'Kimi Räikkönen');
      expect(first('VETT'), 'Sebastian Vettel');
      expect(first('schumi'), 'Michael Schumacher');
      expect(first('buz adam'), 'Kimi Räikkönen');
      expect(first('istanbul'), 'İstanbul Park');
      expect(first('IMOLA'), 'Imola');
      expect(first('carlos sai'), 'Carlos Sainz');
      expect(searchF1('zzz'), isEmpty);
      expect(searchF1('  '), isEmpty);
    });
    test('takım adı önce takımı, sonra pilotlarını getirir', () {
      final r = searchF1('ferrari');
      expect(r.first.$1, SearchKind.team);
      expect(r[1].$2.first.name, 'Charles Leclerc');
      expect(searchF1('ferrari', SearchKind.driver).single.$1, SearchKind.driver);
    });
    test('anahtarlar benzersiz', () {
      expect(kSearchItems.map((i) => i.key).toSet().length, kSearchItems.length);
    });
  });

  group('geçmiş verisi', () {
    test('listedeki herkesin ve her pistin kaydı var', () {
      final drivers = [
        for (final t in kF1Teams) ...t.drivers,
        for (final d in kLegacyDrivers) d.name,
      ];
      expect(drivers.where((d) => !h.drivers.containsKey(d)), isEmpty);
      expect(
          kF1Teams
              .followedBy(kLegacyTeams)
              .where((t) => (h.teams[t.name]?.races ?? 0) == 0)
              .map((t) => t.name),
          isEmpty);
      expect(kCircuits.where((c) => !h.circuits.containsKey(c.name))
          .map((c) => c.name), isEmpty);
    });
    test('bilinen kariyer rakamları tutuyor', () {
      void check(String n, int wins, int podiums, int titles) {
        final d = h.drivers[n]!;
        expect((d.wins, d.podiums, d.titles.length), (wins, podiums, titles),
            reason: n);
      }

      check('Sebastian Vettel', 53, 122, 4);
      check('Michael Schumacher', 91, 155, 7);
      check('Kimi Räikkönen', 21, 103, 1);
      check('Nico Rosberg', 23, 57, 1);
      check('Ayrton Senna', 41, 80, 3);
      check('Alain Prost', 51, 106, 4);
      check('Mika Häkkinen', 20, 51, 2);
      check('Jenson Button', 15, 50, 1);
    });
    test('şampiyonluklar kadro listesi ve takım künyeleriyle aynı', () {
      for (final d in kLegacyDrivers) {
        expect(h.drivers[d.name]!.titles.length, d.titles, reason: d.name);
      }
      for (final t in kF1Teams) {
        final p = teamProfileOf(t.name)!;
        expect((h.teams[t.name]!.titles.length, h.teams[t.name]!.champions.length),
            (p.constructorTitles, p.driverTitles), reason: t.name);
      }
    });
    test('efsaneler listede var', () {
      expect(kLegends.keys.where((n) => !kLegacyDrivers.any((d) => d.name == n)),
          isEmpty);
    });
  });

  group('arayüz', () {
    // Dosya, testlerin sahte saati dışında bir kez yüklenir.
    setUpAll(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      return F1History.load();
    });
    setUp(() => SharedPreferences.setMockInitialValues({}));

    for (final (text, mode) in [(1.0, AppThemeMode.light), (1.3, AppThemeMode.dark)]) {
      testWidgets('arama sayfası taşmaz, yazınca süzer (x$text)', (t) async {
        phone(t);
        await t.pumpWidget(app(const SearchView(), text: text, mode: mode));
        await t.pump();
        expect(find.text('Efsaneler'), findsOneWidget);
        await t.enterText(find.byType(CupertinoSearchTextField), 'vettel');
        await t.pump();
        expect(find.text('Sebastian Vettel'), findsOneWidget);
        expect(find.text('Efsaneler'), findsNothing);
        await t.enterText(find.byType(CupertinoSearchTextField), 'qqq');
        await t.pump();
        expect(find.textContaining('sonuç yok'), findsOneWidget);
        await t.enterText(find.byType(CupertinoSearchTextField), '');
        await t.pump();
        // Filtre düğmesi, şerit başlığından önce gelir.
        await t.ensureVisible(find.text('Pistler').first);
        await t.pump();
        await t.tap(find.text('Pistler').first);
        await t.pump();
        expect(find.text('Güncel'), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pump(const Duration(seconds: 10));
      });

      testWidgets('profiller uçtan uca taşmadan kayar (x$text)', (t) async {
        phone(t);
        for (final page in <Widget>[
          const LegacyDriverView('Michael Schumacher'),
          const LegacyDriverView('Stirling Moss'),
          const LegacyTeamView('Team Lotus'),
          const LegacyTeamView('HRT'),
          CircuitView(kCircuits.firstWhere((c) => c.name == 'Monza')),
          CircuitView(kCircuits.firstWhere((c) => c.name == 'Aintree')),
        ]) {
          await t.pumpWidget(app(KeyedSubtree(key: UniqueKey(), child: page),
              text: text, mode: mode));
          await t.runAsync(() => Future<void>.delayed(Duration.zero));
          await t.pump();
          expect(find.byType(CupertinoActivityIndicator), findsNothing);
          for (var i = 0; i < 6; i++) {
            await t.drag(find.byType(ListView), const Offset(0, -600));
            await t.pump(const Duration(milliseconds: 400));
          }
          expect(t.takeException(), isNull, reason: '$page');
        }
      });
    }

    testWidgets('arama düğmesi barla aynı boyda ve yuvarlak', (t) async {
      phone(t);
      var opened = 0;
      for (final compact in [false, true]) {
        await t.pumpWidget(app(Align(
          alignment: Alignment.bottomCenter,
          child: LiquidPillBottomBar(
            currentIndex: 0,
            isCompact: compact,
            searchSelected: true,
            onSearch: () => opened++,
            onTap: (_) {},
            items: const [
              LiquidBottomBarItem(
                  icon: CupertinoIcons.news,
                  activeIcon: CupertinoIcons.news_solid,
                  label: 'Haberler'),
            ],
          ),
        )));
        await t.pump(const Duration(milliseconds: 400));
        final button = t.getSize(find.byType(AspectRatio));
        expect(button.width, button.height);
        expect(button.height, compact ? 52 : 62);
      }
      await t.tap(find.byIcon(CupertinoIcons.search));
      expect(opened, 1);
      expect(t.takeException(), isNull);
    });
  });
}
